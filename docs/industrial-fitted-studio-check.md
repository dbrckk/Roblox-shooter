# IRON YARD — préparer l’intégration des modèles ajustés

Les quatre exports se trouvent dans l’artefact `iron-yard-v3-collider-fitted` du workflow Blender de la PR. Le catalogue donne la taille, les triangles, le SHA-256 et le gabarit de chaque GLB. Cet artefact GitHub Actions ne constitue pas un résultat de la mission Hermes/VPS.

| Fichier | Gabarit Roblox, X × Y × Z |
|---|---:|
| `iy_v3_fitted_short.glb` | 24 × 15 × 22 |
| `iy_v3_fitted_medium.glb` | 24 × 21 × 22 |
| `iy_v3_fitted_tall.glb` | 24 × 27 × 22 |
| `iy_v3_fitted_crate.glb` | 9 × 3,7 × 9 |

Préserver le volume natif comme seule source de collisions. Placer le pivot visuel au centre du pied du volume, pas au centre vertical : à la moitié de la hauteur sous le centre du collider, dans ses axes locaux. Vérifier l’orientation des portes avant de répéter le modèle. Utiliser une échelle uniforme validée aux dimensions ci-dessus ; ne pas étirer un même modèle pour créer les trois hauteurs.

Dans une copie de travail de la scène, comparer devant/côté/dessus avec les volumes existants visibles. Contrôler que les textures de couleur, de normales et de rugosité sont importées, et qu’aucune arête ne dépasse au sol. Vérifier le cadrage et la lisibilité à distance, en particulier en qualité mobile. Le workflow vérifie les fichiers Blender mais ne remplace pas ce contrôle dans Studio.

N’activer ni nouveaux identifiants d’assets ni publication avant cette revue. Aucun remplacement n’est fait par le générateur ou le workflow.
