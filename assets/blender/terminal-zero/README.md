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
