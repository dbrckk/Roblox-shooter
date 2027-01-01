# TERMINAL ZÉRO : installer les relais et balises Blender

Utiliser la place locale du kit. Les trois exportations dans `OBJECTIFS/` possèdent un corps, une lentille et quatre cubes roses d’étalonnage. Les originaux dans le dépôt restent sans cubes.

1. En mode édition, importer un GLB étalonné via l’[importateur 3D de Roblox Studio](https://create.roblox.com/docs/studio/importer). Conserver la hiérarchie, ne pas fusionner le corps et la lentille, rester en import local pour l’essai.
2. Sélectionner la racine importée dans Workspace puis utiliser la barre de commandes :

   ```lua
   local root = game:GetService("Selection"):Get()[1]
   local install = require(game:GetService("ServerScriptService").Server.SurvivalObjectiveInstaller)
   print(install.install(root, "RELAY"))
   ```

   Donner la valeur correspondant au fichier : `RELAY` (les deux relais réutilisent le même gabarit), `BEACON` (balise au centre), `MARKER` (quatre bornes). Le résultat est rangé dans `ServerStorage.TZ_ObjectiveArt`. Après confirmation seulement, supprimer le modèle source et les cubes de Workspace. Si une importation locale renvoie un identifiant vide, laisser le modèle natif ; ne pas inventer d’ID.
3. En jeu, lire `TZVisualState` sur les relais et le disque d’extraction, ainsi que sur son dossier **Extraction markers** : `MOUNTED` indique l’utilisation de l’habillage, `NATIVE_FALLBACK` le décor natif. Vérifier les noms A/B et les interactions, qui sont toujours portés par le jeu.
4. Dans le [scénario EXTRACTION](TERMINAL_ZERO_VALIDATION_STUDIO.md), vérifier : balise et bornes cachées entre les fenêtres, ambre avant activation, menthe après activation et menthe pâle pendant le regroupement. Sortir du cercle doit annuler le décompte et ramener les lentilles à l’état activé. Le disque reste visible, et la balise comme les bornes n’ajoutent aucune collision ni modification de portée.

Le ZIP contient aussi les [infectés étalonnés](TERMINAL_ZERO_IMPORT_INFECTES.md), séparés dans `INFECTES/`. La place doit encore être ouverte et vérifiée dans Studio ; rien dans ce kit ne publie des assets ou une expérience.

## Reproduire les exports d’import

```sh
rojo build default.project.json --output Terminal-Zero-Studio.rbxlx
python3 tools/blender/prepare_terminal_enemy_import.py --objectives --source assets/blender/terminal-zero --out OBJECTIFS
python3 tools/blender/prepare_terminal_enemy_import.py --source assets/blender/terminal-zero --out INFECTES
```
