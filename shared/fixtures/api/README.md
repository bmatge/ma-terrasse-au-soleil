# Fixtures du contrat d'API

Réponses de référence de l'API, lues par les tests du backend (`backend/tests/test_contract_fixtures.py`)
et par ceux du paquet Swift de l'app iOS. Un champ ajouté ou retiré d'un schéma Pydantic fait échouer
le test tant que les fixtures (donc les modèles Swift) n'ont pas suivi.

| Fichier | Endpoint | Provenance |
|---|---|---|
| `search.json` | `GET /api/terrasses/search` | réponse réelle de la prod, 21 décembre 2026 |
| `geocode.json` | `GET /api/geocode` | réponse réelle de la prod |
| `timeline_hiver_couvert.json` | `GET /api/terrasses/{id}/timeline` | réponse réelle de la prod (pas de meilleur créneau) |
| `nearby_hiver_couvert.json` | `GET /api/terrasses/nearby` | réponse réelle de la prod, réduite à 5 établissements, `has_profile` ajouté |
| `timeline_ete.json` | `GET /api/terrasses/{id}/timeline` | frise calculée par `build_timeline` pour le 21 juin 2026, profil d'horizon et météo simulés |
| `nearby_ete.json` | `GET /api/terrasses/nearby` | mêmes établissements, statuts écrits à la main pour couvrir tous les cas d'affichage |

Valeurs de statut : `/nearby` renvoie `soleil`, `mitige`, `couvert`, `ombre`, `nuit` ; `/timeline` renvoie
`ombre_batiment` à la place de `ombre`. `meteo.status` vaut `degage`, `mitige` ou `couvert`.
