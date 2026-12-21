#!/bin/bash
# Captures d'écran de la fiche App Store (iPhone 6,9 pouces, 1320 × 2868), en quatre langues.
#   ios/scripts/store_screenshots.sh [fr-FR en-US ja zh-Hans]
# Crée un simulateur dédié, y lance l'app (build Debug) avec les arguments de démonstration
# (voir AppClock.swift et AppModel.swift), puis le supprime. Les données viennent de la prod :
# DEMO_NOW doit être une date couverte par les prévisions météo (16 jours), de préférence dégagée.
# Demande Pillow pour retirer la couche alpha, refusée par App Store Connect.
set -euo pipefail
cd "$(dirname "$0")/.."
DEMO_NOW="${DEMO_NOW:-2026-12-31T13:00}"
PLACE="Odéon|48.8522|2.3387"
DETAIL="terrasse/11839"
FAVORITES="11839|Le Comptoir du Relais|5 carrefour de l'Odéon;929|Café des Phares|7 place de la Bastille;4512|Au Petit Montmartre|16 place des Abbesses"
LOCALES=("$@"); [ ${#LOCALES[@]} -eq 0 ] && LOCALES=(fr-FR en-US ja zh-Hans)
BUNDLE=com.bmatge.ausoleil
SIM="Ausoleil-Captures"

xcodegen generate >/dev/null
xcodebuild -project Ausoleil.xcodeproj -scheme Ausoleil -configuration Debug \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath build build -quiet
UDID=$(xcrun simctl create "$SIM" com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro-Max)
trap 'xcrun simctl delete "$UDID" >/dev/null 2>&1 || true' EXIT
xcrun simctl boot "$UDID" && xcrun simctl bootstatus "$UDID" >/dev/null
xcrun simctl install "$UDID" build/Build/Products/Debug-iphonesimulator/Ausoleil.app
xcrun simctl status_bar "$UDID" override --time "9:41" --batteryState charged --batteryLevel 100 \
  --wifiBars 3 --cellularBars 4 --dataNetwork wifi

shot() {  # shot <dossier> <nom> <arguments de lancement…>
  local dir=$1 name=$2; shift 2
  xcrun simctl terminate "$UDID" $BUNDLE >/dev/null 2>&1 || true
  xcrun simctl launch "$UDID" $BUNDLE -onboardingDone YES -demoNow "$DEMO_NOW" "$@" >/dev/null
  sleep "${WAIT:-9}"
  xcrun simctl io "$UDID" screenshot "$dir/$name.png" >/dev/null 2>&1
  python3 -c "from PIL import Image; import sys; Image.open(sys.argv[1]).convert('RGB').save(sys.argv[1], optimize=True)" "$dir/$name.png"
  echo "$dir/$name.png"
}

for locale in "${LOCALES[@]}"; do
  case $locale in
    fr-FR) lang=fr; region=fr_FR ;;
    en-US) lang=en; region=en_US ;;
    ja) lang=ja; region=ja_JP ;;
    zh-Hans) lang=zh-Hans; region=zh_CN ;;
    *) echo "langue inconnue : $locale" >&2; exit 1 ;;
  esac
  dir="AppStore/screenshots/$locale/iphone-6.9"; mkdir -p "$dir"
  L=(-AppleLanguages "($lang)" -AppleLocale "$region")
  shot "$dir" 01-accueil "${L[@]}" -demoStation "Odéon" -demoFavorites "$FAVORITES"
  shot "$dir" 02-resultats "${L[@]}" -initialRoute results -initialPlace "$PLACE"
  shot "$dir" 03-fiche "${L[@]}" -initialRoute "$DETAIL"
  shot "$dir" 04-carte "${L[@]}" -initialRoute results -initialPlace "$PLACE" -initialMap YES
  shot "$dir" 05-ombre "${L[@]}" -initialRoute results -initialPlace "$PLACE" -initialMode shade
done
