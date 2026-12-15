# Climat et énergie solaire

Application iOS réalisée en SwiftUI pour le module Développement Nomade Natif (Master 2, Université d'Orléans).

Binôme : Aïcha GAHLAS (interface : écrans, view models, design) et Fatima AISSAT (back-end : services, calculs, tests).

Dépôt Git : https://github.com/GahlasAicha/climat-solaire

L'application répond à quatre questions pour un lieu choisi :
- Climat : de combien le lieu s'est-il réchauffé depuis 1981 ? (NASA POWER, T2M)
- Soleil : combien produiraient des panneaux solaires sur un toit ? (NASA POWER, ALLSKY_SFC_SW_DWN)
- Budget : au bout de combien d'années l'installation est-elle remboursée ? (tarif CRE + production de l'onglet Soleil)
- Feux : combien de feux les satellites ont-ils détectés autour du lieu ? (NASA FIRMS, VIIRS)

## 1. Framework et versions

- Framework : SwiftUI
- Xcode : 27.0 (build 27A266a)
- iOS minimum : 17.0 (pour @Observable, Swift Charts et MapReader)
- Testé sur le simulateur iPhone 18 Pro (iOS 27)
- Pas de bibliothèque externe, seulement les frameworks Apple : SwiftUI, Charts, MapKit, CoreLocation, Observation, Swift Testing.


## 2. Compiler et lancer

1. Ouvrir ClimatSolaire.xcodeproj dans Xcode.
2. Ajouter la clé NASA FIRMS (voir plus bas).
3. Choisir un simulateur iPhone puis lancer avec Cmd+R.
4. Les tests se lancent avec Cmd+U. Ils n'utilisent pas le réseau (faux client HTTP).

### Clé NASA FIRMS

La clé n'est pas dans le dépôt : le fichier Secrets.xcconfig est dans le .gitignore.

1. Demander une clé gratuite sur https://firms.modaps.eosdis.nasa.gov/api/map_key/
2. À la racine du projet, copier Secrets.example.xcconfig en Secrets.xcconfig.
3. Dans Secrets.xcconfig, écrire la ligne : FIRMS_MAP_KEY = votre_cle
4. Vérifier dans Xcode : projet ClimatSolaire > Info > Configurations, Debug et Release doivent utiliser "Secrets".

Xcode met la valeur dans Info.plist (FIRMS_MAP_KEY = $(FIRMS_MAP_KEY)) et l'application la lit dans AppConfig.firmsKey. Sans clé, l'onglet Feux affiche un message d'erreur, les trois autres onglets marchent normalement.

### Position dans le simulateur

Le simulateur n'a pas de GPS. Pour tester le bouton "Utiliser ma position", il faut lui donner une position, par exemple dans le Terminal :

    xcrun simctl location booted set 47.9029,1.9093

On peut aussi passer par Debug > Simulate Location dans Xcode. Sans position, l'application affiche un message et on peut toujours chercher un lieu ou faire un appui long sur la carte.


## 3. API utilisées

| Donnée | API | Remarques |
|---|---|---|
| Température et ensoleillement | NASA POWER (point, monthly) | Les valeurs du mois 13 sont les moyennes annuelles. Les réponses sont gardées en cache (dossier Caches) et un petit message le signale. |
| Feux | NASA FIRMS (area, CSV) | Une requête est limitée à 5 jours, donc la période est découpée en tranches envoyées en parallèle (4 au maximum en même temps). Source NRT pour les 60 derniers jours, SP (archive) sinon. Période limitée à 92 jours. |
| Prix de l'électricité | CRE, via l'API tabulaire de data.gouv.fr (ressource c13d05e5-9e55-4d03-bf7e-042a2ade7e49) | Tarif bleu option Base 6 kVA, ligne en vigueur aujourd'hui. Les nombres sont écrits avec une virgule ("0,1952") et sont convertis. |
| Recherche de lieu | Nominatim (OpenStreetMap) | User-Agent propre à l'application, recherche seulement quand on valide (pas à chaque lettre), 1 requête par seconde au maximum. |
| Carte | MapKit | Pas de clé. L'appui long est converti en coordonnées avec MapReader. |

Chaque écran indique la source de ses données.


## 4. Hypothèses de calcul

Les constantes sont dans Config/Constants.swift.

Climat (F1)
- Température moyenne annuelle à 2 m (T2M), de 1981 à la dernière année complète.
- Résultat principal : la pente de la droite de tendance (moindres carrés) en °C par décennie. Elle utilise toutes les années, donc une année exceptionnelle la fait peu bouger.
- On affiche aussi l'écart entre la moyenne des 10 dernières années et celle des 10 premières, plus parlant mais plus sensible aux années atypiques.

Production solaire (F2)
- Rayonnement ALLSKY_SFC_SW_DWN (ciel réel, surface horizontale, kWh/m²/jour), moyenne de chaque mois sur les 10 dernières années complètes.
- Production d'un mois = rayonnement x nombre de jours x puissance (kWc) x PR x facteur d'inclinaison.
- PR (ratio de performance) = 0,80 pour les pertes (onduleur, câbles, chaleur, poussière).
- Facteur d'inclinaison = 1,10, parce qu'un toit incliné reçoit plus qu'une surface horizontale. C'est un ordre de grandeur (à comparer avec PVGIS).
- Si on saisit une surface : 1 m² correspond à environ 0,20 kWc (rendement 20 %).

Rentabilité (F3)
- Prix de l'installation : 2 500 € par kWc (soit 7 500 € pour 3 kWc). On peut le remplacer par le prix d'un devis.
- Prix du kWh : tarif CRE téléchargé (option Base, 6 kVA).
- Rachat du surplus : 0,011 €/kWh. C'est le tarif unique d'EDF OA pour les nouvelles installations depuis l'arrêté du 1er juin 2026 (avant, il était de 0,04 €/kWh). Avec un rachat si bas, c'est surtout l'autoconsommation qui rend l'installation rentable.
- Autoconsommation : 50 % par défaut, modifiable. Un kWh consommé fait économiser le prix du kWh, un kWh injecté rapporte le tarif de rachat.
- Hausse du prix de l'électricité : 2 % par an par défaut, modifiable.
- Les panneaux perdent 0,5 % de production par an.
- Simulation année par année sur 30 ans. Le temps de retour est l'année où les gains cumulés dépassent le prix de l'installation.

Feux (F4)
- Zone de recherche : carré de 25, 50 ou 100 km autour du lieu. L'écart en longitude est divisé par cos(latitude) car un degré de longitude est plus court quand on s'éloigne de l'équateur.
- Une détection est un pixel chaud d'environ 375 m (VIIRS), pas un incendie : un seul feu peut donner beaucoup de détections. L'application l'explique à l'utilisateur.
- Au-delà de 2 000 détections, la carte n'en affiche que 2 000 pour rester fluide.


## 5. Architecture

Le projet suit le modèle MVVM :

    ClimatSolaire/
      Models/      Location, AppError, LoadStateapp, modèles NASA POWER
      Services/    NASAPowerService (avec cache), FirmsService, CREService, GeocodingService, LocationManager, HTTPClient
      Calculs/     fonctions pures : Warming, Solar, ROI, Pricing, Geo, PowerParsing, CREParsing, FirmsParsing
      Config/      Constants (hypothèses), AppConfig (lecture de la clé)
      ViewModels/  AppState (lieu choisi et favoris), WarmingViewModel, SolarViewModel, BudgetViewModel, FiresViewModel, PlacesViewModel
      Views/       ContentView, ClimatView, SoleilView, BudgetView, FeuxView, PlacesView
      FrontEnd/    thème "Galet" : couleurs, effet de relief, composants, états de chargement et d'erreur, barre d'onglets

- Les vues ne font ni appel réseau ni calcul, elles affichent l'état des view models (classes @Observable).
- Les services renvoient des types Swift et reçoivent un HTTPClient, ce qui permet de les tester avec un faux client.
- Les calculs sont des fonctions pures, sans SwiftUI ni réseau.
- Les appels réseau utilisent async/await.
- Les favoris sont enregistrés dans UserDefaults.
- Accessibilité :
  - les textes suivent la taille choisie dans les Réglages (Dynamic Type). Seuls les gros chiffres décoratifs gardent une taille fixe. La barre d'onglets et l'en-tête limitent la taille du texte et affichent l'onglet en grand avec un appui long (Large Content Viewer) ;
  - VoiceOver : libellés sur les boutons qui n'ont qu'une icône, cartes de résultat lues d'un bloc, points des graphiques lus avec leur valeur, éléments décoratifs ignorés, onglet sélectionné annoncé ;
  - le réglage "Réduire les animations" est respecté ;
  - zones tactiles d'au moins 44 points.


## 6. Utilisation de l'IA

Nous avons utilisé Claude (Anthropic) pendant le projet, surtout pour le design "Galet" 
