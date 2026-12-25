#!/usr/bin/env python3
"""Check the terrasses after the duplicate cleanup or a sync. Read-only.

Written in SQL on purpose, without the sync's own key function, so that a mistake there
cannot hide itself here. Exits with 1 if a check fails.

Usage:
    python -m data.verify_terrasses --snapshot before.json   # save the state before the cleanup
    python -m data.verify_terrasses --against before.json    # right after it: nothing else changed
    python -m data.verify_terrasses                          # at any time: no duplicate, sync stable
"""
import argparse
import json
import sys
from pathlib import Path

from sqlalchemy import create_engine, text

from app.config import settings
from data.classify import EXCLUDED_CATEGORIES, classify_typologie

GEOJSON_FILE = Path(__file__).resolve().parent / "raw" / "terrasses_paris.geojson"
NO_SIRET = "source = 'paris_opendata' AND COALESCE(siret, '') = ''"


def snapshot(conn) -> dict:
    """What the cleanup must leave as it is."""
    keys = conn.execute(text(f"""
        SELECT COALESCE(adresse, ''), COALESCE(typologie, ''), BOOL_OR(nom_commercial IS NOT NULL)
        FROM terrasses WHERE {NO_SIRET} GROUP BY 1, 2 ORDER BY 1, 2
    """)).fetchall()
    others = conn.execute(text(f"""
        SELECT COUNT(*), MD5(COALESCE(STRING_AGG(MD5(t::text), '' ORDER BY id), ''))
        FROM terrasses t WHERE NOT ({NO_SIRET})
    """)).one()
    profiles = conn.execute(text(f"""
        SELECT COUNT(*) FROM terrasses t JOIN horizon_profiles h ON h.terrasse_id = t.id
        WHERE NOT ({NO_SIRET})
    """)).scalar()
    return {
        "keys": sorted([a, t] for a, t, _ in keys),
        "named_keys": sorted([a, t] for a, t, named in keys if named),
        "other_rows": others[0],
        "other_rows_md5": others[1],
        "other_profiles": profiles,
    }


def check_state(conn) -> list[tuple[bool, str]]:
    """Checks that hold at any time after the fix."""
    duplicates = conn.execute(text(f"""
        SELECT COUNT(*) - COUNT(DISTINCT (COALESCE(adresse, ''), COALESCE(typologie, '')))
        FROM terrasses WHERE {NO_SIRET}
    """)).scalar()
    results = [(duplicates == 0, f"no duplicate without SIRET ({duplicates} found)")]

    source = set()
    for feature in json.loads(GEOJSON_FILE.read_text())["features"]:
        props, geom = feature["properties"], feature.get("geometry") or {}
        if geom.get("type") != "Point" or not geom.get("coordinates") or props.get("siret"):
            continue
        if classify_typologie(props.get("typologie")) not in EXCLUDED_CATEGORIES:
            source.add((props.get("adresse") or "", props.get("typologie") or ""))
    rows = conn.execute(text(f"""
        SELECT COALESCE(adresse, ''), COALESCE(typologie, ''), BOOL_AND(COALESCE(etat_administratif, '') = 'F')
        FROM terrasses WHERE {NO_SIRET} GROUP BY 1, 2
    """)).fetchall()
    stored = {(a, t): closed for a, t, closed in rows}
    missing = len(source - stored.keys())
    closed = sum(stored.get(key, False) for key in source)
    results.append((bool(source), f"source file has terrasses without SIRET ({len(source)})"))
    results.append((missing == 0, f"every one of them is stored ({missing} missing)"))
    results.append((closed == 0, f"none of them is flagged closed ({closed} flagged)"))
    return results


def check_against(conn, before: dict) -> list[tuple[bool, str]]:
    """Checks that the cleanup removed duplicates and nothing else."""
    after = snapshot(conn)
    labels = {
        "keys": "same distinct terrasses without SIRET",
        "named_keys": "no commercial name lost",
        "other_rows": "same number of other terrasses",
        "other_rows_md5": "other terrasses identical, field by field",
        "other_profiles": "horizon profiles of other terrasses kept",
    }
    return [(before[k] == after[k], label) for k, label in labels.items()]


def main() -> int:
    parser = argparse.ArgumentParser(description="Verify the terrasses (read-only)")
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--snapshot", type=Path, help="Save the current state to this file")
    group.add_argument("--against", type=Path, help="Also compare with this saved state")
    args = parser.parse_args()

    engine = create_engine(
        settings.DATABASE_URL_SYNC,
        connect_args={"options": "-c default_transaction_read_only=on"},
    )
    with engine.connect().execution_options(isolation_level="REPEATABLE READ") as conn:
        if args.snapshot:
            args.snapshot.write_text(json.dumps(snapshot(conn), ensure_ascii=False))
            print(f"Snapshot saved to {args.snapshot}")
            return 0
        results = check_state(conn)
        if args.against:
            results += check_against(conn, json.loads(args.against.read_text()))

    for ok, label in results:
        print(f"{'OK  ' if ok else 'FAIL'} {label}")
    return 0 if all(ok for ok, _ in results) else 1


if __name__ == "__main__":
    sys.exit(main())
