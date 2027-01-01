# TERMINAL ZÉRO : installer les infectés Blender dans une copie Studio

Le dossier `INFECTES/` du kit contient quatre exports destinés au montage. Chacun a **six groupes visuels** et **quatre petits cubes roses d’étalonnage**. Ces cubes servent uniquement à mesurer l’échelle et l’orientation après l’import ; ils ne sont jamais montés dans le jeu. Les GLB sources dans `assets/blender/terminal-zero` restent sans cubes.

## Essai local, sans publication

1. Ouvrir la place `Terminal-Zero-Studio.rbxlx` du kit sur ordinateur. Rester en **mode édition**, hors simulation. Dans [l’importateur 3D de Roblox Studio](https://create.roblox.com/docs/studio/importer), garder l’insertion dans Workspace et désactiver **Upload to Roblox** pour l’essai intérieur. Conserver la hiérarchie. Ne pas fusionner tout le personnage en un mesh ; l’outil doit retrouver les six groupes et `TZ_CAL_O/X/Y/Z`.
2. Importer un GLB étalonné, puis sélectionner **le modèle racine importé**, pas une pièce. Dans la barre de commandes de Studio, exécuter :

   ```lua
   local root = game:GetService("Selection"):Get()[1]
   local install = require(game:GetService("ServerScriptService").Server.SurvivalEnemyArtInstaller)
   print(install.install(root, "WALKER"))
   ```

   Utiliser `WALKER` pour Marcheur, `SPRINTER` pour Sprinteur, `BRUISER` pour Cogneur ou `BREAKER` pour Brise-quai, selon le fichier sélectionné. Ne pas remplacer un modèle d’une autre famille.
3. Vérifier le retour `true` et le dossier `ServerStorage.TZ_EnemyArt`. **Seulement après succès**, supprimer le modèle importé de Workspace (y compris les cubes roses). La copie validée reste dans ServerStorage. En cas d’échec, l’ancien gabarit n’est pas écrasé. Si le Brise-quai est aplati par l’importateur, conserver ou recréer un groupe par segment d’après les noms du GLB avant de réessayer ; ne pas distribuer les fragments à l’aveugle. Si une importation locale renvoie un identifiant vide, ne pas inventer d’ID : l’outil refuse et le rig natif reste disponible.
4. Lancer la vague 1 puis 2 ou le [scénario ASSAULT](TERMINAL_ZERO_VALIDATION_STUDIO.md). Sur un ennemi, lire `TZVisualState` : `MOUNTED` signifie que six groupes valides ont été montés ; `NATIVE_FALLBACK` signifie que le rig d’origine reste visible. Tester au moins une attaque, un impact tête/torse et un contournement pour chaque type. Vérifier également l’atlas sur les infectés courants et la conservation des matériaux du Brise-quai.

Le montage ne modifie pas les Motor6D, les volumes autoritaires, l’IA, les dégâts ou l’échelle du rig. Les visuels supplémentaires ne bloquent ni joueurs ni tirs. La préparation est réservée à l’édition locale dans Studio ; aucune commande de chargement distant, aucun ID fictif et aucune publication ne sont intégrés. Les GLB du fret suivent [leur procédure séparée](survival-terminal.md#charger-les-six-modèles-industriels).

## Construire le kit depuis le dépôt

```sh
rojo build default.project.json --output Terminal-Zero-Studio.rbxlx
python3 tools/blender/prepare_terminal_enemy_import.py --source assets/blender/terminal-zero --out INFECTES
```

Les vérifications hors moteur couvrent le format, la base d’étalonnage, les limites des pièces et le comportement de repli du montage. Elles ne prouvent pas le résultat de l’importateur Studio ni le rendu Android.
