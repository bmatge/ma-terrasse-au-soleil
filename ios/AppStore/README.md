# Fiche App Store

Tout ce qui est saisi dans App Store Connect pour la version 1.0 (app `6850372593`, identifiant de lot
`com.bmatge.ausoleil`). La fiche a été remplie par l'API App Store Connect le 21 décembre 2026, à partir
des fichiers de ce dossier.

## Textes

Un fichier par champ dans `metadata/<langue>/` (disposition compatible avec `fastlane deliver`, sans en dépendre).

| Langue | Public visé | Nom de la fiche |
|---|---|---|
| `fr-FR` (principale) | Parisiens : l'app du quotidien, tutoiement | Au soleil |
| `en-US` | Touristes | Au Soleil: Sunny Paris Cafés |
| `ja` | Touristes | Au Soleil：パリの日なたテラス |
| `zh-Hans` | Touristes | Au Soleil：巴黎阳光露台 |

| Champ | Fichier | Limite |
|---|---|---|
| Nom | `name.txt` | 30 |
| Sous-titre | `subtitle.txt` | 30 |
| Texte promotionnel | `promotional_text.txt` | 170 |
| Description | `description.txt` | 4 000 |
| Mots-clés | `keywords.txt` | 100 |
| URL d'assistance | `support_url.txt` | |
| URL de confidentialité | `privacy_url.txt` | |
| URL marketing | `marketing_url.txt` | |

Les textes japonais et chinois n'ont pas été relus par un locuteur natif. Sous l'icône, l'app affiche
« Au Soleil » (`CFBundleDisplayName`).

## Captures d'écran

`scripts/store_screenshots.sh` les régénère dans `screenshots/<langue>/iphone-6.9/` (1320 × 2868, sans
couche alpha) : il crée un simulateur iPhone 17 Pro Max, y lance l'app avec les arguments de
démonstration, puis le supprime. L'app est réservée à l'iPhone : seul le format 6,9 pouces est fourni,
App Store Connect le réduit pour les autres tailles.

| Fichier | Écran |
|---|---|
| `01-accueil.png` | Accueil : compteur autour d'Odéon, favoris avec leur ensoleillement |
| `02-resultats.png` | Terrasses au soleil autour d'Odéon, en liste |
| `03-fiche.png` | Fiche d'une terrasse : meilleur créneau, carte en relief, frise horaire |
| `04-carte.png` | Les mêmes résultats sur la carte |
| `05-ombre.png` | Mode Ombre |

Les données sont celles de la prod pour le 31 décembre 2026 à 13 h, seul jour dégagé des prévisions au
moment des captures (`DEMO_NOW`). Les favoris affichés sont fictifs et ne sont pas enregistrés. À refaire
aux beaux jours : les captures seront plus parlantes avec une frise horaire d'été.

## Bannières

`header/make_header.py` (Pillow) dessine les bannières dans `header/<langue>/` : en-tête de page produit
(5244 × 2950 et 3840 × 1646) et visuel des résultats de recherche (3840 × 2560 et 1920 × 1280). Seul le
sous-titre change d'une langue à l'autre ; il est lu dans `metadata/<langue>/subtitle.txt`. Ces visuels ne
sont pas envoyés par l'API : ils servent aux demandes de mise en avant et aux pages promotionnelles.

## Informations sur l'app

| Rubrique | Valeur enregistrée |
|---|---|
| Langue principale | Français (France) |
| Catégorie principale | Cuisine et boissons |
| Catégorie secondaire | Voyages |
| Prix | Gratuit, sans achat intégré |
| Droits sur le contenu | Contient du contenu tiers (données ouvertes de la Ville de Paris, BD TOPO IGN, Open-Meteo, informations d'établissements) |
| Copyright | 2026 Bertrand Matge |
| Chiffrement | Aucun (`ITSAppUsesNonExemptEncryption = false`) |

## Classification par âge

Toutes les rubriques à « Aucun » ou « Non », sauf « Alcool, tabac ou drogues » à « Rare ou modéré » : l'app
recense des bars et parle de « boire un verre ». Résultat : 12+. Passer cette rubrique à « Aucun » ramène
la fiche à 4+ ; c'est un choix de l'auteur.

## Confidentialité de l'app (à saisir à la main)

Le questionnaire « Confidentialité de l'app » ne se remplit pas par l'API. Éléments pour y répondre,
détaillés dans la politique publiée (<https://apps.matge.com/ausoleil/confidentialite/>) :

- Aucun compte, aucune publicité, aucun outil de mesure, aucun suivi.
- Position : envoyée au serveur d'ausoleil.app uniquement sur « Autour de moi », pour répondre à la
  recherche ; non enregistrée en base, non rattachée à un identifiant.
- Pas de formulaire de contact dans l'app (retiré le 22 décembre 2026) : l'onglet Infos renvoie vers la
  page d'assistance du site. L'app ne demande donc ni nom ni adresse e-mail.
- Journal d'accès du serveur : constaté le 22 décembre 2026, il gardait l'adresse IP complète et
  l'adresse demandée avec les coordonnées, sans limite de durée. Corrigé dans le dépôt : IP tronquée,
  plus aucun paramètre de requête (ni coordonnées ni texte recherché), un fichier par jour supprimé
  après six mois. **À déployer en prod avant de répondre au questionnaire** ; la politique publiée
  sera alignée au même moment.

`PrivacyInfo.xcprivacy` (app et widget) déclare l'usage de `UserDefaults` (motifs `CA92.1` et `1C8F.1`).

## Notes pour la vérification

Texte complet en anglais dans `review_notes.txt`. Il répond d'avance aux sept points qu'Apple demande
aux nouvelles apps (règle 2.1 « Information Needed », reçue pour deux autres apps le 21 décembre 2026) :
objet et public, accès aux fonctions, services externes, différences régionales, données de tiers,
comptes / contenus / achats.

Enregistré dans App Store Connect le 22 décembre 2026, avec les coordonnées de contact (les mêmes que
pour Ball Drop Duel). L'API refuse toute mise à jour des notes sans ces coordonnées.

### Vidéo à joindre

Apple demande un enregistrement d'écran fait sur un iPhone réel, avec la dernière version d'iOS, qui
commence au lancement de l'app. À joindre dans la même section (pièce jointe), avant de soumettre.
La première phrase des notes annonce cette vidéo : la retirer si la vidéo n'est pas jointe.

Déroulé, environ une minute et demie, avec le build envoyé à Apple (TestFlight) fraîchement installé :

1. Écran d'accueil de l'iPhone, toucher l'icône : lancement.
2. Les quatre pages de présentation, puis « Plus tard » ou l'autorisation de position.
3. Accueil > « Choisir un lieu » > saisir « Odéon » > lancer la recherche.
4. Liste des résultats, changement d'heure, passage à la carte.
5. Ouvrir une terrasse : frise heure par heure, carte 3D, Look Around, itinéraire.
6. Toucher le cœur, revenir à l'accueil : le favori apparaît avec son état.
7. « Autour de moi » (à Paris, la liste se remplit).
8. « À propos » : sources des données, lien vers la page d'assistance.
9. Retour à l'écran d'accueil de l'iPhone, ajout du widget « Ma terrasse ».

## Reste à faire avant de soumettre

- Questionnaire de confidentialité (réponses ci-dessus) et vidéo à joindre aux notes de vérification.
- Disponibilité : ouverte dans les 175 pays et dans les futurs, prix gratuit.
- Envoi d'un build (`bin/iosapp archive ausoleil` puis `upload`, depuis `iosapp-platform`), sur demande.
- Relecture du japonais et du chinois.
