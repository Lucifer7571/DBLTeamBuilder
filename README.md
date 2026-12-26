# DBL Team Builder

Application compagnon iOS (SwiftUI, iOS 16+) pour construire et analyser tes équipes **Dragon Ball Legends** : Capacités Z, Zenkai, règle du Leader, Power Resonance ULTRA, rareté **LEGEND (LR)**, couverture des couleurs, équipements et **Ma Box**.

Interface en français. Les termes du jeu sont conservés (Z-Ability / Capacité Z, Zenkai, Leader, Tag, UL, LL, SP, Strike, Blast…).

## Ce que l'app fait, et ce qu'elle ne peut pas faire

- **Elle ne lit pas l'intérieur de Dragon Ball Legends.** Le bac à sable iOS interdit à une app de lire la mémoire, les fichiers ou l'écran d'un autre jeu. Aucune donnée n'est extraite du processus du jeu, et l'app ne modifie pas le jeu (aucun risque de ban lié à une modification).
- **Ta box** se récupère avec une **vidéo** d'enregistrement d'écran pendant que tu fais défiler ta liste de personnages. L'app analyse cette vidéo avec la reconnaissance de texte d'Apple (Vision).
- **Les données du jeu** (personnages, tags, Capacités Z, Zenkai, conditions d'équipement) viennent du site public **https://dblegends.net**, puis sont gardées en cache pour fonctionner hors ligne.
- La détection de l'ouverture de Dragon Ball Legends passe par une **automatisation Raccourcis iOS**, sans jailbreak.

## Contenu du projet

| Fichier | Rôle |
| --- | --- |
| `Sources/Models.swift` | Éléments, raretés, styles, bonus, Capacité Z, Zenkai, personnage, équipe sauvegardée |
| `Sources/CharacterDatabase.swift` | Roster de départ (30 unités) + `CharacterStore` (persos perso, équipes, Ma Box, persos synchronisés) |
| `Sources/SynergyEngine.swift` | Calcul des synergies, score, conseils |
| `Sources/AutoBuilder.swift` | Sélection auto : meilleure équipe, autour d'un perso, par tag |
| `Sources/EquipmentCatalog.swift` | Catalogue d'équipements hors ligne + fusion dblegends.net |
| `Sources/AutoSelectViews.swift` | Feuille Sélection auto et inspection des 3 équipements |
| `Sources/DBLTeamBuilderApp.swift` | Point d'entrée, liens `dblteambuilder://` |
| `Sources/TeamBuilderView.swift` | Écran principal, HUD rapide, données dblegends.net, Ma Box |
| `Sources/CharacterPickerView.swift` | Sélecteur filtrable + création de perso personnalisé |
| `Sources/DBLShortcuts.swift` | App Intents et raccourcis Siri |
| `Sources/DBLegendsNetService.swift` | Synchronisation dblegends.net, cache, import, vérification des équipements |
| `Sources/BoxScannerView.swift` | Scan vidéo de la box (PhotosUI + AVFoundation + Vision) |
| `Info.plist` | Nom affiché, schéma d'URL, iOS 16 |
| `project.yml` | Projet XcodeGen |
| `.github/workflows/build-ipa.yml` | Compilation d'un `.ipa` non signé sur GitHub Actions |
| `Assets.xcassets` | Couleur d'accent et icône d'application 1024×1024 |

## Compiler en `.ipa`

### Option A — Xcode + XcodeGen (recommandé)

1. Sur Mac : `brew install xcodegen`
2. Dans le dossier du projet : `xcodegen generate`
3. Ouvre `DBLTeamBuilder.xcodeproj`.
4. Dans **Signing & Capabilities**, choisis ton équipe (Team).
5. Menu **Product > Archive**, puis exporte, ou utilise ton outil habituel (AltStore, SideStore, TrollStore) pour signer l'`.ipa`.

Sans XcodeGen, crée un projet iOS App SwiftUI nommé `DBLTeamBuilder`, supprime les fichiers générés, ajoute tous les fichiers de `Sources/` et `Assets.xcassets`, et remplace le `Info.plist` par celui fourni. Règle le déploiement sur iOS 16.0.

### Option B — GitHub Actions

1. Envoie le projet à la racine d'un dépôt GitHub (`project.yml`, `Sources/`, `Info.plist`, `.github/workflows/build-ipa.yml`).
2. Un push sur `main` lance automatiquement **Build DBLTeamBuilder IPA** (runner `macos-15-intel`, Xcode 16.4). Tu peux aussi ouvrir l'onglet **Actions** > **Build DBLTeamBuilder IPA** > **Run workflow**.
3. Télécharge l'artefact `DBLTeamBuilder-ipa`.

L'IPA produit n'est **pas signé**. Il faut le signer avec ton outil d'installation avant de l'installer sur l'iPhone.

## Utilisation

- **Équipe** : 6 slots. Le slot 1 est le **LEADER** (couronne). Touche un slot vide pour choisir un personnage ; touche un slot rempli pour remplacer, définir comme Leader ou retirer.
- **Équipes** : menu du nom pour changer d'équipe, boutons Nouvelle, Renommer, Sauver, Supprimer. Tout est enregistré automatiquement.
- **Synergie** : score /100, Bonus de Capacité approximatif, couverture RED / YEL / PUR / GRN / BLU, tags dominants, banc HP, conseils.
- **Bonus reçus par personnage** : détail des Capacités Z et Zenkai reçues, Power Resonance, équipements conseillés.
- **HUD** : bouton en haut à droite, résumé compact (combat, banc, couleurs, matchups).
- **Sélecteur** : recherche, filtres couleur / rareté / tag / Ma Box, et **Créer un perso personnalisé**.
- **Sélection auto** : 100 % Auto, Autour d'un perso, ou Par Tag. Source Ma Box ou toute la base (repli automatique si Ma Box a moins de 6 unités). Option d'équipements auto (3 par personnage).
- **Équipements auto** : remplit ou actualise les 3 équipements de chaque membre. Touche un slot pour inspecter ou échanger.
- Après un scan de box, **Construire ma meilleure équipe auto** lance la sélection depuis Ma Box.

### Règles de calcul

- **Leader (slot 1)** : il donne sa Capacité Z à tous ses coéquipiers sans condition de tag, et reçoit les Capacités Z de tous ses coéquipiers sans condition de tag.
- **Capacité Z** : sinon, elle s'applique aux coéquipiers qui ont au moins un des tags ciblés.
- **Zenkai** : uniquement si le coéquipier a **à la fois** l'élément et le tag ciblés. Le slot Leader ne contourne pas cette condition.
- Un personnage ne se donne pas ses propres bonus.
- **Power Resonance (ULTRA)** : affichée à part (bonus complet si Leader, sinon selon le nombre de membres portant le tag). Elle n'est pas ajoutée aux % de stats, car elle porte sur les dégâts infligés et la récupération de Ki.
- Le **Bonus de Capacité** est une approximation : somme des % Strike/Blast ATK, Strike/Blast DEF et Max HP reçus par tous les membres.

Le roster intégré contient des valeurs indicatives. Pour les valeurs exactes du site, synchronise dblegends.net puis charge les détails.

## Synchroniser dblegends.net

Menu **⋯** > **Données dblegends.net** > **Synchroniser dblegends.net**.

Ce qui a été vérifié sur le site (pages HTML rendues par le serveur, **pas d'API JSON publique** ; `/api/characters` et `/characters.json` répondent 404) :

- `https://dblegends.net/characters` : liste HTML. Chaque carte contient `data-charaname`, `data-element`, `data-rarity`, `data-zenkai`, `data-lf` (Legends Limited), `data-tags` (identifiants numériques) et le code dans `title`. Les noms des tags sont dans le bloc JSON `<script id="picks">`.
- `https://dblegends.net/equipment` : bloc JSON `<script id="eqdata">` avec les objets, leurs conditions (`conds`) et les tags de chaque personnage. Les noms des équipements sont dans les liens `/equip/ID`, dans le même ordre.
- `https://dblegends.net/character/ID` : blocs JSON `<script id="data">` (fiche), `<script id="ab">` (textes des capacités Z, Zenkai, Resonance) et `<script id="tr">` (noms des tags).

La synchronisation télécharge la liste des personnages et les équipements (2 pages). Les Capacités Z et Zenkai demandent une page par personnage :

- **Charger les Capacités Z de l'équipe** : uniquement les personnages synchronisés placés dans l'équipe active.
- **Compléter tous les détails (long)** : toutes les pages, une par une, avec une petite pause entre chaque.

Les personnages synchronisés apparaissent dans le sélecteur avec l'identifiant `net-…`. Le cache est enregistré dans Application Support et reste disponible hors ligne.

**Import manuel** : colle une adresse `https://dblegends.net/character/392`, le HTML enregistré d'une page personnage, de la liste des personnages ou de la page équipements, ou un instantané JSON du cache de l'app. Si le site change sa structure, l'import HTML reste le moyen de secours.

### Équipements

La section **Équipements compatibles** applique la règle du site : un personnage peut équiper un objet si l'une de ses formes possède tous les tags d'au moins un groupe de conditions (OU entre groupes, ET dans un groupe). Les conditions peuvent être un tag, un épisode, une couleur, un style ou un personnage précis. Pour les personnages intégrés ou personnalisés, les identifiants de tags sont retrouvés par leur nom ; la correspondance est donc moins sûre que pour les personnages synchronisés.

## Scanner ma box par vidéo

1. Ouvre Dragon Ball Legends et va dans ta liste de personnages.
2. Ouvre le **Centre de contrôle** et lance l'**enregistrement de l'écran**.
3. Fais défiler **lentement** toute ta box, du haut vers le bas.
4. Arrête l'enregistrement (touche l'indicateur rouge ou le Centre de contrôle). La vidéo est dans Photos.
5. Dans DBL Team Builder : menu **⋯** > **Scanner ma box (vidéo)** > **Importer une vidéo de ma box**.
6. L'app extrait une image toutes les 0,75 s (réglable de 0,5 à 1,5 s, maximum 120 images), lit le texte avec Vision et affiche la progression et le nombre de noms détectés.
7. Vérifie la liste. Si plusieurs versions ont le même nom, coche la bonne couleur. Les noms uniques sont présélectionnés.
8. Touche **Ajouter tous les persos détectés à Ma Box**.

Tu peux aussi cocher ou décocher un personnage à la main dans **Ma Box**, ou par glissement dans le sélecteur.

La reconnaissance dépend de la lisibilité de la vidéo. Un nom mal reconnu peut manquer ou être mal associé : la liste de vérification sert à corriger.

## Automatisation Raccourcis quand Dragon Ball Legends s'ouvre

1. Ouvre l'app **Raccourcis** > onglet **Automatisation** > **+**.
2. Choisis **App**, puis **Dragon Ball Legends**, puis **Est ouverte**.
3. Choisis **Exécuter immédiatement**.
4. Ajoute une action :
   - **Ouvrir le HUD DBL** (action de DBL Team Builder), ou **Ouvrir les URL** avec `dblteambuilder://open-hud` ;
   - ou **Résumé équipe DBL**, puis **Afficher une notification** avec le texte renvoyé.
5. Pour ouvrir une équipe précise : `dblteambuilder://team?name=Fusion%20Warrior`.

Liens acceptés :

- `dblteambuilder://open-hud`
- `dblteambuilder://team?name=NOM_DE_L_EQUIPE`

Cette automatisation ne lit rien dans le jeu : iOS lance simplement l'action quand l'app Dragon Ball Legends passe au premier plan.
