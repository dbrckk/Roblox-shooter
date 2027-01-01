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

## Postes de service

Importer les trois GLB de `STATIONS/` avec le même installateur et les types `AID`, `ARMOR` et `SUPPLY`. Le jeu instancie `SUPPLY` sur les cinq casiers sans dupliquer l’asset. Le carter et la lentille d’un gabarit valide remplacent le visuel natif ; une plaque séparée conserve le nom et le prix au-dessus du poste. Contrôler `TZVisualState` sur les postes et chaque casier dans Workspace.

Tester un achat avant et après les deux relais : les plaques soins/armure doivent afficher les prix réduits (150/250) et les casiers conserver leurs prix propres. Les lentilles ne représentent pas le solde d’un joueur. Les prompts, le paiement et la portée des interactions restent inchangés.

Le ZIP contient aussi les [infectés étalonnés](TERMINAL_ZERO_IMPORT_INFECTES.md), séparés dans `INFECTES/`. La place doit encore être ouverte et vérifiée dans Studio ; rien dans ce kit ne publie des assets ou une expérience.

## Reproduire les exports d’import

```sh
rojo build default.project.json --output Terminal-Zero-Studio.rbxlx
python3 tools/blender/prepare_terminal_enemy_import.py --objectives --source assets/blender/terminal-zero --out OBJECTIFS
python3 tools/blender/prepare_terminal_enemy_import.py --stations --source assets/blender/terminal-zero --out STATIONS
python3 tools/blender/prepare_terminal_enemy_import.py --source assets/blender/terminal-zero --out INFECTES
```
