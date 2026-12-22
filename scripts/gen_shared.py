#!/usr/bin/env python3
"""Génère les fichiers dérivés de shared/ pour le web et pour l'app iOS.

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


IOS_KIT = ROOT / "ios/TerrasseKit/Sources/TerrasseKit"
LOCALES = ROOT / "frontend/src/i18n/locales"
# Code de langue du web -> dossier .lproj
LANGUAGES = {"fr": "fr", "en": "en", "es": "es", "de": "de", "ja": "ja", "zh": "zh-Hans"}
SWIFT_HEADER = HEADER + "// swiftlint:disable all\n"


def load(filename: str):
    return json.loads((SHARED / filename).read_text(encoding="utf-8"))


def swift_str(value: str) -> str:
    return json.dumps(value, ensure_ascii=False)


def swift_hex(color: str) -> str:
    return "0x" + color.lstrip("#").upper()


def render_swift_theme() -> str:
    tokens = load("tokens.json")
    sun = tokens["themes"]["sun"]
    colors = [k for k, v in sun.items() if isinstance(v, str)]
    lines = [SWIFT_HEADER, "import SwiftUI", "",
             "public extension Color {",
             "  init(hex: UInt32) {",
             "    self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,",
             "              blue: Double(hex & 0xFF) / 255, opacity: 1)",
             "  }",
             "}", "",
             "/// Couleurs d'un thème (soleil ou ombre), issues de shared/tokens.json.",
             "public struct ThemePalette: Sendable {"]
    lines += [f"  public let {name}: Color" for name in colors]
    lines += ["  public let shadowOpacity: Double",
              "  public var shadow: Color { shadowColor.opacity(shadowOpacity) }",
              "  public var gradient: LinearGradient {",
              "    LinearGradient(colors: [gradientFrom, gradientTo], startPoint: .topLeading, endPoint: .bottomTrailing)",
              "  }",
              "}", "", "public enum Theme {"]
    for mode, values in tokens["themes"].items():
        args = ", ".join(f"{name}: Color(hex: {swift_hex(values[name])})" for name in colors)
        lines.append(f"  public static let {mode} = ThemePalette({args}, shadowOpacity: {values['shadowOpacity']})")
    lines += ["", "  /// Couleur du texte d'un statut ; `icon` vaut \"sun\" ou \"shade\".",
              "  public static let status: [String: (labelKey: String, color: Color, icon: String)] = ["]
    for key, cfg in tokens["status"].items():
        lines.append(f"    {swift_str(key)}: ({swift_str(cfg['labelKey'])}, Color(hex: {swift_hex(cfg['color'])}), {swift_str(cfg['icon'])}),")
    lines += ["  ]",
              f"  public static let statusBadgeSun = Color(hex: {swift_hex(tokens['statusBadgeBackground']['sun'])})",
              f"  public static let statusBadgeShade = Color(hex: {swift_hex(tokens['statusBadgeBackground']['shade'])})",
              "  public static let uv: [String: Color] = ["]
    lines += [f"    {swift_str(k)}: Color(hex: {swift_hex(v)})," for k, v in tokens["uv"].items()]
    lines += ["  ]"]
    lines += [f"  public static let alert{k[0].upper() + k[1:]} = Color(hex: {swift_hex(v)})" for k, v in tokens["alert"].items()]
    lines += [f"  public static let favorite = Color(hex: {swift_hex(tokens['favorite'])})", "}", ""]
    return "\n".join(lines)


def render_swift_shared() -> str:
    rules, places = load("rules.json"), load("places.json")
    pt = rules["placeTypes"]

    def str_list(values):
        return "[" + ", ".join(swift_str(v) for v in values) + "]"

    def str_dict(values):
        return "[" + ", ".join(f"{swift_str(k)}: {swift_str(v)}" for k, v in values.items()) + "]"

    lines = [SWIFT_HEADER, "/// Règles d'affichage partagées avec le web (shared/rules.json).",
             "public enum SharedRules {",
             f"  public static let sunnyStatuses: Set<String> = {str_list(rules['sunnyStatuses'])}",
             f"  public static let fallbackStatus = {swift_str(rules['fallbackStatus'])}",
             f"  public static let hours: [String] = {str_list(rules['hours'])}",
             f"  public static let defaultRadiusM = {rules['defaultRadiusM']}",
             f"  public static let placeTypeMap: [String: String] = {str_dict(pt['map'])}",
             f"  public static let placeTypeFallback = {swift_str(pt['fallback'])}",
             f"  public static let placeTypeLabelKeys: [String: String] = {str_dict(pt['labelKeys'])}",
             "  /// Seuils d'indice UV, du plus bas au plus haut ; `max` nul pour le dernier.",
             "  public static let uvLevels: [(max: Double?, level: String, labelKey: String)] = ["]
    for lvl in rules["uvLevels"]:
        mx = "nil" if lvl["max"] is None else str(float(lvl["max"]))
        lines.append(f"    ({mx}, {swift_str(lvl['level'])}, {swift_str(lvl['labelKey'])}),")
    lines += ["  ]", "}", "",
              "/// Lieux proposés par la recherche (shared/places.json).",
              "public enum SharedPlaces {",
              "  public static let metroStations: [String] = ["]
    lines += [f"    {swift_str(s)}," for s in places["metroStations"]]
    lines += ["  ]", "  public static let kpiStations: [(name: String, lat: Double, lon: Double)] = ["]
    lines += [f"    ({swift_str(s['name'])}, {s['lat']}, {s['lon']})," for s in places["kpiStations"]]
    lines += ["  ]", "}", ""]
    return "\n".join(lines)


def flatten(data: dict, prefix: str = "") -> dict[str, str]:
    out: dict[str, str] = {}
    for key, value in data.items():
        if isinstance(value, dict):
            out.update(flatten(value, f"{prefix}{key}."))
        else:
            out[f"{prefix}{key}"] = value
    return out


def render_strings(lang: str) -> str:
    """Localizable.strings d'une langue : textes du web + textes propres à iOS."""
    strings = flatten(json.loads((LOCALES / f"{lang}.json").read_text(encoding="utf-8")))
    for key, translations in load("strings.ios.json").items():
        strings[key] = translations[lang]
    lines = ["/* Généré par scripts/gen_shared.py : ne pas modifier à la main. */"]
    for key in sorted(strings):
        lines.append(f"{swift_str(key)} = {swift_str(strings[key])};")
    return "\n".join(lines) + "\n"


def render_ios_subset(lang: str, prefix: str) -> str:
    lines = ["/* Généré par scripts/gen_shared.py : ne pas modifier à la main. */"]
    for key, translations in sorted(load("strings.ios.json").items()):
        if key.startswith(prefix):
            lines.append(f"{swift_str(key)} = {swift_str(translations[lang])};")
    return "\n".join(lines) + "\n"


def render_info_plist(lang: str) -> str:
    usage = load("strings.ios.json")["ios.locationUsage"][lang]
    return ("/* Généré par scripts/gen_shared.py : ne pas modifier à la main. */\n"
            f"NSLocationWhenInUseUsageDescription = {swift_str(usage)};\n")


def outputs() -> dict[Path, str]:
    out = {
        ROOT / "frontend/src/generated/shared.ts": render_typescript(),
        IOS_KIT / "Generated/Theme.generated.swift": render_swift_theme(),
        IOS_KIT / "Generated/Shared.generated.swift": render_swift_shared(),
    }
    for lang, lproj in LANGUAGES.items():
        out[IOS_KIT / f"Resources/{lproj}.lproj/Localizable.strings"] = render_strings(lang)
        # Les titres des App Intents sont extraits à la compilation : ils doivent se
        # trouver dans la table de chaînes de l'extension elle-même.
        out[ROOT / f"ios/AusoleilWidget/{lproj}.lproj/Localizable.strings"] = render_ios_subset(lang, "ios.widget.")
        out[ROOT / f"ios/Ausoleil/{lproj}.lproj/InfoPlist.strings"] = render_info_plist(lang)
    return out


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
