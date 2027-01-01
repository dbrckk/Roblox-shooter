# TERMINAL ZÉRO : validation Studio sans publication

Utiliser une **copie locale** du dernier `IRON-YARD-Survie.rbxlx` généré par Rojo, ou construire la place depuis la branche. Ne pas publier cette copie. L’activation des scénarios n’est autorisée que si le serveur confirme qu’il tourne dans Studio. Sans scénario, le jeu démarre normalement en vague 1.

## Préparer une partie

1. Dans la copie locale, **en mode édition avant de lancer** la simulation, créer sur Workspace un attribut de type **String** nommé `IYStudioScenario` avec une valeur de la table ci-dessous.
2. Pour attendre deux personnages, ajouter un attribut **Number** `IYStudioMinimumPlayers=2` et lancer deux clients. Pour un essai solo, omettre cet attribut ou le laisser à 1. Utiliser les [modes de test Roblox Studio](https://create.roblox.com/docs/studio/testing-modes) pour le test serveur/clients et l’émulation d’écran mobile.
3. En jeu, le HUD doit afficher `[STUDIO · …]`. La première manche seule est préparée ; après une défaite ou une extraction, la relance revient à la vague 1 normale. Une extraction ignorée poursuit la même manche préparée en vague 6. Les manches préparées ne modifient pas les records, même ceux de session.

| Valeur exacte | Point de départ | Contrôle à noter |
|---|---|---|
| `MODULES` | Avant vague 2, 160 points | Trois cartes lisibles et choix personnel sans bloquer l’autre client ; passer ou attendre n’achète rien. |
| `BUILD` | Avant vague 4, Cryogivre équipé, 420 points | Cryogivre ne peut pas être choisi deux fois. Ajouter Bobine puis faire deux impacts successifs sur le même infecté, en confirmant la synergie. |
| `ASSAULT` | Avant vague 5, Cryogivre + Bobine, 650 points | Observer le Brise-quai, la zone avant impact, une esquive et une annulation par élimination. Activer ensuite les deux relais, vérifier remises et porte nord depuis les deux côtés. |
| `EXTRACTION` | Directement dans la fenêtre d’extraction de vague 5 | Activer la balise ; vérifier l’attente du deuxième joueur, la remise à zéro si quelqu’un sort, le résultat individuel et la relance. Refaire un essai sans activer pour confirmer la reprise en vague 6. |

## Validation normale et preuve

- Retirer les deux attributs puis refaire une manche naturelle, sans points offerts : vague 1, modules, premier secours, et extraction en solo ou en escouade. C’est ce parcours qui sert à mesurer le rythme.
- Installer les [relais et balises étalonnés](TERMINAL_ZERO_IMPORT_OBJECTIFS.md), puis vérifier les transitions éteint → ouvert → activé → regroupement.
- Installer les modèles R6 suivant la [procédure des infectés étalonnés](TERMINAL_ZERO_IMPORT_INFECTES.md), puis confirmer `TZVisualState=MOUNTED` pour chaque famille.
- Importer les six GLB du kit dans `ServerStorage.IRON_YARD_FittedInputs` comme indiqué dans [Survie au terminal](survival-terminal.md). Confirmer `IYFittedVisualState=ACTIVE` puis regarder l’alignement et tester les passages/collisions. Vérifier aussi le décor de secours sans les modèles.
- Consigner : commit, scénario, nombre de clients, appareil ou préréglage d’écran, temps mesuré et résultat attendu/observé. L’émulateur d’affichage de Studio n’est pas une mesure de FPS sur Redmi 13C.
- Laisser un cas « non vérifié » si le test moteur ou appareil n’a pas été fait. La compilation et les simulations Luau ne valident pas à elles seules l’affichage, les collisions ou la navigation dans le moteur.
