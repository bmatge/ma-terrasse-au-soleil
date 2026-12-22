# shared/ — ce que le web et l'app iOS ont en commun

Source unique de tout ce qui n'est ni du calcul (il reste dans `backend/`) ni de l'interface
(écrite deux fois, en React et en SwiftUI). Décision : ADR-ma-terrasse-au-soleil-001 (vault).

| Fichier | Contenu |
|---|---|
| `tokens.json` | couleurs des thèmes soleil et ombre, des statuts, de l'indice UV |
| `rules.json` | règles d'affichage : statuts « au soleil », créneaux horaires, types de lieux, seuils UV |
| `places.json` | stations de métro proposées à la recherche, stations du compteur d'accueil |
| `fixtures/api/` | réponses de référence de l'API (voir son README) |

Les textes ne sont pas ici : leur source reste `frontend/src/i18n/locales/*.json`.

## Après une modification

```bash
python3 scripts/gen_shared.py           # régénère frontend/src/generated/shared.ts
python3 scripts/gen_shared.py --check   # ce que lance la CI
```

Le front n'importe pas `shared/` directement parce que son image Docker se construit avec
`./frontend` pour contexte : il lit la copie générée, qui est versionnée.
