# App iOS « Au Soleil »

App SwiftUI native, cliente de l'API d'ausoleil.app : elle ne fait aucun calcul d'ensoleillement.
Décision et alternatives : ADR-ma-terrasse-au-soleil-001 (vault). Conventions communes :
`~/Developer/GitHub/iosapp-platform/docs/conventions.md`.

```
project.yml        projet XcodeGen (le .xcodeproj n'est pas versionné)
TerrasseKit/       paquet Swift : modèles et client de l'API, favoris, règles, textes, couleurs
Ausoleil/          l'app : écrans SwiftUI
AusoleilWidget/    widget « Ma terrasse » (écran d'accueil et écran verrouillé)
```

## Commandes

```bash
python3 ../scripts/gen_shared.py     # après toute modification de shared/ ou des textes du web
(cd TerrasseKit && swift test)       # modèles, fixtures du contrat d'API, règles
xcodegen generate
xcodebuild -project Ausoleil.xcodeproj -scheme Ausoleil \
  -destination 'platform=iOS Simulator,name=iPhone 17' build
```

## Ce qui est généré (ne pas modifier à la main)

- `TerrasseKit/Sources/TerrasseKit/Generated/*.swift` : couleurs, règles et lieux de `shared/`.
- `TerrasseKit/Sources/TerrasseKit/Resources/*.lproj/Localizable.strings` : textes du web
  (`frontend/src/i18n/locales`) et textes propres à iOS (`shared/strings.ios.json`).
- `AusoleilWidget/*.lproj/Localizable.strings` et `Ausoleil/*.lproj/InfoPlist.strings`.

Les textes s'appellent par la même clé que sur le web : `t("detail.sunUntil", ["time": "17:45"])`.

## Ouvrir directement un écran

Pour les captures et les vérifications sur simulateur :

```bash
xcrun simctl launch booted com.bmatge.ausoleil -initialRoute terrasse/583 -initialHour 13:00
# -initialRoute : terrasse/<id>, results, search, favorites, about
# -initialMode shade, -initialDate 2027-06-21
```
