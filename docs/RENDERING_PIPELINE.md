# Pipeline de rendu IRON YARD

## Ce qui est réellement appliqué

| Élément | Implémentation Roblox | Fichier |
| --- | --- | --- |
| Éclairage image / HDRI | `Sky` à 6 faces (textures stock Roblox) + `EnvironmentDiffuseScale` / `EnvironmentSpecularScale` | `src/server/ArenaArt.luau`, `src/shared/RenderPipelinePolicy.luau` |
| Ombres | `Lighting.Technology = "Future"`, `GlobalShadows`, `ShadowSoftness` par preset ; lampes locales sans ombres portées | `default.project.json`, `src/client/EnvironmentLighting.client.luau` |
| Tone mapping | `ColorCorrectionEffect` (luminosité, contraste, saturation, teinte) + `ExposureCompensation` | `src/client/EnvironmentLighting.client.luau` |
| Bloom | `BloomEffect` avec intensité, taille et seuil par preset | `src/client/EnvironmentLighting.client.luau` |
| Profondeur atmosphérique | `Atmosphere` (densité, brume, éclat) et brouillard de carte | `src/client/EnvironmentLighting.client.luau`, `src/server/MapService.luau` |
| Reflets | Reflets d'environnement du ciel + `MaterialVariant` PBR (Color/Normal/Roughness/Metalness) | `src/server/WorldPbrMaterials.luau`, `src/client/WorldPbrClient.client.luau` |
| Ombres de contact | Pool local de 8 parts plates sous joueurs et bots, sans collision/raycast serveur, coupé en ECO ; tri par distance précalculée sans allocation par rafraîchissement | `src/client/ContactShadow.client.luau`, `src/shared/ContactShadowPolicy.luau` |
| Poussière de contacts | Pool local de 8 parts maximum pour pas, glissade et atterrissage sur surfaces meubles, sans collision/requête/ombre, coupé en ECO | `src/client/FootstepDust.luau`, `src/shared/FootstepDustPolicy.luau` |
| Particules ambiantes | Pool local de 10 parts maximum (poussière YARD/SORTING, braises FOUNDRY, brume SKY/DOCK), cadence par preset, coupé en ECO, aucun dégât ni collision | `src/client/ArenaAmbience.client.luau`, `src/shared/ArenaAmbiencePolicy.luau` |
| Rayons du soleil | `SunRaysEffect` discret, uniquement en QUALITY desktop | `src/client/EnvironmentLighting.client.luau` |
| PBR monde | 3 familles requises (`freight_steel`, `warehouse_steel`, `yard_asphalt`) + 3 optionnelles (`yard_concrete`, `painted_metal`, `timber_crate`) avec fallback natif si les IDs propriétaires manquent | `src/shared/WorldPbrPolicy.luau`, `tools/assetforge/generate_world_maps.py` |

## Limites assumées de Roblox

Roblox n'expose pas de TAA réglable par script, ni de motion blur par vélocité, ni de passe post-traitement personnalisée. IRON YARD ne prétend donc pas les implémenter :

- **Stabilité temporelle** : LOD par secteur, pool d'effets, ombres douces et suivi de caméra existant (option mouvement réduit respectée).
- **Flou de mouvement** : non disponible sans shader externe ; aucun flou global n'est ajouté pour ne pas dégrader la lisibilité compétitive.
- **Ombres de contact** : approximation par pool de parts sombres sous les personnages, pas une occlusion ambiante par pixel.
- **Profondeur de champ** : désactivée en jeu (flou de visée interdit) ; réservée aux futurs menus si nécessaire.

## Ambiance par arène

`src/shared/ArenaMoodPolicy.luau` (pur, testé) applique sur le pipeline de preset un décalage d'exposition, un facteur de saturation et de densité de l'atmosphère, et un ajout de brume par arène : `YARD` neutre, `SORTING` légèrement plus frais et brumeux, `FOUNDRY` plus chaud et poussiéreux, `SKY` plus clair en altitude, `DOCK` brume côtière. `EnvironmentLighting` multiplie/ajoute ces valeurs aux réglages du preset ; aucune géométrie, collision ou valeur de gameplay n'est touchée. Preuves : `scripts/test_arena_mood_policy.luau`, `scripts/check_arena_mood_contract.py`. Vérification visuelle en Roblox (captures des 5 arènes en ECO/BALANCED/QUALITY) à faire.

## Particules ambiantes par arène

`src/shared/ArenaAmbiencePolicy.luau` (pur, testé) fixe cinq identités bornées : poussière en suspension dans le YARD et le SORTING BAY, braises montantes dans la FOUNDRY, brume fine en altitude au SKY DEPOT et embruns au DRY DOCK. Chaque profil ne dépasse pas 0,32 stud de rayon, 1,5 stud/s de dérive et 3,4 s de durée de vie.

`src/client/ArenaAmbience.client.luau` entretient un pool local de 10 parts maximum, sans collision, requête, toucher, ombre portée, lumière, `Tween`, `Debris`, rayon ni réseau. Le budget par preset est strictement nul en ECO, puis 3 (mobile équilibré), 4 (mobile qualité), 5 (bureau équilibré) et 8 (bureau qualité), avec une cadence d'émission de 0,30 s à 0,75 s. Le suivi à 30 Hz n'existe que tant qu'au moins une particule est visible : un client au repos ne conserve aucune connexion `RenderStepped` pour ce lot. Un changement d'arène ou le passage en ECO libère immédiatement les parts visibles ; la destruction du script nettoie le dossier `IronYardAmbience`.

Preuves : `scripts/test_arena_ambience_policy.luau`, `scripts/check_arena_ambience_contract.py`. Vérification visuelle en Roblox (cinq arènes, trois presets, absence de gêne au réticule) à faire.

## Budget des ombres de contact et des lectures par image

`ContactShadowPolicy.order` calcule une seule distance au carré par candidat (œil fourni une fois, aucun appel à `Workspace.CurrentCamera` dans le comparateur) puis trie par distance croissante et ordre de découverte. `ContactShadow.client.luau` réutilise une liste de candidats bornée, un ensemble `seen` vidé par `table.clear` et un petit sac de tables d'entrée : le rafraîchissement à 10 Hz n'alloue plus de table ni de tri par tick. `init.client.luau` ne résout plus les parties du personnage qu'une fois par image dans le pas caméra, et `WeaponVisuals:_render` lit le service `Players` mis en cache au chargement du module. Ces trois suppressions sont vérifiées par `scripts/check_render_pipeline_contract.py` et `scripts/check_frame_budget_contract.py` (structure uniquement : aucun gain de FPS n'est mesuré ici).

## Budgets par preset

| Preset | Bloom | Ombres de contact | Poussière de contacts | Particules | SunRays | IBL diffus / spéculaire |
| --- | --- | --- | --- | --- | --- | --- |
| ECO | non | 0 | 0 | 0 | non | 0,45 / 0,25 |
| BALANCED mobile | non | 2 | 2 | 3 | non | 0,55 / 0,40 |
| QUALITY mobile | non | 2 | 3 | 4 | non | 0,62 / 0,50 |
| BALANCED desktop | oui (0,04) | 4 | 4 | 5 | non | 0,68 / 0,55 |
| QUALITY desktop | oui (0,09) | 6 | 6 | 8 | oui | 0,78 / 0,85 |

## Vérifications et recette manuelle

- Local / CI : compilation Luau, `scripts/test_render_pipeline_policy.luau`, `scripts/test_contact_shadow_policy.luau`, `scripts/test_world_pbr_policy.luau`, `scripts/test_world_pbr_pipeline.py`, `scripts/check_render_pipeline_contract.py`, `scripts/check_frame_budget_contract.py`, `scripts/check_visual_identity.py`, `scripts/check_world_pbr_coverage.py`.
- Roblox (obligatoire, non exécuté en CI) : captures avant/après en 1080p PC et Galaxy A52, contrôle du ciel et des reflets, bloom discret en QUALITY, ombres de contact sous joueur/bots, repli ECO sans bloom/ombres/SunRays, mesure P95/P99 (cible 16,7 ms PC, 33,3 ms Galaxy A52), absence de régression sur collisions, hitboxes et raycasts.
- Les familles PBR optionnelles ne s'activent qu'après upload propriétaire des 24 images générées et mise à jour de `src/shared/WorldPbrAssetIds.luau` ; aucun ID n'est inventé.

## Poussière de pas, glissade et atterrissage

`src/shared/FootstepDustPolicy.luau` (pur, testé) réutilise l'identité de matière de `CombatVfxProfile.surfaceKind` : seules les surfaces meubles `STONE` et `EARTH` soulèvent une poussière brève, avec budgets 0/2/3/4/6 et un pool maximal de 8 `Part` locales. `src/client/FootstepDust.luau` crée ses parts à la demande (aucune en ECO), sans collision, requête, toucher, ombre, lumière, `Tween`, `Debris` ni réseau. Le cadencement vient de `MovementAudio` (`contactListener` sur `STEP`, `LANDING`, `SLIDE`) et l'avancement du pool est appelé par le pas caméra existant : aucune boucle supplémentaire, aucun raycast. Preuves : `scripts/test_footstep_dust_policy.luau`, `scripts/check_footstep_dust_contract.py`. Vérification visuelle en Roblox à faire.

## Fumée de bouche poolée

`src/shared/MuzzleSmokePolicy.luau` (pur, testé) autorise un souffle translucide après les tirs locaux uniquement sur bureau BALANCED (0,32 s) et QUALITY (0,20 s) ; aucune émission en ECO, sur tactile, au couteau ou pour les tirs distants. `WeaponVisuals:drawLocalMuzzleFlash` réutilise `TransientFxPool` avec une priorité basse et des dimensions/durées bornées (≤ 0,5 s), sans nouvelle instance au-delà du pool, sans asset ni réseau. Preuves : `scripts/test_muzzle_smoke_policy.luau`, `scripts/check_combat_comfort_contract.py`. Vérification visuelle en Roblox à faire.
