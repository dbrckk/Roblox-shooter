# Brise-quai v1

Premier personnage original Blender de TERMINAL ZÉRO. Le GLB de revue contient 3 468 triangles, neuf matériaux et six pièces nommées avec leurs pivots. Il ne contient ni rig animé ni textures externes. Le [générateur](../../../tools/blender/generate_terminal_breaker.py) permet de recréer la source Blender éditable, le GLB et son aperçu sans service payant.

```sh
blender -b -t 6 --python-exit-code 1 --python tools/blender/generate_terminal_breaker.py -- --out /tmp/terminal-breaker
python3 tools/blender/validate_terminal_breaker.py /tmp/terminal-breaker/TZ-Brise-quai-v1.glb
```

Le GLB est **vérifié hors moteur, pas intégré au jeu**. Prochaine étape : importer la géométrie des six groupes, vérifier l’orientation et le calage sur les pivots du rig R6 du Brise-quai, puis monter les visuels sans collision ni raycast. Rejouer le scénario ASSAULT pour inspecter les poses et lisibilité mobile. Les 34 primitives de matériaux de l’export de revue justifient un atlas et un LOD moins coûteux avant la validation mobile.
