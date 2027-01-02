# Brise-quai v1

Premier personnage original Blender de TERMINAL ZÉRO. Le GLB de revue contient 3 468 triangles, neuf matériaux et six pièces nommées avec leurs pivots. Il ne contient ni rig animé ni textures externes. Le [générateur](../../../tools/blender/generate_terminal_breaker.py) permet de recréer la source Blender éditable, le GLB et son aperçu sans service payant.

```sh
blender -b -t 6 --python-exit-code 1 --python tools/blender/generate_terminal_breaker.py -- --out /tmp/terminal-breaker
python3 tools/blender/validate_terminal_breaker.py /tmp/terminal-breaker/TZ-Brise-quai-v1.glb
```

Le GLB est **vérifié hors moteur, pas intégré au jeu**. Prochaine étape : importer la géométrie des six groupes, vérifier l’orientation et le calage sur les pivots du rig R6 du Brise-quai, puis monter les visuels sans collision ni raycast. Rejouer le scénario ASSAULT pour inspecter les poses et lisibilité mobile. Les 34 primitives de matériaux de l’export de revue justifient un atlas et un LOD moins coûteux avant la validation mobile.

## Infectés courants v1

| Modèle | Signature visuelle | Triangles |
|---|---|---:|
| [Marcheur](TZ-walker-v1.glb) | Bonnet déformé, veste de manutention à bande réfléchissante | 1 680 |
| [Sprinteur](TZ-sprinter-v1.glb) | Corps étroit incliné, bandage et avant-bras allégés | 1 840 |
| [Cogneur](TZ-bruiser-v1.glb) | Torse large, protections matelassées et casque fendu | 1 900 |

Un atlas embarqué de 128 px, identique dans les trois GLB, et six primitives par personnage (un mesh par pivot du rig). Les fichiers sont vérifiés hors moteur : [rapport](TZ-Infectes-v1.validation.json). Le format de revue ne porte pas les animations : l’intégration devra greffer les six pièces sur le rig R6 existant, maintenir les volumes de collision et vérifier que l’import conserve l’atlas.

```sh
blender -b -t 6 --python-exit-code 1 --python tools/blender/generate_terminal_infected.py -- --out /tmp/terminal-infected
python3 tools/blender/validate_terminal_infected.py /tmp/terminal-infected
```

## Repères d’objectif v1

| Modèle | Signature | Triangles |
|---|---|---:|
| [Relais A/B](TZ-relay-v1.glb) | Armoire verte à toit ambre, commande saillante et fenêtre d’état | 872 |
| [Balise d’extraction](TZ-beacon-v1.glb) | Châssis triangulaire turquoise et lanterne haute | 596 |
| [Borne de périmètre](TZ-marker-v1.glb) | Potelet bas à capuchon, à instancier aux quatre points | 232 |

Chaque export contient **un corps** et **une lentille distincte**. Le corps a son pivot au sol et réutilise le même atlas couleur de 128 px. La lentille a son propre matériau de présentation ; monter une lentille pilotable par Roblox pour les états éteint, ouvert, armé et regroupé. Garder les textes A/B, la progression et les repères dynamiques côté jeu. Le carter du relais garde la hauteur et la largeur d’origine ; son panneau avant déborde visuellement de la profondeur native. Il ne doit pas recevoir de collision ou de raycast.

```sh
blender -b -t 6 --python-exit-code 1 --python tools/blender/generate_terminal_objectives.py -- --out /tmp/terminal-objectives
python3 tools/blender/validate_terminal_objectives.py /tmp/terminal-objectives
```

[Rapport de vérification](TZ-Objectifs-v1.validation.json). Aucun des trois maillages n’a encore été installé dans Studio.

## Postes de service v1

| Modèle | Signature | Triangles |
|---|---|---:|
| [Soins](TZ-aid-v1.glb) | Grande croix claire et coffre de distribution | 572 |
| [Armure](TZ-armor-v1.glb) | Plaque suspendue, renforts et cadre acier | 660 |
| [Casiers](TZ-supply-v1.glb) | Tiroirs empilés, emplacement pour le nom et le tarif | 792 |

Le casier générique sera instancié cinq fois avec des noms et tarifs distincts. Corps et lentille séparés, même atlas embarqué de 128 px que les relais. [Contrôle hors moteur](TZ-Postes-v1.validation.json), montage dans Studio à faire. Les prix, remises, achats et conditions d’utilisation restent autoritaires dans le jeu.

```sh
blender -b -t 6 --python-exit-code 1 --python tools/blender/generate_terminal_stations.py -- --out /tmp/terminal-stations
python3 tools/blender/validate_terminal_objectives.py /tmp/terminal-stations --stations
```

## Modules de manche v1

| Modèle | Signature | Triangles |
|---|---|---:|
| [Bobine](TZ-coil-v1.glb) | Trois anneaux cuivrés autour du noyau | 896 |
| [Cryogivre](TZ-frost-v1.glb) | Cristal angulaire bleu entre les bras de maintien | 276 |
| [Secouriste](TZ-medic-v1.glb) | Mallette carrée à poignée et croix menthe | 396 |

Chaque GLB contient deux primitives : corps sur l’atlas commun de 128 px, et noyau déclinable séparément. Étalonnage au sol, statique, sans maillage de collision. Ces modèles destinés à la présentation n’attribuent aucun module. Les cartes de choix existantes restent disponibles sans asset ; l’ajout visuel doit rester facultatif, sans retarder la vague.

```sh
blender -b -t 6 --python-exit-code 1 --python tools/blender/generate_terminal_modules.py -- --out /tmp/terminal-modules
python3 tools/blender/validate_terminal_objectives.py /tmp/terminal-modules --modules
```

[Rapport de vérification](TZ-Modules-v1.validation.json). Import et lisibilité dans le sélecteur Studio non vérifiés.

## Opérateur de fret et bras à la première personne v1

| Modèle | Signature | Triangles |
|---|---|---:|
| [Survivant](TZ-operator-v1.glb) | Casque clair à rail ambre, visière bleue, sac de secours compact. Six pièces indépendantes aux pivots R6. | 2 860 |
| [Bras FPS](TZ-view-arms-v1.glb) | Avant-bras et gants de la même tenue ; instrument au poignet gauche et protection droite. Deux pièces exportées par pivot de poignet. | 812 |

Un seul atlas embarqué de 128 px, identique dans les deux exports. Axes de revue Blender : Z vers le haut, −Y vers l’avant. À l’export glTF : Y vers le haut, +Z vers les doigts pour les bras. Les centres des poignets FPS sont ±0,44 sur X ; ces positions servent à la revue, pas à définir le décalage de la caméra en jeu. Les centres des six pièces de l’opérateur reprennent le contrat des infectés R6. Les exports sont dépourvus de rig et d’animations, entièrement originaux.

Dans Studio, conserver le rig, les collisions, les animations, les points d’équipement et les modèles natifs de secours. Vérifier la latéralité, l’échelle et l’atlas à l’import, puis contrôler le dégagement de la visée, le contact des gants en rechargement et les poses de secours en vue de côté. Les pivots exportés ne prouvent pas le calage à l’écran.

```sh
blender -b -t 6 --python-exit-code 1 --python tools/blender/generate_terminal_survivor.py -- --out /tmp/terminal-survivor
python3 tools/blender/validate_terminal_survivor.py /tmp/terminal-survivor
```

[Rapport de vérification](TZ-Survivant-v1.validation.json). Aucun montage ni essai dans Studio n’est confirmé.

## Kit de départ v1

| Accessoire fictif | En jeu | Triangles proche / loin |
|---|---|---:|
| Arc de quai | Habillage principal : fourche longue, ambre et trois touches menthe. | 1 308 / 428 |
| Veille | Habillage secondaire : coque courte triangulaire et fenêtre bleue. | 852 / 540 |
| Balise à main | Habillage de l’outil de mêlée : tête ronde émoussée et grand symbole clair. | 840 / 488 |

Les six GLB partagent un atlas embarqué de 128 px et contiennent chacun un seul mesh statique. La paire proche/lointaine conserve l’origine de prise et l’enveloppe générale ; le détail retiré ne porte aucune règle. L’axe avant est +Z en glTF et Y est vertical. Les noms d’assets n’impliquent pas de renommage des équipements existants. Avant montage final, vérifier le raccord aux bras du survivant, la lisibilité dans le viseur et les animations existantes ; les actions, portées, collisions et états ne changent pas.

```sh
blender -b -t 6 --python-exit-code 1 --python tools/blender/generate_terminal_starter.py -- --out /tmp/terminal-starter
python3 tools/blender/validate_terminal_starter.py /tmp/terminal-starter
```

[Rapport de vérification](TZ-Kit-Depart-v1.validation.json). Aucun montage en jeu, transition de niveau de détail ou test sur téléphone n’est confirmé.

## Équipements des casiers v1

| Nom de l’asset | Silhouette | Emplacement existant | Triangles proche / loin |
|---|---|---|---:|
| Ronde | Noyau rond à trois repères ambre. | `Revolver` | 1 368 / 560 |
| Mistral | Coque courte et arceau turquoise. | `VectorSMG` | 1 048 / 472 |
| Onde | Face large et bandeaux ambre. | `Shotgun` | 1 004 / 472 |
| Prisme | Instrument hexagonal au-dessus d’une coque claire. | `Marksman` | 1 116 / 628 |
| Horizon | Longue arête surélevée, panneaux sable. | `Sniper` | 1 172 / 508 |

Dix GLB statiques sur le même atlas embarqué de 128 px que le kit de départ. Le point de prise est à l’origine et l’avant est +Z en glTF. Les casiers reprennent ces noms dans leurs offres, que les modèles soient montés ou non. L’association aux cinq emplacements conserve les prix, les délais, les animations, les règles de jeu et les visuels de secours. Vérifier le cadrage, les poses, la continuité proche/distante et la correspondance avec le casier dans Studio.

```sh
blender -b -t 6 --python-exit-code 1 --python tools/blender/generate_terminal_racks.py -- --out /tmp/terminal-racks
python3 tools/blender/validate_terminal_racks.py assets/blender/terminal-zero
```

[Rapport de vérification](TZ-Casiers-v1.validation.json). Aucun montage en jeu ni test Studio ou mobile confirmé.

## Hangar, franchissements et signalétique v1

| Pièce | Dimensions de montage / rôle | Triangles |
|---|---|---:|
| Portail nord | Façade 64 × 16, baie ouverte 11 × 11 sans triangle dans le passage. | 2 544 |
| Battant indépendant | Habillage fermé 11 × 11, pivot au centre au sol. | 892 |
| Paroi latérale | Module de 12, à répéter six fois le long de chaque mur de 72. | 540 |
| Auvent | Module de 12, décor au-dessus du linteau, sans niveau jouable. | 328 |
| Passerelle | Sous les bords du plateau 64 × 52, sommet physique inchangé. | 1 496 |
| Rampe | Rives latérales, 10 de large, longueur calculée à partir des deux niveaux. | 704 |
| Palier | Habillage des deux joues, aligné au plateau de 5 × 5. | 176 |
| Marche | Contremarche avant d’un giron existant de 18 × 5. | 264 |
| TERMINAL ZÉRO | Plaque de façade à texte d’identité gravé. | 932 |
| Plaque de direction | Flèche intégrée, fond neutre pour le texte dynamique. | 168 |

Même atlas 128 px que le kit de départ. Pour placer le portail et le battant, aligner l’origine monde sur le centre de la baie au sol : X=0, Y=0, Z=61 dans la carte native. En glTF, Y vertical et +Z orienté vers la face de revue ; confirmer côté intérieur/extérieur dans Studio. Les pièces de franchissement ont un pivot centré au niveau de la face jouable, les garnitures restent en dessous. Appliquer la même inclinaison que la rampe native ; ne pas créer de collider dérivé du GLB. Plaques centrées sur leur support. Conserver les volumes, la navigation et la logique d’ouverture de la carte. Le battant visuel doit disparaître avec le battant physique ; les messages et signaux d’alimentation restent pilotés par le jeu.

```sh
blender -b -t 6 --python-exit-code 1 --python tools/blender/generate_terminal_hangar.py -- --out /tmp/terminal-hangar
python3 tools/blender/validate_terminal_hangar.py assets/blender/terminal-zero
```

[Rapport de vérification](TZ-Hangar-v1.validation.json). Le validateur compare les dimensions aux plans existants, vérifie chaque triangle du portail par rapport à la baie et vérifie que les garnitures ne dépassent pas la face de circulation. Les images Blender sont des assemblages de revue, pas des captures du jeu.

## Déphaseur v1

Le second boss se distingue par une crête asymétrique en quartz, une plaque claire fendue et un noyau de poitrine violet. [GLB](TZ-phaser-v1.glb) : six pièces R6, **2 156 triangles**, un atlas de 128 px, sans rig ni animation embarqués. Le montage masque la crête et le prisme natifs seulement si les six pièces sont valides. Collisions, dégâts et zones de fissure restent pilotés par le rig et le serveur.

```sh
blender -b -t 6 --python-exit-code 1 --python tools/blender/generate_terminal_phaser.py -- --out /tmp/terminal-phaser
python3 tools/blender/validate_terminal_phaser.py /tmp/terminal-phaser/TZ-phaser-v1.glb
```

[Rapport de vérification](TZ-Dephaseur-v1.validation.json). Le pack d’import fournit `TZ-PHASER-STUDIO.glb` ; le scénario `FRACTURE` permet de vérifier la silhouette et le montage à la vague 10. Aucun essai dans Studio n’est confirmé.

### Rig et actions du Déphaseur

Le fichier Blender éditable comporte un contrôle maître et six os R6, avec un poids de 100 % par pièce. L’éditeur d’actions contient **Veille**, **Marche**, **Frappe** et **Fissure**. L’action Fissure est active dans le fichier de revue : la remettre à l’image 1 pour lire toute l’anticipation, la libération et le retour. Le rapport contrôle les poses de début, milieu et fin sur le maillage évalué, ainsi que l’immobilité du torse et de la tête.

```sh
blender -b -t 6 --python-exit-code 1 --python tools/blender/rig_terminal_phaser.py -- --out /tmp/terminal-phaser-rig
```

Le GLB calibré d’import reste volontairement rigide : en jeu, les quatre articulations visuelles sont animées autour des Motor6D existants. Les clips Blender sont éditables et servent de référence ; aucun identifiant d’animation Roblox n’est requis. Le serveur fixe toujours l’anticipation et la résolution de l’attaque. Les volumes touchables du tronc et de la tête restent inchangés.


### Rig et actions du Brise-quai

Six os sur les vrais pivots R6, un maître, quatre actions **Veille**, **Marche**, **Frappe** et **Onde**. Le script échantillonne les rotations du jeu à 60 images/s ; la tête et le torse restent fixes. L’onde se lit en trois silhouettes : garde serrée, bras ouverts avant impact, puis retombée. L’image 82 désigne le délai nominal de **1,35 s** ; en partie, la fin de la pose reste synchronisée sur la confirmation serveur.

```sh
blender -b -t 6 --python-exit-code 1 --python tools/blender/rig_terminal_breaker.py -- \
  --out /tmp/terminal-breaker-rig --luau luau
```

Le workflow Blender livre le fichier éditable et son rapport dans `terminal-zero-dockbreaker-rig`. Les poses Roblox utilisent leurs Motor6D locaux ; aucun upload d’animation ni changement des impacts ou collisions. Vérifier le rendu réel dans le scénario Studio `ASSAULT`.


### Rigs des infectés ordinaires

Trois fichiers éditables, six os R6 et un contrôle maître par infecté. Chaque rig contient **Veille**, **Déplacement** et **Frappe**, échantillonnés dans le même solveur Luau que le jeu. Le Marcheur traîne une jambe, le Sprinteur fait de grandes foulées bras en avant et le Cogneur garde une posture large, au pas plus court. Les modèles et leur atlas d’origine sont intégrés dans les fichiers Blender.

```sh
blender -b -t 6 --python-exit-code 1 --python tools/blender/rig_terminal_infected.py -- \
  --out /tmp/terminal-infected-rigs --luau luau
```

Le workflow Blender livre les trois sources et le rapport dans `terminal-zero-infected-rigs`. Vérifier en partie les trois démarches, la pose d’attaque et l’arrêt à proximité d’un joueur ; aucun upload d’animation Roblox, aucune modification de vitesse ou de dégâts.

## Traverses des cours v1

Quatre GLB originaux : portique et insert de la traverse fret Ouest, portique et insert de la traverse relais Est. Les deux ensembles ont les mêmes cotes de jeu (ouverture libre **10 × 8,2 studs**), mais deux traitements de métal et d’accent distincts. Un atlas embarqué de 128 px, une primitive par pièce. Le contrôle parcourt tous les triangles de chaque GLB. Les pièces ne remplacent que l’habillage, par paire ; les colliders et le balisage restent natifs.

Régénération : `blender -b --python tools/blender/generate_terminal_crossings.py -- --out DEST --no-render`. Contrôle : `python3 tools/blender/validate_terminal_crossings.py DEST`. Le `.blend` éditable est produit dans le même dossier.
