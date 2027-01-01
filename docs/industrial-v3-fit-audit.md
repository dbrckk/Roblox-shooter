# IRON YARD — contrôle de placement des accessoires Blender V3

## Source et résultat

Le [lot ZIP](https://github.com/dbrckk/Roblox-shooter/actions/runs/53175244865/artifacts/18414419503) vient du job GitHub Actions `export` de la [PR #335](https://github.com/dbrckk/Roblox-shooter/pull/335), commit `3744f70df27aa8f24bcc89830efe87e71db2c9a6`. Ce n’est pas le résultat de la mission Hermes/VPS #330. SHA-256 du ZIP : `62d7a8df0c093c4c6716cec6dc553701bef6a8525361f70d4682dee674e2e650`.

L’archive a été téléchargée ; les six tailles et SHA-256 ont été vérifiés contre `catalog.json`. Le validateur de la même révision a repassé les six GLB. Les dimensions ci-dessous sont l’union des bornes d’accesseurs POSITION de toutes les primitives du mesh, dans les axes du GLB (Y vers le haut). Les nœuds mesh n’avaient qu’une translation, qui ne modifie pas ces dimensions. Les dimensions sont en unités GLB avant import et ne sont pas des dimensions mesurées dans Roblox Studio.

| Modèle | X × Y × Z | Triangles |
|---|---:|---:|
| Barricade | 2,8 × 1,2 × 1,0 | 972 |
| Caisse | 1,4 × 1,1 × 1,195 | 864 |
| Conteneur | 4,1 × 2,6 × 2,32 | 1 284 |
| Portique | 3,35 × 3,15 × 0,65 | 864 |
| Conduit | 2,8 × 1,18 × 0,94 | 1 296 |
| Façade | 3,0 × 3,0 × 0,395 | 972 |

## Avant d’activer des accessoires dans le jeu

- **Conteneur.** Il n’y a qu’un GLB, pas trois variantes. Fabriquer les variantes pour les volumes de collision 24 × 15/21/27 × 22 de la mission #330 et garder les mêmes repères au sol. Un redimensionnement uniforme ne permet pas de respecter ces gabarits ; éviter de simplement étirer la tôle et les détails.
- **Caisse.** Le rapport hauteur/largeur du modèle est d’environ 0,79, contre 0,41 pour le collider 9 × 3,7 × 9. Réutiliser la construction et les matériaux en ajustant la géométrie, pas en réduisant de moitié tous les détails verticaux à l’import.
- **Portique et conduit.** Vérifier les pivots, la hauteur du passage et l’absence de collision visuelle imprévue. Les logs Blender signalent un modificateur de normales non appliqué sur le conduit ; inspecter son rendu avant de valider la silhouette et les reflets.
- **Garde-fou.** Laisser les colliders et les IDs V2 en place tant que les variantes ne sont pas vérifiées dans Studio. Le contrôle GLB ne prouve ni le rendu Roblox, ni les collisions, ni les performances mobiles. Aucun import, aucun changement de registre et aucune publication dans ce contrôle.
