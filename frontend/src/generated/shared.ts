// Fichier généré par scripts/gen_shared.py à partir de shared/*.json.
// Ne pas modifier à la main : modifier shared/ puis relancer le script.

export const TOKENS = {
  "themes": {
    "sun": {
      "bg": "#FFFBF2",
      "bgCard": "#FFFFFF",
      "accent": "#B45309",
      "accentLight": "#FEF3C7",
      "accentDark": "#92400E",
      "text": "#1C1917",
      "textSoft": "#57534E",
      "textMuted": "#78716C",
      "border": "#E7E0D5",
      "badge": "#FDE68A",
      "badgeText": "#78350F",
      "gradientFrom": "#B45309",
      "gradientTo": "#92400E",
      "shadowColor": "#B45309",
      "shadowOpacity": 0.15
    },
    "shade": {
      "bg": "#F0F4F8",
      "bgCard": "#FFFFFF",
      "accent": "#2563EB",
      "accentLight": "#DBEAFE",
      "accentDark": "#1D4ED8",
      "text": "#1E293B",
      "textSoft": "#475569",
      "textMuted": "#64748B",
      "border": "#CBD5E1",
      "badge": "#BFDBFE",
      "badgeText": "#1E40AF",
      "gradientFrom": "#2563EB",
      "gradientTo": "#1D4ED8",
      "shadowColor": "#1D4ED8",
      "shadowOpacity": 0.15
    }
  },
  "status": {
    "soleil": {
      "labelKey": "status.soleil",
      "color": "#92400E",
      "icon": "sun"
    },
    "mitige": {
      "labelKey": "status.mitige",
      "color": "#78350F",
      "icon": "sun"
    },
    "couvert": {
      "labelKey": "status.couvert",
      "color": "#4B5563",
      "icon": "shade"
    },
    "ombre": {
      "labelKey": "status.ombre",
      "color": "#374151",
      "icon": "shade"
    },
    "ombre_batiment": {
      "labelKey": "status.ombre_batiment",
      "color": "#374151",
      "icon": "shade"
    },
    "nuit": {
      "labelKey": "status.nuit",
      "color": "#334155",
      "icon": "shade"
    }
  },
  "statusBadgeBackground": {
    "sun": "#FEF3C7",
    "shade": "#F3F4F6"
  },
  "uv": {
    "low": "#166534",
    "moderate": "#854D0E",
    "high": "#9A3412",
    "veryHigh": "#991B1B"
  },
  "alert": {
    "bg": "#FEE2E2",
    "border": "#FECACA",
    "text": "#DC2626",
    "icon": "#EF4444"
  },
  "favorite": "#EF4444"
};

export const RULES = {
  "sunnyStatuses": [
    "soleil",
    "mitige"
  ],
  "fallbackStatus": "ombre",
  "hours": [
    "09:00",
    "10:00",
    "11:00",
    "12:00",
    "13:00",
    "14:00",
    "15:00",
    "16:00",
    "17:00",
    "18:00",
    "19:00"
  ],
  "defaultRadiusM": 200,
  "placeTypes": {
    "map": {
      "restaurant": "restaurant",
      "meal_takeaway": "restaurant",
      "cafe": "cafe",
      "bar": "cafe",
      "bakery": "autre",
      "night_club": "autre",
      "ice_cream_shop": "autre"
    },
    "fallback": "autre",
    "labelKeys": {
      "restaurant": "placeType.restaurant",
      "cafe": "placeType.cafe",
      "autre": "placeType.autre"
    }
  },
  "uvLevels": [
    {
      "max": 2,
      "level": "low",
      "labelKey": "uv.uvLow"
    },
    {
      "max": 5,
      "level": "moderate",
      "labelKey": "uv.uvModerate"
    },
    {
      "max": 7,
      "level": "high",
      "labelKey": "uv.uvHigh"
    },
    {
      "max": null,
      "level": "veryHigh",
      "labelKey": "uv.uvVeryHigh"
    }
  ]
};

export const PLACES = {
  "metroStations": [
    "Abbesses",
    "Alexandre Dumas",
    "Alma-Marceau",
    "Alésia",
    "Anvers",
    "Argentine",
    "Arts et Métiers",
    "Assemblée Nationale",
    "Avenue Émile Zola",
    "Avron",
    "Balard",
    "Barbès-Rochechouart",
    "Bastille",
    "Bel-Air",
    "Belleville",
    "Bercy",
    "Bibliothèque François Mitterrand",
    "Bir-Hakeim",
    "Blanche",
    "Boissière",
    "Bolivar",
    "Bonne Nouvelle",
    "Botzaris",
    "Boucicaut",
    "Bourse",
    "Brochant",
    "Bréguet-Sabin",
    "Buttes Chaumont",
    "Buzenval",
    "Cadet",
    "Cambronne",
    "Campo-Formio",
    "Cardinal Lemoine",
    "Censier-Daubenton",
    "Champs-Élysées - Clemenceau",
    "Chardon-Lagache",
    "Charles Michels",
    "Charles de Gaulle - Étoile",
    "Charonne",
    "Chaussée d'Antin - La Fayette",
    "Chemin Vert",
    "Chevaleret",
    "Château Rouge",
    "Château d'Eau",
    "Château-Landon",
    "Châtelet",
    "Cité",
    "Cluny-La Sorbonne",
    "Colonel Fabien",
    "Commerce",
    "Concorde",
    "Convention",
    "Corentin Cariou",
    "Corvisart",
    "Cour Saint-Émilion",
    "Courcelles",
    "Couronnes",
    "Crimée",
    "Danube",
    "Daumesnil",
    "Denfert-Rochereau",
    "Dugommier",
    "Dupleix",
    "Duroc",
    "Edgar Quinet",
    "Europe",
    "Exelmans",
    "Faidherbe-Chaligny",
    "Falguière",
    "Filles du Calvaire",
    "Franklin D. Roosevelt",
    "Félix Faure",
    "Gambetta",
    "Gare d'Austerlitz",
    "Gare de Lyon",
    "Gare de l'Est",
    "Gare du Nord",
    "Gaîté",
    "George V",
    "Glacière",
    "Goncourt",
    "Grands Boulevards",
    "Guy Môquet",
    "Havre-Caumartin",
    "Hôtel de Ville",
    "Invalides",
    "Iéna",
    "Jacques Bonsergent",
    "Jasmin",
    "Jaurès",
    "Javel-André Citroën",
    "Jourdain",
    "Jules Joffrin",
    "Jussieu",
    "Kléber",
    "La Chapelle",
    "La Fourche",
    "La Motte-Picquet-Grenelle",
    "La Muette",
    "La Tour-Maubourg",
    "Lamarck-Caulaincourt",
    "Laumière",
    "Le Peletier",
    "Ledru-Rollin",
    "Les Gobelins",
    "Liège",
    "Louis Blanc",
    "Lourmel",
    "Louvre - Rivoli",
    "Luxembourg",
    "Mabillon",
    "Madeleine",
    "Mairie du 18e",
    "Maison Blanche",
    "Maraîchers",
    "Marcadet-Poissonniers",
    "Marx Dormoy",
    "Maubert-Mutualité",
    "Michel Bizot",
    "Michel-Ange-Auteuil",
    "Michel-Ange-Molitor",
    "Mirabeau",
    "Miromesnil",
    "Monceau",
    "Montgallet",
    "Montparnasse-Bienvenüe",
    "Mouton-Duvernet",
    "Ménilmontant",
    "Nation",
    "Nationale",
    "Notre-Dame-de-Lorette",
    "Notre-Dame-des-Champs",
    "Oberkampf",
    "Odéon",
    "Olympiades",
    "Opéra",
    "Ourcq",
    "Palais Royal - Musée du Louvre",
    "Parmentier",
    "Passy",
    "Pasteur",
    "Pelleport",
    "Pereire",
    "Pernety",
    "Philippe Auguste",
    "Picpus",
    "Pigalle",
    "Place Monge",
    "Place d'Italie",
    "Place de Clichy",
    "Place des Fêtes",
    "Plaisance",
    "Poissonnière",
    "Pont Cardinet",
    "Pont Marie",
    "Pont Neuf",
    "Pont de l'Alma",
    "Porte Dauphine",
    "Porte Dorée",
    "Porte Maillot",
    "Porte d'Auteuil",
    "Porte d'Italie",
    "Porte d'Ivry",
    "Porte d'Orléans",
    "Porte de Bagnolet",
    "Porte de Champerret",
    "Porte de Charenton",
    "Porte de Choisy",
    "Porte de Clichy",
    "Porte de Clignancourt",
    "Porte de Montreuil",
    "Porte de Pantin",
    "Porte de Saint-Cloud",
    "Porte de Saint-Ouen",
    "Porte de Vanves",
    "Porte de Versailles",
    "Porte de Vincennes",
    "Porte de la Chapelle",
    "Porte de la Villette",
    "Porte des Lilas",
    "Pré-Saint-Gervais",
    "Pyramides",
    "Pyrénées",
    "Père Lachaise",
    "Quai de la Gare",
    "Quai de la Rapée",
    "Quatre-Septembre",
    "Rambuteau",
    "Ranelagh",
    "Raspail",
    "Rennes",
    "Reuilly-Diderot",
    "Richard-Lenoir",
    "Richelieu-Drouot",
    "Riquet",
    "Rome",
    "Rue Saint-Maur",
    "Rue de la Pompe",
    "Rue des Boulets",
    "Rue du Bac",
    "Réaumur-Sébastopol",
    "République",
    "Saint-Ambroise",
    "Saint-Augustin",
    "Saint-Fargeau",
    "Saint-François-Xavier",
    "Saint-Georges",
    "Saint-Germain-des-Prés",
    "Saint-Jacques",
    "Saint-Lazare",
    "Saint-Marcel",
    "Saint-Maur",
    "Saint-Michel",
    "Saint-Paul",
    "Saint-Philippe du Roule",
    "Saint-Placide",
    "Saint-Sulpice",
    "Saint-Sébastien-Froissart",
    "Sentier",
    "Simplon",
    "Solférino",
    "Stalingrad",
    "Strasbourg-Saint-Denis",
    "Sully - Morland",
    "Sèvres-Babylone",
    "Sèvres-Lecourbe",
    "Ségur",
    "Temple",
    "Ternes",
    "Tolbiac",
    "Trinité-d'Estienne d'Orves",
    "Trocadéro",
    "Tuileries",
    "Télégraphe",
    "Vaneau",
    "Varenne",
    "Vaugirard",
    "Vavin",
    "Victor Hugo",
    "Villiers",
    "Volontaires",
    "Voltaire",
    "Wagram",
    "École Militaire",
    "Église d'Auteuil",
    "Étienne Marcel"
  ],
  "kpiStations": [
    {
      "name": "Bastille",
      "lat": 48.8533,
      "lon": 2.3692
    },
    {
      "name": "République",
      "lat": 48.8675,
      "lon": 2.3637
    },
    {
      "name": "Oberkampf",
      "lat": 48.8649,
      "lon": 2.3681
    },
    {
      "name": "Ledru-Rollin",
      "lat": 48.8515,
      "lon": 2.3767
    },
    {
      "name": "Nation",
      "lat": 48.8485,
      "lon": 2.396
    },
    {
      "name": "Reuilly-Diderot",
      "lat": 48.8474,
      "lon": 2.3866
    },
    {
      "name": "Dupleix",
      "lat": 48.8505,
      "lon": 2.2937
    },
    {
      "name": "Odéon",
      "lat": 48.8522,
      "lon": 2.3387
    },
    {
      "name": "Gambetta",
      "lat": 48.8653,
      "lon": 2.3985
    },
    {
      "name": "Place d'Italie",
      "lat": 48.8312,
      "lon": 2.3555
    },
    {
      "name": "Belleville",
      "lat": 48.872,
      "lon": 2.3766
    },
    {
      "name": "Arts et Métiers",
      "lat": 48.8653,
      "lon": 2.3562
    },
    {
      "name": "Saint-Paul",
      "lat": 48.8552,
      "lon": 2.3612
    },
    {
      "name": "Père Lachaise",
      "lat": 48.8625,
      "lon": 2.3867
    },
    {
      "name": "Censier-Daubenton",
      "lat": 48.8408,
      "lon": 2.3519
    },
    {
      "name": "Voltaire",
      "lat": 48.8578,
      "lon": 2.3804
    },
    {
      "name": "Bercy",
      "lat": 48.8401,
      "lon": 2.3796
    },
    {
      "name": "Ménilmontant",
      "lat": 48.8669,
      "lon": 2.3834
    }
  ]
};
