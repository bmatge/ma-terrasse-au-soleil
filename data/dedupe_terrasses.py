#!/usr/bin/env python3
"""One-off cleanup of the terrasses without SIRET that the daily sync inserted again and again.

For each (adresse, typologie) without SIRET, keeps the oldest row, or the oldest one with a
commercial name if there is any, and deletes the others with their horizon profiles and sun
stats (ON DELETE CASCADE). The kept rows lose their 'F' flag, which the same bug set wrongly:
the next sync flags again those really gone.

Dry run by default. Back up the database before --apply.

Usage:
    python -m data.dedupe_terrasses [--apply]
"""
import argparse

from sqlalchemy import create_engine, text

from app.config import settings

RANKED = """
    CREATE TEMP TABLE ranked ON COMMIT DROP AS
    SELECT id, etat_administratif,
           FIRST_VALUE(id) OVER w AS keep_id
    FROM terrasses
    WHERE source = 'paris_opendata' AND COALESCE(siret, '') = ''
    WINDOW w AS (PARTITION BY COALESCE(adresse, ''), COALESCE(typologie, '')
                 ORDER BY nom_commercial IS NULL, id)
"""

SUMMARY = """
    SELECT COUNT(*) AS total,
           COUNT(*) FILTER (WHERE id = keep_id) AS kept,
           COUNT(*) FILTER (WHERE id <> keep_id) AS duplicates,
           COUNT(*) FILTER (WHERE id = keep_id AND etat_administratif = 'F') AS flags_cleared
    FROM ranked
"""


def dedupe(engine, apply: bool = False) -> dict:
    """Remove the duplicates in one transaction, or only count them. Returns the counts."""
    with engine.connect() as conn, conn.begin() as tx:
        conn.execute(text(RANKED))
        conn.execute(text("CREATE INDEX ON ranked (keep_id)"))
        stats = dict(conn.execute(text(SUMMARY)).mappings().one())
        if apply:
            conn.execute(text("""
                DELETE FROM terrasses t USING ranked r WHERE t.id = r.id AND r.id <> r.keep_id
            """))
            conn.execute(text("""
                UPDATE terrasses t SET etat_administratif = NULL
                FROM ranked r WHERE t.id = r.keep_id AND r.id = r.keep_id AND t.etat_administratif = 'F'
            """))
        else:
            tx.rollback()
    return stats


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Remove duplicated terrasses without SIRET")
    parser.add_argument("--apply", action="store_true", help="Delete for real (default: dry run)")
    args = parser.parse_args()

    result = dedupe(create_engine(settings.DATABASE_URL_SYNC), apply=args.apply)
    print("APPLIED" if args.apply else "DRY RUN, nothing changed")
    for name, value in result.items():
        print(f"  {name}: {value}")
