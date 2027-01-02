# TERMINAL ZÉRO : état et réception des assets

- **P0_MODELES : TERMINE** — toutes les familles indispensables ont des sources et exports contrôlés hors moteur. [Fret v3](https://github.com/dbrckk/Roblox-shooter/pull/335) ; [sources et rapports des autres lots](../assets/blender/terminal-zero/README.md). Ce jalon ne valide ni le montage ni le rendu dans Roblox.
- **P0_STUDIO : EN_COURS** — chaque famille P0 doit être effectivement montée et vérifiée dans une vraie session Studio. La qualité tactile et la performance Android nécessitent un essai d’appareil séparé.

Ne changer un état en `TERMINE` qu’en ajoutant le commit ou artefact et les preuves correspondantes. Une validation de structure GLB ou une simulation Luau ne valide pas Studio.

| Lot P0 | Modèles | Intégration / preuve restante |
|---|---|---|
| Fret, quatre bases et deux variantes | 6 GLB Blender validés hors moteur | Importer et confirmer les collisions, l’orientation et les matières des 13 placements. |
| Infectés | 5 GLB, pivots contrôlés : Marcheur, Sprinteur, Cogneur, Brise-quai et Déphaseur | Rigs Blender éditables pour les cinq infectés ; courbes du Brise-quai et des trois profils ordinaires tirées du code de jeu. Monter dans Studio, vérifier animations, atlas et impacts. |
| Relais, balise et bornes | 3 GLB, corps/lentilles contrôlés | Installateur prêt. Vérifier interactions, visibilité et transitions d’état dans Studio. |
| Soins, armure et casiers | 3 GLB contrôlés ; un casier réutilisé cinq fois | Montage et plaques reliés au jeu. Confirmer l’import, les prix visibles, les remises et l’absence de nouveaux obstacles dans Studio. |
| Modules physiques et signalétique finale | 3 GLB contrôlés : Bobine, Cryogivre, Secouriste ; plaques et textes dynamiques déjà en jeu. | Vignettes en partie câblées après import, avec repli texte et largeur minimale. Confirmer l’affichage et la sélection dans Studio. Logo de façade, plaque de direction et signalétique présents dans le lot hangar. |
| Survivant et bras FPS | Opérateur R6 (2 860 triangles) et paire FPS assortie (812), atlas partagé et pivots vérifiés hors moteur. | Montage sur le R6 et le viewmodel câblé, avec repli natif. Vérifier le poignet, la visée, le rechargement et la lisibilité mobile dans Studio. |
| Enveloppes d’arsenal du jeu | Kit de départ : Arc de quai, Veille, Balise à main, chacun en version proche et distante. Casiers : Ronde, Mistral, Onde, Prisme et Horizon, cinq paires proche/distante validées hors moteur. | Monter les habillages sans modifier les règles, vérifier la visée, les poses, la silhouette distante et la lisibilité des offres. |
| Hangar, passerelles et départ | 10 GLB contrôlés : façade, battant, paroi, auvent, quatre habillages de franchissement et deux enseignes. [Rapport](../assets/blender/terminal-zero/TZ-Hangar-v1.validation.json). | Montage conditionnel après import : volumes natifs conservés, battant synchronisé. Vérifier la baie ouverte, les jointures et la lecture des plaques dans Studio. |

**Prochain jalon :** importer les assets P0, relier les habillages d’arsenal restants aux poses, puis réaliser la réception dans une vraie session Studio. [Guide d’import groupé](TERMINAL_ZERO_VALIDATION_STUDIO.md#kit-dimport-groupé-local-sans-publication). Les lots P1/P2 du catalogue sont des extensions : leurs variantes, la vague 10 et la deuxième carte ne bloquent pas la première version. Pas de date de fin fiable tant que l’accès à Studio n’est pas confirmé.

**Preuves attendues pour clore :** liens des livrables par lot, résultats des validateurs hors moteur, captures et observations de Studio (date, commit, cartes et scénarios parcourus), puis essai Android pour la lisibilité et la tenue du budget. Noter explicitement ce qui n’a pas été vérifié.
