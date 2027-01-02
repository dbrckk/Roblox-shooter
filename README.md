# TERMINAL ZÉRO — Survie zombies coopérative sur Roblox

**Survivez aux vagues, combinez vos modules et décidez quand extraire l’équipe.** TERMINAL ZÉRO est le nouveau nom et la direction de la branche PvE, de 1 à 8 joueurs. La version publique historique IRON YARD et le nom du dépôt ne changent pas ici.

- **[Cahier des charges en vigueur](docs/CAHIER_DES_CHARGES_TERMINAL_ZERO.md)** : fonctionnalités, jalons, critères de sortie et objectifs de rétention.
- **[Catalogue des assets Blender](docs/TERMINAL_ZERO_CATALOGUE_ASSETS.md)** : priorités, budgets et état réel de l’intégration.
- **[État de la survie et validation Studio](docs/survival-terminal.md)** : fonctionnement présent sur la branche et import des modèles industriels.

## Archive : IRON YARD, branche compétitive historique

Les notes ci-dessous documentent l’ancien produit et ses outils réutilisables. Elles ne fixent plus les priorités de TERMINAL ZÉRO.

[Version locale à tester dans Roblox Studio — nouveautés, commandes et vérifications](docs/EXTENSION.md)

### Feuilles de route historiques

- **[Prompt d’amélioration — niveau de qualité RIVALS](docs/PROMPT_AMELIORATION_RIVALS.md)** : ancienne référence pour choisir et vérifier les lots d’IRON YARD, de la première partie aux modes compétitifs.
- **[Audit Android et critères de validation](docs/AUDIT_ANDROID_VISUAL_2026-11-13.md)** : défauts de HUD, d'étiquettes et de chargement PBR traités depuis v60 ; **[silhouettes VANGUARD corrigées en v61](docs/VANGUARD_MOBILE_CORE_VISIBILITY_2026-11-13.md)** et **[toit PBR + diagnostic des trois familles en v62](docs/WORLD_PBR_ROOF_ANDROID_QA_2026-11-13.md)**. Mesures de rendu réel et FPS toujours ouvertes.
- **[Correction production v66 — nettoyage garanti des bots morts](docs/BOT_DEATH_CLEANUP_PRODUCTION_2026-11-14.md)** : conservation des quatre emplacements IA après des erreurs d'animation, délai normal de 2,5 secondes et garde contre les callbacks obsolètes.
- **[Correction production v63 — réapparitions physiquement sûres](docs/PRODUCTION_SAFE_SPAWNS_2026-11-13.md)** : 49 positions de secours évaluées si les 12 pads et le centre sont bloqués ; refus des téléports dangereux, tests FFA/duel CI intégrés.
- **[Feuille de route V3 — finition production sans test Android immédiat](docs/ROADMAP_V3_SANS_TEST_ANDROID.md)** : backlog actif priorisé, étapes autonomes réalisables depuis GitHub, critères de sortie, blocages Roblox/Android et preuves attendues. **A1 et A2 disposent de régressions offline, A3 est en cours et les vérifications en moteur restent nécessaires.**
- **[Matrice d'acceptation des assets](docs/ASSET_ACCEPTANCE_MATRIX.md)** : état généré depuis les registres d'IDs — 26 IDs propriétaires consignés (10 armes, 4 opérateurs VANGUARD, 12 textures PBR du décor), prêts hors moteur ; le rendu Android reste à vérifier.
- **[Audit de l'écart avec RIVALS et TTK serveur](docs/AUDIT_ECART_RIVALS_2026-11-12.md)** : modèle de TTK vérifiable pour cinq armes, avec décroissance réelle des dégâts du B-8 et coûts de rechargement, sans modifier les règles de combat.
- [Feuille de route V2 — historique](docs/ROADMAP_V2_PUBLIC.md) : décisions et lots précédents, dont plusieurs statuts ne sont plus actuels.
- [Audit initial du produit — 8 novembre 2026](docs/AUDIT_GLOBAL_2026-11-08.md) : photographie datée, non représentative de toutes les fonctionnalités publiées ensuite.
- [Journal des changements](docs/ROADMAP.md) : archive chronologique, pas le backlog actif.

Roblox a confirmé la **version de place 126** le 20 novembre 2026 sur [IRON YARD public](https://www.roblox.com/games/99189039770065/IRON-YARD), source `1ce2ddf89b94d43d7018dbcb3e9384f8a0a16ce5`. Dans le stand, le bouton sous **DRILL / RETRY** fait défiler les six modes. Raccourcis **B** au clavier et **LT + R3** à la manette. Le compte à rebours affiche le record du mode joué. [Publication de la version 126](https://github.com/dbrckk/Roblox-shooter/actions/runs/44741072980) · [Build Rojo](https://github.com/dbrckk/Roblox-shooter/actions/runs/44740993263)

Depuis la version 109, deux binômes du même lobby peuvent jouer au premier à cinq en 2v2. Le joueur éliminé peut suivre son coéquipier survivant et la revanche demande quatre votes. [Publication du 2v2](https://github.com/dbrckk/Roblox-shooter/actions/runs/44341904447)

Depuis la version 108, le FFA propose trois objectifs quotidiens. Le premier cycle complet débloque **Shift Lead** dans **SET → COLLECTION**. Les objectifs et la finition ont une sauvegarde distincte de la carrière. [Plan de progression](docs/PROMPT_AMELIORATION_RIVALS.md#prochain-cycle-de-progression)

Les premières protections serveur et la récupération de progression sont en place. Le projet maintient **une seule expérience publique**, sans phase privée : GitHub Actions construit une place testable. Un push ordinaire ne publie rien ; seul un commit comportant une autorisation unique, suivi de sa CI verte et des vérifications du propriétaire/de la destination publique, peut déclencher le workflow de publication. Un build GitHub n'est pas une publication Roblox.


FPS Roblox indépendant, utilisant **RIVALS** (duels et progression), **Hypershot** (fluidité) et **Arsenal** (rythme) comme références de game design. Aucun script, asset, carte ni interface propriétaire de ces jeux n'a été copié.

## Base technique

Adaptation du moteur libre [roblox-precision-framework](https://github.com/lukas-mikalainis/roblox-precision-framework) par Lukas Mikalainis, sous **MIT**. La licence et attribution sont conservées dans [LICENSE](LICENSE). Code serveur/client et jeu de tirs intégrés, pas seulement des fichiers de documentation.

- **Précision de visée caméra/tête (10 novembre 2026) :** la visée du joueur converge désormais vers le point visible depuis sa caméra, mais le rayon de dégâts reste lancé depuis la tête contrôlée par le serveur, sans tir à travers les couvertures. En cas de caméra trop éloignée ou masquée (latence/déplacement rapide), la trajectoire serveur existante reste utilisée. La validation Roblox Studio reste à effectuer.
- **Arsenal de cinq armes originales :** AR-24 automatique, B-8 à huit plombs, pistolet, sniper et couteau à lancer. Dégâts, dispersion, chargeurs, rechargements et cadence sont contrôlés par le serveur. Les armes disposent de modèles originaux à la première personne ; lunette sniper et visée à l'épaule/hausse pour les autres armes.
- **Munitions et confort de tir :** 30 balles AR-24, 14 pistolet, 6 pompe, 5 sniper ; couteaux sans chargeur. Rechargement par `R` sur PC ou bouton `RLD` sur Android ; nouvelles munitions en début de manche. Le HUD affiche la quantité réelle répliquée par le serveur.
- Déplacements : sprint, slide, saut, boost, wallrun et mantle. Depuis la **v55**, un mantle différé est rejeté si la phase, l'époque de combat, le personnage ou l'ancrage serveur a changé.
- HUD, réticule, recul, impacts, sons Roblox internes et fil d'éliminations serveur (les mannequins d'entraînement sont désactivés dans l'arène compétitive).
- **Contrôles PC et mobiles** : tir automatique par maintien. Sur mobile, glisser sur **FIRE** permet de tourner la caméra pendant le tir, avec une sensibilité plus basse quand le zoom est actif. Le menu **SET** règle **BUTTON SIZE** et **FIRE DRAG**. Les touches d’action et les menus tiennent compte de la zone sûre du téléphone.
- Classement FFA top 3 actualisé par le serveur : vrais joueurs et IA, orientation et secteur dans un HUD compact pour Android.
- **Duel 1v1** : série au premier à cinq, avec six paires de réapparitions opposées. Le menu **1v1** (touche **V** sur PC) permet de chercher ou d’inviter un joueur du même lobby. Les deux volontaires jouent dans une instance réservée de la place publique. Ils peuvent voter une revanche au résultat ou retourner en FFA. [Parcours et validation Roblox](docs/MATCH_TRANSITIONS.md#parcours-public-du-1v1-réservé).
- Nouveaux repères de terrain : chariots élévateurs, palettes et couvertures industrielles avec collisions de jeu distinctes des détails graphiques.
- Projet Rojo + CI Github Actions build Roblox.
- **Arène originale de 356 × 356 studs**, couverture, verticalité, éclairage naturel, terminal de fret moderne avec conteneurs et grues industrielles, signalétique et décors à LOD dynamique ; les quatre modèles VANGUARD propriétaires sont présents dans le build public v56 avec LOD mobile et fallback ; leur rendu réel reste à valider ; les 12 textures PBR du décor sont approuvées et présentes dans la v59, avec application locale sûre, invalidation des variantes obsolètes et matériaux natifs en ECO (rendu et FPS à vérifier sur Android).
- **Combattants VANGUARD** : quatre opérateurs tactiques stylisés construits à partir d'armures modulaires (casques tactiques, visières non émissives, protections balistiques, sac dorsal et fusils). Animations procédurales synchronisées avec la distance parcourue : marche, saut, rechargement, visée et recul. Les détails lointains sont masqués localement sur Android.
- **IA tactique serveur** : recherche de cibles avec lignes de vue vérifiées, dernière position observée, contournement, repli vers les couvertures lorsqu'un bot est blessé ou recharge, déplacements avec contrôle de largeur de passage. La recharge fonctionne même si la cible disparaît.
- **Lisibilité du combat** : indicateur bref de direction des tirs entrants après dégâts validés côté serveur. Le classement mobile se masque temporairement pendant le briefing initial pour ne pas le recouvrir.
- **Stations médicales interactives** : quatre bornes 3D utilisables sur PC et téléphone avec un ProximityPrompt Roblox. Soin de 40 PV, recharge de 24 secondes partagée par tous les joueurs, contrôles serveur de la distance, de la santé et de la manche, retour visuel et audio. Ni collision supplémentaire ni obstacle pour les tirs.
- **Élimination et réapparition** : une carte compacte affiche le tireur, l’arme, le headshot éventuel et le temps de réapparition après un kill confirmé par le serveur ; les morts environnementales restent non attribuées. Masquée dès la réapparition ou au podium. À tester sur Android et en Studio.
- **Récompenses de combat** : médailles de précision, enchaînements DOUBLE KILL / TRIPLE KILL et bonus de série, attribués par le serveur. Les XP de manche et de session restent visibles indépendamment de la carrière.
- **Lisibilité compétitive (build interne, non publié)** : tableau des scores complet en maintien **TAB** ou **ButtonSelect** (bouton tactile **SCORE**, roster serveur jusqu'à 20 lignes, ligne du joueur surlignée, 2v2 reconnu), fil d'éliminations avec arme, badge headshot et accent kill/mort locale, réticule personnalisable dans **SET → CROSSHAIR** (5 couleurs, 3 écarts, point central) et inspection d'arme au repos avec **F**. Ces lots sont compilés, testés et construits par Rojo mais **pas encore publiés ni vérifiés en moteur/Android**.
- **Mise en scène de fin de manche (build interne, non publié)** : podium FFA du top trois depuis le classement serveur figé (vainqueur au centre, badge YOU, égalités préservées, carte de résultats après le podium) et **FIRST BLOOD** sur la première élimination de la manche via `CombatMedalPolicy`, sans XP supplémentaire. Non publié, non vérifié en moteur.
- **Caméra d'élimination (build interne, non publié)** : après une mort locale, un cadrage de 1,6 s montre l'attaquant depuis l'instantané serveur validé, puis rend la caméra Roblox. Ignorée en practice, en spectateur et hors LIVE, avec respect de la réduction des animations. Non publié, non vérifié en moteur.
- **Introduction versus des duels (build interne, non publié)** : carte de préparation 1v1/2v2 avec noms, manche, arène, score et badge MATCH POINT, affichée 1,8 s pendant DUEL_PREP puis effacée en LIVE ou à l'ouverture d'un menu. Non publié, non vérifié en moteur.
- **HUD de combat enrichi (build interne, non publié)** : bandeau d'arsenal PC à cinq cases (touches 1–5, arme active accentuée, masqué en visée) et badge de série `ON A ROLL` / `RAMPAGE` / `DOMINATING` / `UNSTOPPABLE` dès trois éliminations. Non publié, non vérifié en moteur.
- **Carrière persistante côté serveur (nouveau)** : XP total, niveau, nombre de victimes, headshots et victoires stockés par UserId via Roblox DataStore `UpdateAsync`, avec verrou de session, sauvegarde régulière, fermeture sécurisée et signalement d'un échec de sauvegarde. **L'enregistrement sur un vrai serveur Roblox n'a pas encore été testé** : la CI ne valide pas l'accès aux services de Roblox. [Contrats et conditions de validation](docs/PROGRESSION_PERSISTENCE.md).
- **Architecture et couvertures** : les 32 couvertures reçoivent des panneaux sur cinq faces, avec trois finitions lisibles selon leur usage. Les trois façades extérieures de l’entrepôt associent acier PBR, évents et baies fermées. Les traitements de surface se limitent à un relief maximal de 0,18 stud autour des volumes existants.
- **Départs en 1v1 et accès en hauteur** : le compte à rebours et le secteur de départ s'affichent dans le bandeau supérieur. Les deux escaliers disposent d'un palier intermédiaire et de repères au sol pour rejoindre les passerelles.
- **Animations d'armes** : gants renforcés, poignets et manches en première personne pour tout l'arsenal. Les pièces d'une même main suivent la même pose pendant le rechargement et le verrou du sniper. Les corps d'armes PBR conservent les variantes disponibles même si l'autre niveau de détail échoue.


## Publication Roblox DIRECTEMENT PUBLIQUE

Le workflow de publication vérifie le propriétaire, la destination publique et la réussite de la CI pour le commit exact. La mise à jour passe par un commit d’autorisation dédié. L’écran des résultats affiche le SHA Git du build pour identifier la version jouée. [Workflow de publication](https://github.com/dbrckk/Roblox-shooter/actions/workflows/publish-roblox-public.yml) · [Guide de publication et de retour arrière](docs/PUBLIC_ROBLOX_PUBLISHING.md)

## Construire et jouer

**Roblox Studio sur Windows/macOS est utile pour les playtests en moteur ; la publication publique est autorisée et automatisée via GitHub Actions.**

1. Installer [Rojo 7.7.1](https://github.com/rojo-rbx/rojo/releases/tag/v7.7.1) et Roblox Studio.
2. `git clone https://github.com/dbrckk/Roblox-shooter.git` puis `cd Roblox-shooter`.
3. `rojo build default.project.json -o iron-yard.rbxlx`.
4. Ouvrir `iron-yard.rbxlx` dans Studio, puis **Play**.
5. Édition en direct : `rojo plugin install` puis `rojo serve default.project.json`.

**Robustesse des combats :** les bots continuent à marcher pendant le calcul d'itinéraires, recalculent leur trajet à proximité des obstacles bas et plateformes, tournent physiquement vers leurs cibles avec `AlignOrientation` et cessent de bloquer les tirs lorsqu'ils sont éliminés. Leur spawn est sélectionné loin des combattants, avec deux secondes de protection annoncées au-dessus du personnage. Les protections sont annulées lorsqu'un combattant tire. Le score des bots retirés (lorsqu'un joueur rejoint) ne peut plus remporter une manche ; les bots morts sont réinitialisés au début de la suivante. La vérification de navigation et de physique dans Studio reste nécessaire.

Le dépôt inclut un mode FFA avec jusqu'à quatre bots mobiles, IA serveur, victoire par éliminations, scoreboard et fil de tirs. Les joueurs disposent de réapparitions sélectionnées parmi des positions dégagées et éloignées des autres combattants, avec protection temporaire de 2,5 secondes annulée au premier tir. Le gameplay reste **non testé dans Studio depuis cette session**. La publication v56 est confirmée, mais la qualité AAA, le rendu PBR effectif et la fluidité Android ne sont pas validés par un build vert. La CI compile tous les fichiers Luau et génère le fichier Roblox Studio ; elle ne valide pas la qualité du gameplay ni les performances sur téléphone.

## Télécharger le projet construit

Ouvrir [GitHub Actions → Rojo build](https://github.com/dbrckk/Roblox-shooter/actions/workflows/rojo-build.yml), choisir le dernier workflow vert, et télécharger l'archive `iron-yard-roblox-place`. Extraire `iron-yard.rbxlx` puis l'ouvrir dans Roblox Studio (PC). Le fichier n'est **pas** un jeu mobile autonome.

## Ressources

[star-list](https://github.com/dbrckk/star-list) propose notamment Roblox Studio MCP, Roblox Brain, modèles 3D sous licences vérifiables et audit des dépendances. Aucune extraction de propriété intellectuelle de RIVALS.

Voir [docs/ROADMAP.md](docs/ROADMAP.md) pour les éléments requis avant publication.

## Blender : vrais modèles 3D et textures PBR

Le workflow [AssetForge VANGUARD](https://github.com/dbrckk/Roblox-shooter/actions/workflows/assetforge.yml) produit les meshes externes FBX/GLB, cartes ColorMap/NormalMap/RoughnessMap/MetalnessMap et une prévisualisation. Le jeu utilise les `MeshParts` importés de `ServerStorage/VanguardTemplates` lorsqu'ils existent ; autrement, les armures procédurales restent actives. **Les 4 modèles VANGUARD ont été uploadés et leur approbation confirmée le 13 novembre ; les 12 canaux PBR du décor restent sans IDs, et le rendu des opérateurs dans l'expérience publique n'est pas encore vérifié**. [Guide d'intégration](docs/VANGUARD_ASSETS.md).

### Kits 3D/PBR vérifiés — IRON YARD

La [génération militaire IRON YARD du 29 octobre 2026](https://github.com/dbrckk/Roblox-shooter/actions/runs/40889978913) a réussi : **7 modèles rigides FBX**, **8 modèles GLB (4 tenues × 2 LOD)**, **32 cartes PBR 1 024 × 1 024**, scène Blender source et aperçu. Les quatre palettes actuelles sont **olive, sable, ardoise et rouille** ; les anciens coloris lumineux ne sont plus les modèles à importer.

Le kit complet est sauvegardé dans une [GitHub Release permanente d'assets](https://github.com/dbrckk/Roblox-shooter/releases/tag/iron-yard-assets-5cd834601f9e). Il s'agit d'une archive de création, **pas d'une publication de l'expérience Roblox**.

## Assets VANGUARD et textures PBR

Le kit 3D original a été généré une première fois avant le passage à la direction IRON YARD. Une nouvelle génération utilise désormais les palettes olive, sable, ardoise et rouille. Le lot de 7 pièces FBX, 4 palettes GLB LOD0/LOD1 et 32 cartes Color/Normal/Roughness/Metallic a été **généré et exporté** via [AssetForge GitHub Actions](https://github.com/dbrckk/Roblox-shooter/actions/workflows/assetforge.yml). La [version IRON YARD actuelle](https://github.com/dbrckk/Roblox-shooter/releases/tag/iron-yard-assets-5cd834601f9e) comporte des normals dérivées d'une hauteur procédurale, des rainures et de l'usure. Un script `tools/studio/install_vanguard.lua` prépare 28 MeshParts une fois l'import effectué en Studio. **Les meshes ne sont pas encore présents dans la place Rojo et leur rendu Studio / Android reste non vérifié.**

## Direction artistique IRON YARD

La direction néon est abandonnée : carte industrielle **de jour**, lumière solaire, béton clair, tôles peintes, grues et containers. Quatre tenues militaires peintes (olive, sable, ardoise, rouille) remplacent les accents lumineux. Le système de tir et les mouvements rapides sont conservés. Les noms internes commençant par `Neon` sont maintenus uniquement par compatibilité avec les scripts déjà liés ; ils ne sont plus une identité publique. Les modèles Blender doivent être réimportés dans Studio après chaque génération de palette.

## Publication des quatre modèles PBR — IDs propriétaires approuvés

La génération haute résolution **1024 × 1024** compatible avec la limite d'import Roblox a été validée le 29 octobre 2026 : [Release VANGUARD 1K](https://github.com/dbrckk/Roblox-shooter/releases/tag/iron-yard-assets-5cd834601f9e). Le workflow [upload vers Roblox Open Cloud](https://github.com/dbrckk/Roblox-shooter/actions/workflows/upload-vanguard-opencloud.yml) prépare quatre modèles GLB LOD0, vérifie le propriétaire et les statuts de traitement, puis peut pousser leurs identifiants sur `main`. Sans secret `ROBLOX_OPEN_CLOUD_ASSETS_KEY`, les valeurs restent à zéro et les armures procédurales servent de fallback. Ce pipeline n'est **pas une preuve d'upload ou de rendu en jeu**. Voir [docs/VANGUARD_ASSETS.md](docs/VANGUARD_ASSETS.md).

### Fichiers PBR optimisés pour l’importation Roblox

La génération corrigée [AssetForge 40889978913](https://github.com/dbrckk/Roblox-shooter/actions/runs/40889978913) a confirmé les tailles des quatre GLB LOD0 (**olive 14,963 Mo ; sable 14,963 Mo ; ardoise 14,963 Mo ; rouille 14,963 Mo**, chacun sous la limite de 20 Mo). L'archive complète de création a été ramenée à **151,6 Mo**. La résolution source reste 1 024 × 1 024. Le lot actuel des quatre packages VANGUARD a reçu des IDs Roblox propriétaires approuvés ; la vérification visuelle du rendu et une publication du place restent nécessaires.
