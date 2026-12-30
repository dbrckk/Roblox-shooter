# Parité de complétude avec RIVALS — état IRON YARD

Objectif : couvrir les systèmes de jeu qui font la complétude de RIVALS (modes, progression, économie, cosmétiques, contrats, saison, classement) avec du contenu et du code **propres à IRON YARD**. Aucun nom, modèle, carte, son ou texte de RIVALS n'est copié.

## Matrice de parité

| Système | RIVALS | IRON YARD | Fichiers |
| --- | --- | --- | --- |
| Modes publics | FFA, Gun Game, TDM | FFA, **Gun Game** (TDM différé) | `src/shared/ModeCatalog.luau`, `src/shared/GunGame.luau`, `src/server/GunGameService.luau` |
| Duels compétitifs | 1v1, 2v2 | 1v1, 2v2 réservés + classé 1v1 | `src/server/DuelRoom.luau`, `src/server/MatchService.luau` |
| Armes | Arsenal varié | 8 armes (`WeaponConfig`), 3 presets de kit | `src/shared/WeaponConfig.luau`, `src/shared/OperatorKit.luau` |
| Entraînement | Practice range | Stand de tir, drills, records | `src/server/PracticeRange.luau` |
| Progression | XP, niveaux, maîtrise | XP de carrière et de session, maîtrise par arme | `src/server/ProgressionService.luau`, `src/server/CombatAwards.luau` |
| Économie | Monnaie de jeu | **SCRAP** crédité côté serveur (éliminations, victoires, manches, contrats) | `src/server/ProfileService.luau`, `src/server/ProfileLedger.luau` |
| Boutique | Boutique tournante | **Boutique quotidienne** (4 offres, 1 remisée, rotation UTC) | `src/shared/Shop.luau` |
| Caisses | Caisses cosmétiques | **Salvage Crate** (200) et **Foundry Crate** (650), doublons remboursés | `src/shared/Cases.luau` |
| Cosmétiques | Wraps, charms, finishers | **Wraps, charms, finishers** (4 slots équipables) | `src/shared/Cosmetics.luau`, `src/client/WeaponVisuals.luau`, `src/client/FinisherCard.client.luau` |
| Contrats | Quotidiens / hebdomadaires | **3 contrats quotidiens + 3 hebdomadaires**, récompenses SCRAP + XP de passe | `src/shared/Contracts.luau`, `src/server/ProfileService.luau` |
| Passe de saison | Battle pass | **Yard Pass** : 30 paliers sur saisons de 90 jours | `src/shared/SeasonPass.luau` |
| Classé | Rang, divisions, saisons | ELO, divisions, saisons ; **classement public top 10** par saison (OrderedDataStore) | `src/shared/League.luau`, `src/server/Ranked.luau`, `src/server/LeaderboardService.luau` |
| Hub | Menu central | Pages base : boutique, collection, contrats, passe, classement, choix de mode | `src/client/OperationsHub.luau` |

## Règles d'intégrité

- Toute valeur de jeu (prix, roll de caisse, récompense, ELO, progression) est décidée **côté serveur**. Le client n'envoie qu'une intention (acheter tel article, ouvrir telle caisse, équiper tel cosmétique).
- Chaque écriture de profil passe par `ProfileLedger.apply` dans `DataStore:UpdateAsync` avec un identifiant d'opération (GUID) : un rejeu ne crédite pas deux fois.
- Les rolls de caisses sont générés serveur (`Random.new():NextNumber(0, 1)`).
- Les remotes sont limités par `RemoteGuard` + `RemoteRatePolicy` (`ProfileAction`, `ModeRequest`, `Leaderboard`).
- Les changements de mode public à plusieurs humains exigent une majorité stricte des humains éligibles dans une fenêtre de 45 s (`ModeRequestPolicy`, pur) ; un joueur seul conserve le changement immédiat.
- Logique pure = modules `src/shared/` sans `GetService`, testés par `scripts/test_*.luau` ; contrats statiques = `scripts/check_*_contract.py`.

## Vérifications locales (CI)

```bash
./luau scripts/test_cosmetics.luau
./luau scripts/test_shop.luau
./luau scripts/test_cases.luau
./luau scripts/test_contracts.luau
./luau scripts/test_season_pass.luau
./luau scripts/test_profile_ledger.luau
./luau scripts/test_mode_catalog.luau
./luau scripts/test_gun_game.luau
./luau scripts/test_league.luau
./luau scripts/test_leaderboard_policy.luau
./luau scripts/test_scrap_rewards.luau
./luau scripts/test_content_catalog.luau
python3 scripts/test_operator_hub.py ./luau
python3 scripts/check_profile_contract.py
python3 scripts/check_gun_game_contract.py
python3 scripts/check_leaderboard_contract.py
python3 scripts/check_parity_contract.py
```

## Journal des lots — 23 décembre 2026

- **Visibilité de la boucle économique** : `ScrapRewards` centralise les montants (5 par élimination, 40 par victoire, 10 par manche terminée). Les résultats affichent `+X SCRAP` et le solde total ; le hub affiche le solde et le nombre de contrats prêts à réclamer. `IronYardRoundScrap` est remis à zéro à chaque manche.
- **Boutique et collection** : aperçu 3D de l'AR-24 équipé (wrap et charme visibles) et nuanciers de couleurs par article, y compris avant achat.
- **Caisses** : page `CAISSES` dans la base du hub (Salvage Crate 200, Foundry Crate 650), tirage serveur, nom du dernier objet obtenu, doublon remboursé et aperçu 3D. Avant ce lot, les caisses existaient côté serveur mais étaient inaccessibles en jeu.
- **Contrats** : noms localisés FR/EN (`Contracts.label`) avec période QUOTIDIEN/HEBDO affichée.
- **Fiabilité DataStore** : en cas d'échec de chargement temporaire, `ProfileService` réessaie jusqu'à trois fois (2 s puis 4 s) sans écraser un état plus récent déjà écrit.
- **Contrats statiques** : les contrats réticule et inspection d'arme, devenus obsolètes, sont réalignés sur le code actuel (seul le remote de préférences Kit est autorisé dans le HUD ; touche F vérifiée par expression exacte).
- **Première session** : en plus du briefing de première manche, le hub affiche au nouveau joueur (XP carrière à 0) un rappel « joue une manche, gagne du SCRAP, dépense-le dans BASE » adapté au clavier, au tactile et à la manette.
- **Inventaire de contenu testé** : `test_content_catalog.luau` prouve 8 armes aux statistiques distinctes et 5 arènes aux libellés et rotations distincts (FREIGHT YARD, SORTING BAY, FOUNDRY, SKY DEPOT, DRY DOCK).
- **Résultats Gun Game** : titre VICTOIRE/TERMINÉ GUN GAME, colonne PALIER x/7 et ligne personnelle avec palier atteint ; le vainqueur reste imposé par le serveur.
- **Identité audio des arènes** : `YardStyle.reverb` associe une réverbération ambiante locale à chaque arène (ParkingLot, StoneRoom, Hangar, Mountains, Quarry), appliquée par `EnvironmentLighting` sans asset ni réseau.
- **Accès à la base** : depuis l'accueil du hub, touche `B` (clavier) ou `X` (manette) ouvre la base ; le bouton tactile reste disponible ; l'indication de périphérique rappelle le raccourci.
- **HUD et résultats responsive** : l'écran de résultats de manche est dans la zone sûre (`CoreUISafeInsets`) ; le contrat HUD mobile verrouille les mises à l'échelle (module pur `HudFit` testé par `test_hud_layout.luau`), le plafond 340×80 et les troncatures de texte.

Preuves locales : suites Luau `test_scrap_rewards`, `test_cosmetics`, `test_contracts`, `test_profile_ledger`, simulation hub, contrats `check_profile_contract`, `check_match_language`, `check_remote_rate_contract` et compilation complète. Aucune de ces preuves ne remplace la recette Roblox ci-dessous.

- **Jeu solo contre l'IA** : `SoloPlayPolicy` autorise FFA et Gun Game dès 1 humain, plafonne le remplissage à 3 bots en solo (4 en multi), et `MatchService` publie `IronYardSoloActive`. Le hub libelle « SOLO VS IA » sur les modes, le HUD ajoute « SOLO VS IA » en manche live et guide vers le hub quand la recherche de duel ne trouve personne, les résultats marquent la manche. Preuves : `test_solo_play_policy.luau`, `check_solo_contract.py`, `test_operator_hub.py`. Recette Roblox : lancer seul, vérifier 3 bots, choisir Gun Game au hub sans « 2 JOUEURS MINIMUM », terminer l'échelle avant le chrono, vérifier HUD/résultats et la charge CPU.

- **Pipeline de rendu** : `RenderPipelinePolicy` pilote tone mapping, bloom, IBL, ombres douces et budgets par preset ; `ArenaArt` crée `IronYardSky` (6 faces) et l'IBL en `Future` ; `EnvironmentLighting` applique les profils ; `ContactShadow.client.luau` ajoute un pool local d'ombres de contact (ECO coupé). PBR étendu à 6 familles (3 requises + 3 optionnelles avec fallback natif). Limites documentées : pas de TAA ni motion blur par script dans Roblox (`docs/RENDERING_PIPELINE.md`). Preuves : `test_render_pipeline_policy.luau`, `test_contact_shadow_policy.luau`, `test_world_pbr_policy.luau`, `check_render_pipeline_contract.py`, `test_world_pbr_pipeline.py`. Recette Roblox : captures avant/après 1080p et Galaxy A52, contrôle du ciel/reflets/bloom/ombres, repli ECO, P95/P99.

- **Rythme du Yard Pass** : `EconomyAudit` mesure le SCRAP et l'XP de passe d'une manche type (6 éliminations, 1 victoire) ; les poids de `SeasonPass.xpForEvents` sont rééquilibrés (match 10, élimination 2, tête 4, victoire 25, plafond 590) pour viser 30 paliers en 10–25 sessions de 4 manches au lieu d'environ 14 manches. Preuves : `test_economy_audit.luau`, `test_season_pass.luau`, `test_profile_ledger.luau`, `check_profile_contract.py`. Recette Roblox : jouer 3 manches FFA, vérifier la progression de palier et l'achat d'une caisse ; confirmer qu'une session de 4 manches rapporte environ 0,8–1 palier.

- **Retour hub clavier/manette** : `HubNavigation` mappe chaque sous-page vers sa page parente ; `OperationsHub` traite `ButtonB` et `Backspace` en retour (BASE → accueil, BOUTIQUE → BASE, aperçu → COLLECTION), sans changer `B`/`ButtonX` sur l'accueil ni le bouton RETOUR tactile. Preuves : `test_hub_navigation.luau`, `check_hub_navigation_contract.py`, simulation `test_operator_hub.py`. Recette Roblox : clavier `B`/`Backspace`, manette `ButtonX`/`ButtonB`, tactile RETOUR sur BASE, BOUTIQUE, COLLECTION et FORMATION.

- **Sonde de performance locale** : `FrameTimeStats` calcule P50/P95/P99/max/avg dans un anneau fixe de 120 échantillons ; `PerfProbe.client.luau` affiche la mesure sur `F3` (une étiquette réutilisée, mise à jour deux fois par seconde, aucun remote ni accès serveur), avec cibles 16,7 ms bureau / 33,3 ms tactile. Preuves : `test_frame_time_stats.luau`, `check_perf_probe_contract.py`. Recette Roblox : `F3` en 1080p PC et Galaxy A52, 60 s de manche en ECO/BALANCED/QUALITY, relever P95/P99/max et comparer aux cibles. Aucune mesure réelle n'a été exécutée dans cet environnement.

- **VFX surfaces polymère, tissu/cuir et verre/glace** : `CombatVfxProfile` couvre désormais `Plastic`, `SmoothPlastic`, `Rubber` (POLYMER sans poussière de béton), `Fabric`/`Leather` (SOFT, éclats souples, pas de poussière dure), `Neon`/`Ice` (GLASS). `WeaponVisuals.drawImpact` respecte `surface.dust` et les sons de pas/glissade locaux (`MovementContactAudio`, `MovementAudio`) ont des profils POLYMER/SOFT bornés. Preuves : `test_combat_vfx_profile.luau`, `check_surface_vfx_contract.py`, `check_combat_feedback_contract.py`, `check_weapon_presentation_contract.py`, compilation OK. Aucun nouvel asset ni remote ; recette Roblox : impacts sur caisses/bots/props plastiques et tissu, pas de nuage de poussière grise sur polymère, pas de son manquant.

- **Détails 3D des 7 armes** : `WeaponDetailPlan` couvre désormais aussi `Marksman` (0/6/12 pièces selon ECO/BALANCED/QUALITY) et `Revolver` (4/10/15) : renforts de crosse, plaque de chargeur, rail de ventilation, plaque de culasse, couronne de bouche, cache-poussière, panneaux de poignée, bandes de barillet, guidon, marteau et sous-canon. Les pièces restent petites, sans collision ni requête, avec le même cache LOD et le même plafond mobile que les 5 armes historiques. Preuves : `test_weapon_detail_plan.luau`, `check_weapon_presentation_contract.py`, compilation OK. Recette Roblox : inspecter Marksman et Revolver en ECO/BALANCED/QUALITY, vérifier l’absence de pièces qui flottent ou masquent le réticule.

- **Matériaux natifs des variantes VectorSMG, Marksman et Revolver** : `WeaponVariantFinish` distingue enfin les pièces polymère sombres (`Grip`, `Stock`, `CheekRest`, `EjectionPort`, `BoltInset`, `Flute` → `SmoothPlastic`) du métal (`Receiver`, `Barrel`, `Cylinder`, culasse…) au lieu d’appliquer `Metal` à tout le viewmodel procédural. Preuves : `test_weapon_variant_finish.luau`, `check_weapon_variant_finish_contract.py`, `check_weapon_presentation_contract.py`, compilation OK. Recette Roblox : comparer VectorSMG, Marksman et Revolver aux 5 armes classiques en jeu, vérifier que les poignées/crosses ne brillent plus comme du métal et qu’aucun contrat de finition cosmétique n’est cassé.

- **Détails 3D de VectorSMG** : `WeaponDetailPlan` couvre les **8 armes** avec un plan tiercé pour VectorSMG (0/6/12 pièces ECO/BALANCED/QUALITY : incrustations de boîtier, attaches de garde-main, talon de crosse, nervure de poignée avant, renforts de crosse, rail supérieur, plaque de chargeur, collier de canon, pont de mire). Preuves : `test_weapon_detail_plan.luau`, `check_weapon_presentation_contract.py`, compilation OK. Recette Roblox : inspecter VectorSMG dans les trois presets et vérifier l’absence de pièce flottante ou masquant le réticule.

- **Ambiance lumineuse par arène** : `ArenaMoodPolicy` ajoute cinq profils bornés (YARD neutre, SORTING frais, FOUNDRY chaud/poussiéreux, SKY clair, DOCK brumeux) appliqués en exposition, saturation, densité et brume par `EnvironmentLighting` par-dessus le preset graphique. Preuves : `test_arena_mood_policy.luau`, `check_arena_mood_contract.py`, `check_visual_identity.py`, `check_render_pipeline_contract.py`, compilation OK. Recette Roblox : comparer les 5 arènes en ECO/BALANCED/QUALITY et vérifier qu’aucune ne devient sombre ou illisible.

- **Carte de finisher et mouvement réduit** : `FinisherCardMotionPolicy` planifie l’entrée de la carte (0,25 s, montée 0,02, maintien 2,4 s) et un mode mouvement réduit immédiat (0,01 s, sans glissement, maintien 2 s), respecté par `FinisherCard` via `GuiService.ReducedMotionEnabled` avec repli sûr si la propriété est indisponible. Preuves : `test_finisher_card_motion.luau`, `check_finisher_card_motion_contract.py`, compilation OK. Recette Roblox : gagner une manche avec un finisher équipé, activer puis désactiver « Réduire les animations » dans les paramètres, vérifier l’entrée et la disparition de la carte.

- **Poussière de pas, glissade et atterrissage** : `FootstepDustPolicy` fixe les budgets 0/2/3/4/6 et les surfaces meubles (`STONE`, `EARTH`) ; `FootstepDust.luau` ne manipule qu'un pool de 8 `Part` locales non physiques, sans requête, ombre, lumière, `Tween`, `Debris` ni réseau, et aucune part n'est créée en ECO. Le cadencement est emprunté à `MovementAudio` (`contactListener`) et avancé par le pas caméra existant, sans boucle supplémentaire. Preuves : `test_footstep_dust_policy.luau`, `check_footstep_dust_contract.py`, compilation OK. Recette Roblox : comparer les trois presets en marche, sprint, glissade et atterrissage, vérifier l'absence de poussière en ECO et la discrétion autour du réticule.

- **Retour haptique manette** : `ControllerHapticsPolicy` (pur, testé) borne sept événements (tir, tir lourd, touche, tir à la tête, élimination, dégâts subis, rechargement) sous 0,75 d'amplitude et 0,18 s. `ControllerHaptics.luau` ne pilote `HapticService` que sur la manette réellement utilisée, avec coupure au mouvement réduit, au menu Roblox/système, à la mort et en fin de manche ; les touches ne vibrent que sur confirmation serveur, le rechargement une seule fois, les dégâts via l'attribut `IronYardLastHitTime`. Aucun remote ni fichier serveur touché. Preuves : `test_controller_haptics_policy.luau`, `check_controller_haptics_contract.py`, compilation OK. Recette Roblox : manette Bluetooth PC/Android, tir unique et rafale, touche confirmée, dégâts, rechargement et bascule mouvement réduit.

- **Kill feed recyclé** : `KillFeedRowPool` (pur, testé) borne une liste libre de 8 emplacements ; `KillFeed.client.luau` crée une seule fois ses 2/4 lignes complètes et leurs `Tween` de fondu, puis chaque élimination réécrit textes, couleurs et transparences et rejoue les tweens existants : aucune `Instance` créée ou détruite, aucun `Tween` créé par élimination. La plus ancienne ligne est recyclée quand toutes sont affichées, avec un jeton par ligne contre les fondus en attente. Simulation : 10 000 éliminations → 4 emplacements alloués. Preuves : `test_kill_feed_row_pool.luau`, `check_killfeed_contract.py`, `test_kill_feed_policy.luau`. Recette Roblox : éliminations rapides en FFA à quatre bots, ordre, badge headshot, limite 2/4 lignes et absence de ligne fantôme après réapparition.

- **Particules ambiantes par arène** : `ArenaAmbiencePolicy` fixe cinq identités (poussière YARD/SORTING, braises FOUNDRY, brume SKY, embruns DOCK) avec budgets 0/3/4/5/8 selon preset et mobile ; `ArenaAmbience.client.luau` n'entretient un pool de 10 parts maximum et une boucle 30 Hz que tant qu'une particule est visible, sans collision, requête, ombre, lumière, `Tween`, `Debris`, rayon ni réseau. En ECO aucun budget n'est alloué. Preuves : `test_arena_ambience_policy.luau`, `check_arena_ambience_contract.py`, `check_parity_contract.py`. Recette Roblox : comparer les cinq arènes en ECO/BALANCED/QUALITY, vérifier l'absence de particules en ECO, la discrétion autour du réticule et la tenue du P95.

- **Vote majoritaire pour le mode public** : un seul humain éligible change toujours le mode immédiatement (comportement solo inchangé) ; dès deux humains, `ModeRequestPolicy` exige une majorité stricte (2/2 à deux, 2/3 à trois, 3/4 à quatre) dans une fenêtre fixe de 45 s. Un votant parti, un vote expiré ou un vote répété n'est jamais compté deux fois, et la fenêtre n'est pas prolongée par un second vote. Le serveur publie `IronYardModeVote` (« GUN GAME 1/2 ») affiché dans le pied de la base du hub, et efface le vote en attente au passage en LIVE. Preuves : `test_mode_request_policy.luau` (4 000 requêtes simulées), `check_mode_request_contract.py`, `test_duel_network.py`, `check_solo_contract.py`, compilation OK. Recette Roblox : à deux joueurs, demander GUN GAME depuis la base, vérifier `GUN GAME 1/2` puis l'accord du second joueur ; vérifier aussi le changement immédiat en solo.

- **Budget par image (ombres, viewmodel, pas caméra)** : `ContactShadowPolicy.order` trie les candidats sur une distance au carré calculée une seule fois (plus de `Workspace.CurrentCamera` dans le comparateur) et `ContactShadow` réutilise liste, `seen` et tables d'entrée : le rafraîchissement 10 Hz n'alloue plus de table. `init.client.luau` ne lit les parties du personnage qu'une fois par image dans `IronYardClientCameraFeel` et `WeaponVisuals:_render` utilise le service `Players` mis en cache. Preuves : `test_contact_shadow_policy.luau` (tri, égalités, entrées invalides), `check_render_pipeline_contract.py`, `check_frame_budget_contract.py`. Aucun gain de FPS n'est avancé sans mesure Roblox.

- **Tir réactif, signatures de traceurs et budget par tir** : `ShotBufferPolicy` (pur, testé) mémorise une seule pression d'arme semi-automatique pendant le cooldown local restant (fenêtre 0,18 s, tolérance de réveil 0,08 s) et l'annule au changement d'arme, au rechargement, au menu, à la perte de focus ou à la mort ; les armes automatiques gardent leur boucle de maintien et le serveur garde toute l'autorité de cadence, munitions et dégâts. `CombatVfxProfile.tracerStyle` donne à chaque arme une largeur, une longueur, une opacité, une durée et une teinte de traceur bornées (Sniper long et clair, Shotgun large et doux, VectorSMG fin et rapide) dans le même pool `TransientFxPool`. `init.client.luau` et `WeaponVisuals.luau` réutilisent leurs `RaycastParams` et tables de filtre persistants pour la prédiction locale, les sondes de wallrun/mantle et l'occlusion audio des tirs distants, sans allocation par tir ni par sonde. Preuves : `test_shot_buffer_policy.luau`, `test_combat_vfx_profile.luau`, `check_shot_feel_contract.py`, compilation Luau complète et build Rojo. Recette Roblox : cliquer juste avant la fin du cooldown d'un pistolet, fusil à pompe, sniper et revolver pour vérifier le tir tamponné ; comparer les traceurs des huit armes à 20, 50 et 100 studs ; vérifier l'absence de double tir et le P95 en combat. Aucune mesure en moteur n'est avancée.

- **Confort de combat, cache de personnage et audio local poolé** : `AutoReloadPolicy` (pur, testé) déclenche une seule demande de rechargement après un chargeur vide confirmé par le serveur, sans nouvelle touche et sans jamais contourner la validation serveur ; le serveur reste autoritaire sur les munitions et le délai. `CharacterPartCache` (pur, testé) mémorise `Humanoid`/`HumanoidRootPart` pour `init.client.luau` et `WeaponVisuals:_render`, ce qui supprime les recherches répétées par image tant que le personnage ne change pas. `WeaponAudioPolicy.claimLocalVoice` borne huit voix locales réutilisables : `WeaponVisuals:_playLocalFireSound` ne crée plus de `Part`, de `Sound` ni de `Debris` par balle (les tirs distants gardent leur budget et leur rampe d'occlusion existants). `MuzzleSmokePolicy` ajoute une volée de fumée discrète poolée dans `TransientFxPool` après les tirs locaux sur bureau BALANCED/QUALITY (jamais en ECO ni sur tactile), avec cadence 0,32 s / 0,20 s et aucun nouvel asset ni réseau. Preuves : `test_auto_reload_policy.luau`, `test_character_part_cache.luau`, `test_weapon_audio_voice_pool.luau`, `test_muzzle_smoke_policy.luau`, `check_combat_comfort_contract.py`, `check_frame_budget_contract.py`, compilation et build Rojo. Recette Roblox : finir un chargeur et vérifier le rechargement automatique, comparer la fumée de bouche sur les huit armes en BALANCED/QUALITY, confirmer l'absence de fumée en ECO/tactile et la stabilité audio/P95 pendant une rafale.

## Preuves locales par pilier (23 décembre 2026)

| Pilier | État local | Preuves | Reste à valider en Roblox |
| --- | --- | --- | --- |
| 1. Gameplay | Serveur autoritaire, TTK/armes/ADS testés, aucun tir client accepté | `test_ttk_model`, `test_weapon_cadence`, `check_weapon_contract`, `check_remote_rate_contract` | Ressenti recul/ADS, hit registration, latence Android/PC |
| 2. Contenu | FFA + Gun Game complets (règles, HUD, résultats, récompenses), duels 1v1/2v2 et classé intacts, 8 armes et 5 arènes distinctes | `test_mode_catalog`, `test_gun_game`, `test_content_catalog`, `test_duel_network.py`, `test_league`, `test_leaderboard_policy` | Transferts 2v2/classé multi-clients, audio et visuel des arènes |
| 3. Progression | Boucle SCRAP → contrats → boutique/caisses → cosmétiques → passe, solde et contrats prêts visibles | `test_profile_ledger`, `test_shop`, `test_cases`, `test_contracts`, `test_season_pass`, `test_scrap_rewards`, `test_operator_hub.py` | DataStore réel, reconnexion, équilibrage sur plusieurs sessions |
| 4. Présentation | Hub simulé sur accueil, base, boutique, collection, contrats, caisses, classement, retour et raccourcis B/X ; onboarding nouveau joueur ; textes FR/EN ; mise à l'échelle HUD pure testée sur 7 largeurs et 5 viewports | `test_operator_hub.py`, `test_hud_layout.luau`, `check_match_language.py`, `check_mobile_hud_contract.py`, `check_visual_identity.py` | Lisibilité perçue 1080p/mobile, navigation manette en moteur, rendu ViewportFrame |
| 5. Robustesse | Rejeu idempotent, RemoteGuard, reprise DataStore 3 tentatives, retour FFA après duel | `test_profile_ledger`, `test_progression_recovery`, `test_duel_network.py`, `check_profile_contract.py`, `check_scoreboard_contract.py` | Coupures DataStore réelles, déconnexions en manche |
| 6. Performance | Budgets et politiques pures vérifiés, aucune boucle ajoutée par les cosmétiques/le hub | `test_client_frame_window`, `test_transient_fx_pool`, `test_perf_capture.py` | Mesures P95/P99 sur GTX 1650 et Galaxy A52 |

## Recette Roblox (non exécutée dans l'environnement de développement)

À valider sur un vrai serveur Roblox, avec accès API DataStore activé :

1. **Profil** : jouer une manche FFA, vérifier `IronYardScrap` qui augmente, acheter un wrap dans la boutique, l'équiper, le voir sur le viewmodel ; relancer le client et vérifier que SCRAP et cosmétiques sont conservés.
2. **Caisses** : ouvrir `MENU → BASE → CAISSES`, ouvrir les deux caisses, vérifier le nom du dernier objet, le tirage serveur et le remboursement en cas de doublon.
3. **Contrats et passe** : jouer une manche avec au moins 2 joueurs, vérifier la progression `IronYardMission_*`, réclamer un contrat, réclamer un palier de passe.
4. **Gun Game** : 2 joueurs minimum dans une manche publique, choisir « NEXT MODE · GUN GAME » au hub, vérifier l'arme imposée à chaque élimination, le HUD `STAGE x/7`, l'écran de résultats avec palier et la victoire au couteau. Vérifier aussi que la réverbération change entre deux arènes (écoute casque).
5. **Classé** : activer `workspace:SetAttribute("IronYardRankedEnabled", true)` uniquement en environnement de test multi-clients, jouer un duel classé, vérifier `IronYardLeaderboard` et `IronYardScrap`/titres.
6. **Performance / mobile** : P95 cible 16,7 ms sur PC (GTX 1650) et 33,3 ms sur Galaxy A52 ; vérifier que le hub et les cosmétiques n'ajoutent pas de chute de FPS.
7. **Boucle visible** : après une manche, vérifier sur l'écran de résultats `+X SCRAP` et le solde ; ouvrir le hub et vérifier le solde et le compteur de contrats prêts ; acheter un wrap en boutique, vérifier le nuancier et l'aperçu 3D après équipement ; en collection, changer de slot et vérifier le texte français des contrats.
8. **Reprise DataStore** : couper temporairement l'accès API ou simuler un échec `GetAsync` ; vérifier le statut REESSAI puis le retour EN LIGNE sans perte de SCRAP.

## Différé (hors périmètre de cette passe)

- TDM et formats 3v3 à 5v5.
- Emotes et animations de finisher en 3D.
- Monétisation réelle (Robux, passes, produits).
- Matchmaking inter-serveurs et téléportation entre serveurs dédiés.
