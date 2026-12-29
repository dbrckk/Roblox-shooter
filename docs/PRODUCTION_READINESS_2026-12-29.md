# IRON YARD — Production readiness / reprise 29 décembre 2026

## État vérifié
- Source: `main`, projet Rojo, GitHub Actions et publication Roblox protégée.
- Dernière version publique **documentée** dans README: place 126 (20 novembre 2026). Ne pas confondre avec la dernière version réellement en ligne sans interroger Roblox.
- Lots internes documentés jusqu'à v135: scoreboard, réticule, killcam, podium, versus, HUD. Leur présence dans le dépôt ne prouve pas leur publication.
- Contrôles Android, rendu PBR, DataStore et performances en moteur nécessitent encore une validation réelle.

## Architecture de livraison
```
src/ (Luau client + serveur) -> Rojo build -> validation CI
                                          -> autorisation de publication à usage unique
                                          -> expérience Roblox publique
assets 3D (Blender / GLB) -> vérification géométrie, collisions, LOD, matériaux
                           -> registre d'assets -> intégration Luau -> Rojo
```
Ne jamais contourner la validation de destination/identité, publier depuis un push ordinaire, ni utiliser une place privée de test.

## Lot de reprise prioritaire (six axes coordonnés)
1. **Synchronisation release** : identifier SHA de main, derniers builds verts, derniers runs de publication, version réellement publique; dresser la matrice « présent dans Git / construit / publié / vérifié Android ».
2. **Qualité visuelle** : remplacer en lots cohérents les éléments primitifs visibles par des meshes originaux (silhouettes, armes, environnement) avec PBR, LOD et budgets de triangles/texture mesurés. Conserver des collisions simples et fiables.
3. **Combat** : audit du hit registration serveur, cadence, recul, feedback, TTK, spectateur et respawn; vérifier les abus de RemoteEvents.
4. **IA** : comportement en couverture, pathfinding anti-blocage, navigation verticale, rechargement et maintien du nombre de bots.
5. **Android** : safe areas, HUD, sensibilité du glisser-tirer, qualité ECO, densité d'effets, chauffe et FPS réels.
6. **Progression et acquisition** : sauvegarde DataStore robuste, onboarding première partie, rétention, icône/vignettes originales, description et mots-clés honnêtes.

## Conditions d'acceptation avant publication
- Aucun asset propriétaire tiers copié; licences et provenance documentées.
- Rojo build et vérifications statiques/intégration sans erreur; pas de promesse de FPS sans mesures en jeu.
- Pas de régression de gameplay FFA / 1v1 / 2v2.
- Toute publication publique requiert le workflow sécurisé déjà existant, ses contrôles et les secrets autorisés.
- Statuts `implemented`, `built`, `published`, `verified-in-engine` suivis séparément.

## Connectivité
- MCP GitHub: disponible, accès écriture vérifié.
- Aucun connecteur MCP Roblox ou Blender natif découvert dans le catalogue ChatGPT le 29 décembre 2026.
- Higgsfield 3D offre des opérations Blender sur ses propres projets; ne présume pas d'accès à un Blender local ou à Roblox Studio.
