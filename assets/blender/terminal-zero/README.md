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
