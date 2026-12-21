#!/usr/bin/env python3
"""Génère les fichiers dérivés de shared/ pour le web (et, plus tard, pour iOS).

shared/ est la source unique des couleurs, des règles d'affichage et des listes
de lieux. Le contexte Docker du front étant ./frontend, le front ne peut pas
importer shared/ directement : on y écrit une copie générée, versionnée.

    python3 scripts/gen_shared.py           # régénère
    python3 scripts/gen_shared.py --check   # échoue si un fichier généré est périmé
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SHARED = ROOT / "shared"
SOURCES = {"TOKENS": "tokens.json", "RULES": "rules.json", "PLACES": "places.json"}
HEADER = (
    "// Fichier généré par scripts/gen_shared.py à partir de shared/*.json.\n"
    "// Ne pas modifier à la main : modifier shared/ puis relancer le script.\n"
)


def render_typescript() -> str:
    parts = [HEADER]
    for const, filename in SOURCES.items():
        data = json.loads((SHARED / filename).read_text(encoding="utf-8"))
        body = json.dumps(data, ensure_ascii=False, indent=2)
        parts.append(f"export const {const} = {body};\n")
    return "\n".join(parts)


def outputs() -> dict[Path, str]:
    return {ROOT / "frontend/src/generated/shared.ts": render_typescript()}


def main() -> int:
    check = "--check" in sys.argv[1:]
    stale = []
    for path, content in outputs().items():
        current = path.read_text(encoding="utf-8") if path.exists() else None
        if current == content:
            continue
        if check:
            stale.append(path.relative_to(ROOT))
        else:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(content, encoding="utf-8")
            print(f"écrit : {path.relative_to(ROOT)}")
    if stale:
        print("Fichiers générés périmés, relancer scripts/gen_shared.py :", file=sys.stderr)
        for path in stale:
            print(f"  {path}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
