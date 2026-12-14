# IRON YARD — Feuille de route V3 : finition production sans test Android immédiat

**Date de référence : 14 novembre 2026**  
**Dépôt :** `dbrckk/Roblox-shooter` · **branche :** `main` · **base d'audit initiale :** `ca97f32e3bf86874351bc0232ac6d14f15f46b4e` · **mise à jour de l'état public :** `49bfaf7856a663a4feda51c71db38617f4d65671`  
**Expérience Roblox :** IRON YARD publique, **version interne v66 confirmée** par [Actions #43619963067](https://github.com/dbrckk/Roblox-shooter/actions/runs/43619963067) ; **version de place Roblox 62**, source `49bfaf7856`.  
**Preuves utilisateur :** deux captures Android du 13 novembre 2026 ont déclenché l'audit HUD/visuels ; **aucune capture post-v66 ni relevé PERF/FPS ne confirme encore l'ensemble du gameplay et la qualité visuelle en conditions réelles**. Les validations Roblox en moteur restent ouvertes.

> **V3 est la liste active des priorités.** [V2](ROADMAP_V2_PUBLIC.md) et [l'audit du 8 novembre](AUDIT_GLOBAL_2026-11-08.md) sont des références historiques utiles, mais plusieurs de leurs statuts sont périmés. [L'historique technique](ROADMAP.md) n'est pas le backlog actif. Aucun « fait », « FPS améliorés » ou « assets PBR visibles » ne peut être inféré d'un simple build vert.

Le bilan de la version publique 97 du 18 novembre et l’ordre des prochains lots s’appuient sur le retour tactile et sur la CI du build publié. Les actualisations ci-dessous conservent l’état des versions précédentes. [Validation et ordre de travail](PROMPT_AMELIORATION_RIVALS.md#validation-de-la-version-97-et-prochains-lots)

### Actualisation — PUBLIC v64 à v66 : continuité des manches, IA et morts (14 novembre 2026)

- **v64 :** [PR #105](https://github.com/dbrckk/Roblox-shooter/pull/105) protège la boucle unique de MatchService contre une exception Roblox. Après trois échecs successifs, elle libère les racines de préparation de duel et revient à WAITING, sans attribuer de victoire fictive. Publication [#43570550592](https://github.com/dbrckk/Roblox-shooter/actions/runs/43570550592), place 60.
- **v65 :** [PR #107](https://github.com/dbrckk/Roblox-shooter/pull/107) isole les erreurs par bot dans les tâches d'apparition, de combat et de pose ; un bot qui échoue trois fois est retiré, puis sa recréation physique est retentée après cinq secondes. Publication [#43571293139](https://github.com/dbrckk/Roblox-shooter/actions/runs/43571293139), place 61.
- **v66 :** [PR #109](https://github.com/dbrckk/Roblox-shooter/pull/109) planifie avant les opérations à risque le nettoyage normal 2,5 s d'un bot mort, de sorte qu'une erreur d'animation/navigation ne puisse pas bloquer indéfiniment un slot de combat. Le nettoyage différé ne détruit jamais un autre bot grâce au contrôle d'identité. Critères : [BOT_DEATH_CLEANUP_PRODUCTION_2026-11-14.md](BOT_DEATH_CLEANUP_PRODUCTION_2026-11-14.md). Publication **réussie** [#43619963067](https://github.com/dbrckk/Roblox-shooter/actions/runs/43619963067), place 62, source `49bfaf7856a663a4feda51c71db38617f4d65671`.
- **À valider en moteur (non prouvé par CI) :** une FFA complète et son podium, l'enchaînement des manches, deux joueurs prêts pour un duel et leurs réapparitions, les quatre bots qui meurent et reviennent en FFA, absence de bots dans un duel actif, tirs à travers les cadavres, FPS/P95 Android et aspect PBR. Les tests GitHub/Rojo sécurisent le code, **pas** les événements réels Humanoid et GPU.

### Actualisation — PUBLIC v63 : réapparitions sûres en conditions de saturation (13 novembre 2026)

- **Correctif fonctionnel :** [PR #102](https://github.com/dbrckk/Roblox-shooter/pull/102) supprime la branche dangereuse qui téléportait un combattant sur un pad pourtant physiquement bloqué. Une grille intérieure bornée à 49 cases réelles est vérifiée via les collisions Roblox. Sans position sûre, pas de téléportation forcée ni de `CFrame.new(nil)`.
- **Parties préservées :** les joueurs reçoivent deux tentatives de placement supplémentaires sur le même personnage réel, sans toucher aux personnages remplacés ni aux duels ; les bots échouant à naître réessaient via la réconciliation, et ceux déjà présents ne provoquent pas de crash au reset. Le 1v1 utilise toujours ses propres pads opposés et validés.
- **Preuve de livraison :** [workflow #43517233138](https://github.com/dbrckk/Roblox-shooter/actions/runs/43517233138), Roblox a confirmé **place version 59**, source `6a9c4c42bed7a27f26a5fbb819ecb816c640cb18` ; build Luau/Rojo vert, cible PUBLIC et propriétaire vérifiés.
- **QA bloquante avant certification « jeu entièrement fonctionnel » :** effectuer une manche FFA complète, une transition 1v1, plusieurs morts/réapparitions et mesure FPS/P95 sur une session publique réelle. Aucune CI ne peut remplacer le moteur Roblox. Critères dans [PRODUCTION_SAFE_SPAWNS_2026-11-13.md](PRODUCTION_SAFE_SPAWNS_2026-11-13.md).

### Actualisation — PUBLIC v62 : toit 3D PBR et diagnostic propriétaire (13 novembre 2026)

- **Toit PBR :** [PR #99](https://github.com/dbrckk/Roblox-shooter/pull/99) ajoute le matériau original déjà approuvé `warehouse_steel` sur les deux grandes plaques de toiture sans collision, raycast ni nouvelles textures. L'architecture et les vitres restent inchangées ; ECO conserve `Enum.Material.Metal`.
- **État d'activation mesurable :** le panneau propriétaire PERF affiche désormais `freight_steel`, `warehouse_steel`, `yard_asphalt` et `Roof: N/M`, chacun comptant les applications locales par rapport aux surfaces actuellement streamées. Voir [WORLD_PBR_ROOF_ANDROID_QA_2026-11-13.md](WORLD_PBR_ROOF_ANDROID_QA_2026-11-13.md).
- **Publication confirmée :** [workflow #43515519494](https://github.com/dbrckk/Roblox-shooter/actions/runs/43515519494), **version de place Roblox 58**, source `784b55bb430c2894b711380d38005d2b10080098`. Destination PUBLIC et propriétaire vérifiés, pas de nouvelle importation d'assets.
- **QA encore obligatoire :** comparaison des surfaces ECO/BALANCED/QUALITY, FPS/P95, statut exact PBR des 5 armes et des 4 palettes VANGUARD sur appareil Android ; un compteur d'assignation n'atteste pas que la texture est visuellement correcte.

### Actualisation — PUBLIC v61 : fiabilisation et silhouette VANGUARD sur Android (13 novembre 2026)

- **Import du kit VANGUARD :** [PR #95](https://github.com/dbrckk/Roblox-shooter/pull/95) retente un échec intermittent d'`InsertService:LoadAsset` au plus deux fois par ID autorisé, sans jamais contourner les validations des MeshParts ou télécharger des IDs non approuvés.
- **Défaut de visibilité distant :** [PR #96](https://github.com/dbrckk/Roblox-shooter/pull/96) élimine la supposition incorrecte « première primitive du GLB = silhouette principale ». Elle retient la primitive au plus grand volume de boîte englobante, marque l'unique Core sur la copie assainie et conserve le premier élément seulement comme fallback manuel. Détails et risques : [VANGUARD_MOBILE_CORE_VISIBILITY_2026-11-13.md](VANGUARD_MOBILE_CORE_VISIBILITY_2026-11-13.md).
- **Publication vérifiée :** [Actions #43513947947](https://github.com/dbrckk/Roblox-shooter/actions/runs/43513947947) a accepté **Roblox place version 57** ; source exacte `c0d3b224e845486e40173f163679afe588820f45`, expérience PUBLIC et propriétaire revérifiés. Toutes les CI Luau/Rojo ont réussi.
- **Risques toujours ouverts :** savoir si les modèles VANGUARD et les armes PBR se chargent effectivement sur Android ; mesurer la silhouette aux différentes distances, les profils ECO/QUALITY et FPS/P95, observer les statuts dans PERF. Le correctif du choix Core est vérifié dans le code et les régressions, **pas visuellement dans Roblox**.

### Actualisation — PUBLIC v60 : corrections Android et livraison des armes PBR (13 novembre 2026)

- **Captures Android reçues :** disproportion des textes des touches, nom d'arme envahissant, étiquettes IA visibles derrière des surfaces opaques, rendu de l'AR-24 encore géométrique. Audit et priorités dans [AUDIT_ANDROID_VISUAL_2026-11-13.md](AUDIT_ANDROID_VISUAL_2026-11-13.md).
- **Correctifs intégrés :** [PR #91](https://github.com/dbrckk/Roblox-shooter/pull/91) limite l'agrandissement du texte sans toucher aux rectangles d'interaction, compacte le libellé et supprime `AlwaysOnTop` sur les marqueurs IA.
- **Chargement d'assets durci :** [PR #92](https://github.com/dbrckk/Roblox-shooter/pull/92) ajoute jusqu'à deux reprises d'un téléchargement Roblox défaillant, sans contourner la validation des modèles, plus les statuts par arme dans le panneau privé défilable [PBR_DELIVERY_ANDROID_2026-11-13.md](PBR_DELIVERY_ANDROID_2026-11-13.md).
- **Preuve publique :** CI principale et [publication #43474268716](https://github.com/dbrckk/Roblox-shooter/actions/runs/43474268716) vertes ; Roblox a confirmé **version de place 56**, source `e6b420b679bf8a8178bee5b2d125f86793c3b0eb`. Le déclencheur ne publie qu'après nouveau marqueur d'autorisation.
- **Reste ouvert (priorité P0/P1) :** obtenir en jeu les cinq statuts `READY` ou leurs causes d'échec, observer `IronYardPerfWeaponSource=PBR` pour chaque arme, les quatre palettes VANGUARD, l'occlusion et les caractères de touches sur Android. Mesurer FPS/P95 et vérifier textures sol/toiture avant retouche globale. **Ne pas déclarer l'apparence corrigée sur la seule CI.**

### Actualisation — PUBLIC v59 : sécurité de la synchronisation PBR (13 novembre 2026)

- **v58 livrée :** [PR #85](https://github.com/dbrckk/Roblox-shooter/pull/85) rétablit explicitement `BasePart.MaterialVariant` côté client, car cette propriété n'est pas répliquée. Les tags proviennent des surfaces serveur propriétaires autorisées et le profil ECO supprime localement les variantes IRON YARD approuvées ; [publication publique #43444851101](https://github.com/dbrckk/Roblox-shooter/actions/runs/43444851101), place Roblox **54**, source `05da755`.
- **v59 livrée :** [PR #88](https://github.com/dbrckk/Roblox-shooter/pull/88) retire les anciens matériaux PBR quand la clé, le tag ou l'`Enum.Material` ne correspondent plus, y compris après streaming. La règle partagée n'autorise la suppression que des **trois noms exacts** de variantes du jeu, pas des autres matériaux.
- **Validation :** régressions Luau et CI réussies, [publication publique #43449396469](https://github.com/dbrckk/Roblox-shooter/actions/runs/43449396469) confirmée : place Roblox **55**, source `bc58f543a7c80651497de5ba60f6796f84315da9`. Aucun nouvel ID Roblox ni modification de gameplay.
- **Risques ouverts :** vérifier directement le rendu et la cadence d'images Android, bascules ECO/BALANCED/QUALITY, affichage PERF `PBR local: N/M`, chargement progressif, continuité du wallrun/mantle et comportement sans assets. Des compteurs de matériaux ne prouvent pas que les textures s'affichent ou que les FPS restent stables.

### Actualisation — PUBLIC v57 et textures PBR propriétaires du décor (13 novembre 2026)

- **26 IDs originaux consignés :** 10 modèles d'armes, 4 modèles VANGUARD et 12 Images (3 matériaux × 4 cartes). Le premier upload a approuvé les 12 images ([Actions #43412637168](https://github.com/dbrckk/Roblox-shooter/actions/runs/43412637168)) ; le commit a échoué à cause du parseur de tableaux Lua multiligne.
- **Reprise sans doublon :** le parseur corrigé [PR #80](https://github.com/dbrckk/Roblox-shooter/pull/80) accepte les quatre cartes de chaque matériau et rejette les données manquantes/dupliquées. Le [workflow #43414519380](https://github.com/dbrckk/Roblox-shooter/actions/runs/43414519380) a revérifié les douze IDs et les a inscrits avec la matrice, sans nouvel upload.
- **Publication publique v57 :** [PR #82](https://github.com/dbrckk/Roblox-shooter/pull/82) et [publication #43415071087](https://github.com/dbrckk/Roblox-shooter/actions/runs/43415071087) réussies. Roblox a confirmé la version de place **53**, source `cf7b334`. Aucun changement des hitboxes, collisions ou règles de combat.
- **Dernière validation manquante :** capture de rendu réel des trois matériaux, statut `IronYardWorldPbrStatus`, coût mémoire GPU, FPS/P95 sur Android et confirmation du repli natif. Le statut READY_OFFLINE ne prouve pas l'apparence dans Roblox.

### Actualisation — PUBLIC v56, quatre modèles VANGUARD importés (13 novembre 2026)

- **Upload propriétaire réel confirmé :** [Actions #43397175811](https://github.com/dbrckk/Roblox-shooter/actions/runs/43397175811) a créé et vérifié les quatre IDs VANGUARD, conservés dans `VanguardAssetIds.luau` (olive/sand/slate/rust). Les dix IDs d’armes restent non nuls. Les **douze** IDs d’images PBR du monde sont encore **zéro** ; matériaux Roblox natifs maintenus.
- **Performance mobile préparée :** [PR #74](https://github.com/dbrckk/Roblox-shooter/pull/74) marque la première primitive de chaque pièce du bot comme `Core` et les autres comme `Detail`. Les clients peuvent réduire les détails à distance sans modifier les hitboxes ni le combat. Aucun gain de FPS n’est encore quantifié.
- **Validation runtime rendue possible :** [PR #75](https://github.com/dbrckk/Roblox-shooter/pull/75) enrichit le panneau propriétaire `PERF` avec statut des templates, proportion de bots `PBR_MESH`, nombre de primitives et état PBR du décor. Ces compteurs ne remplacent ni rendu capturé ni test Android.
- **Preuve de publication :** CI du commit d’autorisation `2cbf077` [Actions #43399263509](https://github.com/dbrckk/Roblox-shooter/actions/runs/43399263509) réussie ; [publication publique #43399328281](https://github.com/dbrckk/Roblox-shooter/actions/runs/43399328281) réussie, destination propriétaire vérifiée, **version Roblox 52**.
- **Prochaine porte de sortie :** constater `IronYardPbrStatus=READY` et des bots `PBR_MESH` en partie réelle, mesurer FPS/P95 Android avant/après, vérifier le cadrage et les textures. Une CI verte n’est pas une preuve visuelle.

### Actualisation — PUBLIC v55, sécurité des mouvements différés (12 novembre 2026)

- **Correction A3 livrée et publique.** La [PR #66](https://github.com/dbrckk/Roblox-shooter/pull/66) empêche le callback différé d'escalade `Mantle` (`task.delay(0.14)`) de déplacer un combattant après un changement de phase ou d'époque, un ancrage de départ 1v1, un respawn ou un reset de mouvement. Un mantle n'est initié qu'en `LIVE` sur une racine non ancrée. Détails : [MANTLE_PHASE_SAFETY.md](MANTLE_PHASE_SAFETY.md).
- **Preuves CI :** branche et PR vertes, `main` [#43316231500](https://github.com/dbrckk/Roblox-shooter/actions/runs/43316231500) vert, commit de publication `7499f0e` [#43316318361](https://github.com/dbrckk/Roblox-shooter/actions/runs/43316318361) vert. Workflow officiel de [publication publique v55 #43316384420](https://github.com/dbrckk/Roblox-shooter/actions/runs/43316384420) entièrement réussi, contrôles du propriétaire et de la place compris.
- **Limites maintenues :** aucune mesure de FPS Android ni session Roblox 1v1 avec deux clients observée. La correction a une preuve de logique et de câblage, pas une preuve moteur. A3 reste ouvert pour l'audit restant des événements serveur et les validations réseau.

### Actualisation — publication v54 (12 novembre 2026)

- Le correctif [PR #57](https://github.com/dbrckk/Roblox-shooter/pull/57) est fusionné : les six paires de réapparition du duel tournent tous les deux bouts et les côtés sont inversés. La recherche cyclique d'une paire entièrement dégagée maintient la règle de placement atomique existante.
- Les tests Luau ont couvert 49 152 sélections pour 4 096 masques d'obstacles et 12 manches, ainsi que les vérifications de personnages d'origine. CI branche, PR et `main` réussies ; **publication publique v54 confirmée** par [Actions #43227082815](https://github.com/dbrckk/Roblox-shooter/actions/runs/43227082815).
- **A1 reste partiellement ouvert** : aucune validation de duel réelle en Studio et des transitions FFA/1v1 sous réseau perturbé. La progression et les FPS Android réels restent non prouvés. Aucun nouveau modèle VANGUARD/texture PBR n'a été importé par cette version.

### Actualisation — A1 (matrice des transitions), 12 novembre 2026

- **A1 — matrice livrée.** [docs/MATCH_TRANSITIONS.md](MATCH_TRANSITIONS.md) fixe les **6 phases**, **14 arêtes légales**, les événements réellement possibles et les **11 cas** exigés par A1. `scripts/test_match_transitions.luau` les exécute ; `scripts/check_match_transition_contract.py` refuse toute phase, durée ou règle qui divergerait de `MatchService`. **Aucun défaut de transition n'a été démontré : aucun comportement de manche n'a été modifié.**
- **Verrou testé par mutation** : une durée de phase modifiée fait échouer `check_match_transition_contract`, et une cible émise sans arête déclarée dans `startLiveDuelBout` casse le contrat d'arêtes. Fichier restauré, `git diff` vide sur `MatchService`.
- **A1 reste ouvert** pour ce qui n'est pas automatisable : deux clients Roblox réels, abandons, tiers entrant, respawn pendant `DUEL_PREP`, réseau perturbé.

## 1. Cible produit, périmètre et principes

**But :** une expérience FPS publique industrielle, agréable et compréhensible, dont le combat et la progression sont fiables, avec des modèles 3D PBR réellement déployés lorsque les autorisations Roblox le permettent. Qualité perçue proche des bons FPS Roblox, mais design, code, audio et assets originaux.

Ordre de décision : **fiabilité > fonctionnement réel > sécurité > architecture > performances > interface/visuels > fonctionnalités secondaires**. Le FFA existant reste le mode principal. Finir et fiabiliser le **1v1 déjà développé** avant toute extension en 2v2/5v5. Aucune nouvelle arme, carte ou monnaie avant clôture des risques P0. Pas de copie de jeu propriétaire, d'avantage pay-to-win, de service payant obligatoire ni d'expérience Roblox privée parallèle.

Toute tâche porte un propriétaire logique (« code client », « code serveur », « pipeline d'assets »), une modification limitée, ses tests et une preuve de sortie. Une tâche nécessitant Roblox ou un téléphone n'est **pas** réputée accomplie avec seulement une compilation Luau.

## 2. État vérifié dans le dépôt (13 novembre)

| Composant | Réalité vérifiée | Dette ou preuve manquante |
|---|---|---|
| Publication | L'expérience **publique** IRON YARD est publiée en **v59** ; la place Roblox a confirmé sa **version 55** | Une publication réussie ne prouve ni le rendu PBR, ni le gameplay moteur, ni les FPS Android |
| Base de jeu | FFA, 5 armes, munitions et dégâts côté serveur, HUD tactile, progression, bots et déplacements présents | Temps jusqu'au premier engagement, ressenti des tirs, latence et ergonomie physique non mesurés |
| Duel 1v1 | **Déjà présent**, pas « à développer de zéro » : `MatchService`, `DuelRules`, `DuelCombatState`, `DuelSpawnPlan`, tests duels en CI | Enchaînements d'abandons, respawns, changements de personnages, état réseau et équité à éprouver dans Roblox |
| Armes PBR | `WeaponAssetIds.luau` contient **10 IDs non nuls**, 5 armes × LOD0/LOD1 ; politique de validation, cache de viewmodel, ADS et rechargements PBR implémentés | Contrôler résolution réelle de chaque asset, cadrage mobile, textures, animations et pertes au streaming |
| Opérateurs PBR | **4 IDs propriétaires approuvés** dans `VanguardAssetIds.luau` ; runtime multi-matériaux sécurisé, LOD mobile et instrumentation `PERF` inclus dans les versions publiques v56/v57 | Vérifier `READY` et bots `PBR_MESH` dans Roblox, silhouette, textures et performances Android |
| Décors PBR | `WorldPbrAssetIds.luau` contient **12 IDs propriétaires approuvés** ; génération, reprise et registre atomique validés ; code publié en v57 | Contrôle du rendu réel, du streaming et des performances GPU sur Android encore nécessaire |
| Performance | Pool VFX borné, LOD des primitives VANGUARD, mesures privées FPS/P95/P99, charge IA, statut PBR des bots et coût CPU du viewmodel disponibles | **Aucune mesure Android représentative** disponible pour attribuer un gain précis |
| Progression | `ProgressionLedger` et `ProgressionService` avec `UpdateAsync`, verrou, autosave, retry et états visibles ; tests calculatoires | Sauvegarde, reconnexion et résilience DataStore **sur serveurs Roblox réels** non prouvées |
| Sécurité | `RemoteGuard`, validation serveur, quotas, génération de chemins IA bornée et refus des anciennes réponses | Audit croisé des changements de manche, spam, sortie de joueur et latence ; épreuve réseau réelle différée |
| Documentation | V2 et README mélangent anciennes limitations et avancées réelles | V3 est la source de décision ; maintenir les statuts synchronisés |

**Clarification importante :** la politique `BotPathBudget` retient désormais ses slots tant que les `ComputeAsync` moteur ne se sont pas réellement achevés. Ne pas réintroduire la libération artificielle des slots à l'expiration d'un simple timeout.

## 3. Plan d'exécution : tâches réalisables sans téléphone

L'ordre ci-dessous est strict **par lots terminés**. On ne lance pas trois grandes refontes simultanément ; chaque PR conserve un comportement existant, ajoute ses tests et passe la CI avant de passer à la suivante.

### LOT A — Fiabilité FFA + 1v1 + session (P0)

**A1. Audit des transitions réelles de manche, priorité immédiate.**  
**Fichiers principaux :** `src/server/MatchService.luau`, `DuelCombatState.luau`, `src/shared/DuelRules.luau`, `DuelSpawnPlan.luau`, `RemoteGuard.luau`, `scripts/test_duel_*.luau`.

1. Établir une matrice complète des états **FFA → lobby → préparation duel → LIVE → pause → résultats → retour FFA** avec seuls événements réellement possibles dans les handlers serveur.
2. Couvrir en tests purs : joueur retiré avant départ, doublons `SetDuelReady`, départ simultané des deux participants, morts simultanées, défaite au temps, égalité, mort après changement de phase, respawn tardif, lobby avec troisième joueur, redémarrage de manche et nouvelle demande de duel.
3. Vérifier que les gagnants et les kills sont calculés par identifiant immuable et au maximum une fois ; que les remotes de tir ne peuvent jamais inscrire des dommages hors du mode admissible.
4. Corriger **uniquement les anomalies démontrées**, conserver la cadence et les règles actuelles des duels.

**Terminé quand :** suites Luau de transitions et contrats du vrai branchement serveur verts ; absence de chemins où une ancienne manche compte les dégâts/points de la suivante. **Reste à prouver en moteur :** deux personnages réels, physique, abandons réseau, transitions visibles.

**Statut 12 novembre 2026 :** matrice écrite ([MATCH_TRANSITIONS.md](MATCH_TRANSITIONS.md)), 11 cas exécutés et contrat de câblage vert. Aucune anomalie de transition démontrée, donc aucune règle de manche changée ; la preuve moteur reste la seule partie ouverte.

**A2. Progression DataStore et reprise.**  
**Fichiers :** `ProgressionService`, `ProgressionLedger`, `ProgressionHud`, `scripts/test_progression_ledger.luau`.

1. Simuler de façon déterministe les opérations asynchrones hors ordre, sauvegardes concurrentes, callbacks répétés, départ pendant `UpdateAsync`, expiration/reprise de bail et gain obtenu entre deux autosaves.
2. Vérifier la séparation stricte entre XP de session et XP réellement confirmé par DataStore, dans l'UI et sur les résultats.
3. Ne pas changer les clés `IronYard_Progression_v1`, schémas ni politiques de commit sans migration démontrablement sûre.
4. Documenter le mode dégradé : le joueur continue à jouer même si DataStore est indisponible, mais ne voit pas un succès de sauvegarde fictif.

**Terminé quand :** conservation exacte et non-duplication dans les tests ; aucune promesse de persistance réelle avant une reconnexion testée plus tard.

**A3. Robustesse des remotes et du cycle de vie serveur.**  
**Fichiers :** `RemoteGuard`, `WeaponService`, `MovementService`, `BotNavigation`, `BotService`.

1. Inventorier tous les événements actionnables par un client et leur validation de type, taille, cadence, état `LIVE`, identité du personnage et autorité.
2. Tester des rafales synthétiques, `NaN`/`inf`, ordres périmés, doublons, spawn/death en pleine animation, annulation du boost/wallrun ; **les ordres d'arrêt valides restent prioritaires**.
3. Tester le plafond **effectif** des `ComputeAsync` en vol et l'abandon sûr des réponses tardives ; conserver la capacité de combat utile lorsque la navigation est saturée.
4. Ne pas mettre d'outil offensif en contact avec un serveur hors périmètre autorisé.

**Terminé quand :** une erreur de client ou un spam n'altère ni les dégâts, ni la manche, ni les états de mouvement ; tests purs + contrat de raccordement serveur en CI. Les attaques réseau et les vrais raycasts restent à éprouver en moteur.

### LOT B — Qualité 3D réellement déployable (P1, sans produire de packs supplémentaires)

**B1. Terminer la chaîne d'assets existants avant d'en fabriquer d'autres.**

1. **Armes :** vérifier et inventorier les dix IDs déjà renseignés, la provenance propriétaire, les LOD, la complétude des MeshParts et SurfaceAppearance, les sockets FX, la correspondance des composants animés et le fallback procédural. Consolider les contrôles offline et détecter les trous **avant** publication.
2. **VANGUARD :** quatre IDs approuvés et consignés ; garder le fallback et vérifier `READY`, les bots `PBR_MESH`, l'apparence, les temps de chargement et le LOD sur appareil. Ne pas confondre upload et rendu validé.
3. **Matériaux du monde :** utiliser le workflow existant de douze PNG et le validateur des hashes, CRC, UV/normal/roughness/metalness ; préparer un chemin de reprise des uploads partiels. La commande d'upload réelle exige des permissions du créateur, et ne doit pas être lancée par simple push.
4. Préserver les collisions, raycasts, déplacements, couvertures et les matériaux Roblox natifs de repli. Ne jamais intégrer un modèle contenant des scripts tiers.
5. Produire une **matrice d'acceptation par asset** : source/ID/owner/LOD/canaux PBR/fallback/contrôle runtime manquant.

**Terminé quand :** la CI établit ce qui est prêt et ce qui reste `BLOCKED_ROBLOX_ASSET_APPROVAL` ; la livraison des assets réels dans le jeu reste non certifiée tant que l'upload et le rendu ne sont pas confirmés.

**B2. Amélioration visuelle à plus fort impact, sans explosion d'instances.**

- Priorité 1 : silhouettes des bots VANGUARD et armes en première personne ; posture, mouvement de rechargement, visée et lecture à distance.
- Priorité 2 : grandes masses entrepôt/conteneurs, panneaux métalliques et sol, sans modifier les colliders de gameplay.
- Priorité 3 : éclairage naturel industriel cohérent (pas de thème néon), contraste des cibles/chemins ; fallback ECO propre.
- Priorité 4 : impacts, douilles et effets déjà présents ; renforcer les détails seulement lorsqu'un scénario visuel les justifie.

**Terminé quand :** changements vérifiables sur les sources de géométrie, budgets d'instances bornés, sécurité des colliders prouvée, et captures/contrôles visuels **à réaliser plus tard** en moteur. Les contrôles de code ne valident pas une qualité AAA perçue.

### LOT C — Performance et UX démontrables sans mesure matérielle (P1/P2)

**C1. Réduire la dette d'exécution mesurable par le code.**

- Vérifier les coûts des boucles d'IA et d'affichage sous quatre bots : raycasts par décision, cadences, traitements redondants, `PathfindingService` véritablement en vol, files et abonnements.
- Auditer les cycles d'équipement PBR, streaming/LOD, nettoyage d'effets, réinitialisations de manche, reconnections et rotation de caméra ; rechercher fuites d'instances, doubles listeners, resets de pose et boucles après décès.
- Étendre les tests de stress **déterministes** (20 manches simulées, transitions graphiques ECO/BALANCED/QUALITY, changements d'arme, entrée/sortie, effets saturés), en mesurant **bornes d'allocations/compteurs simulés**, jamais des FPS fictifs.
- Identifier les assertions Python fondées sur des chaînes fragiles et remplacer progressivement leur partie critique par des tests de comportement avec le runtime Luau ; conserver une CI reproductible et Rojo compilable.
- Conserver le profiler privé (CPU arme, FPS et P95/P99, bots et VFX) **opt-in**. Ne pas l'activer sur tous les joueurs.

**Terminé quand :** chaque optimisation a un test de non-régression et une raison technique explicite. Aucune hausse de FPS revendiquée sans mesure réelle.

**C2. Première minute de jeu et clarté Android/PC.**

- Valider statiquement le parcours : rejoindre → comprendre les 15 éliminations → viser/tirer → recharger → mourir/réapparaître → résultat → progression ; vérifier le 1v1 sans masquer le FFA.
- Éliminer les contradictions ou doublons visibles dans briefing, HUD armes/santé, annonces de kill, notifications DataStore, carte de défaite et panneau de résultats.
- Tester géométriquement les contrôles sur petits écrans 16:9 et 20:9, écrans avec zones d'encoche, contrôles de tir/ADS/slide/reload/boost. Aucune aide réservée aux développeurs dans l'interface publique.
- Préserver une distinction honnête entre **bots** et **humains** ; pas de faux joueurs connectés.

**Terminé quand :** parcours logique, scénarios de transitions HUD et layout automatisés ; la maniabilité tactile réelle reste à valider plus tard.

**C3. Réalisme sonore et sensations, seulement sur preuves.**

- Auditer licences/attributions et spatialisation des cinq armes, recharge, impacts et environnement.
- Éliminer les sons génériques trompeurs uniquement lorsqu'une alternative originale ou libre et compatible existe réellement.
- Vérifier les budgets de voix simultanées, priorité du joueur local, atténuation derrière les couvertures et nettoyage à l'expiration.
- Ne pas ajouter de sons factices, liens morts ou assets tiers non autorisés.

### LOT D — Campagne Roblox réelle différée (bloquée, pas abandonnée)

**Pas d'intervention utilisateur exigée maintenant.** Lorsque Roblox Studio ou un Android seront disponibles :

1. Sur la **même version publique** et les mêmes scènes, ouvrir le bouton propriétaire **PERF** : relever FPS, P95/P99, images >33 ms, CPU moyen/pic du viewmodel, pièces PBR actives, effets actifs/budget, bots et temporisations serveur.
2. Répéter quatre scénarios : repos et rotation caméra, quatre bots en combat, tirs/effets saturés, traversée rapide des quais avec streaming ; puis changements d'armes/LOD et reprise Android.
3. Contrôler visuellement les quatre palettes opérateur et douze textures de décor **uniquement si leurs IDs approuvés sont non nuls** ; comparer ECO/BALANCED/QUALITY et la lisibilité sur petite résolution.
4. Faire une session FFA et un 1v1 avec de vrais participants : tir près de couvertures, respawn, déconnexion, manche annulée, chargeur, pompe/verrou, casings et score.
5. Vérifier DataStore : XP gagné, statut de sauvegarde, attendre l'ack, quitter/rejoindre, puis test d'échec/récupération dans des conditions autorisées. **Ne pas activer l'accès aux données de production depuis Studio pour tester.**
6. Conserver les mesures et un rapport de défauts reproductible ; prioriser les trois plus forts problèmes constatés, pas une refonte au hasard.

**Cibles de conception non mesurées :** ~30 FPS stable sur Android faible gamme, jusqu'à 60 FPS sur milieu de gamme approprié, absence de gels/pics majeurs ; objectifs à réviser à la lumière des mesures réelles. Le CPU du callback viewmodel n'est ni le CPU complet de Roblox, ni le temps GPU.

**Terminé quand :** preuves de sessions réelles conservées, aucune défaillance bloquante des commandes, dégâts, persistance ou transitions ; pas avant.

### LOT E — Extensions seulement après les gates ci-dessus (P3)

- Améliorer le 1v1 existant (rematch/abandon/équité) uniquement à partir des anomalies A1/D4 ; **ne pas le réécrire**.
- Ajouter éventuellement 2v2, spectateur complet et matchmaking après stabilité du FFA/1v1, dimensionnement serveur et preuve anti-abus.
- Progression cosmétique supplémentaire seulement après validation DataStore réelle et migration sûre.
- Acquisition/catalogue, page Roblox et visuels promotionnels seulement lorsque les assets effectivement publiés reflètent la qualité promise.

## 4. Backlog ordonné pour les prochains « Continue / Go »

| Ordre | ID | Intervention autonome | Livrable vérifiable | Dépendance |
|---:|---|---|---|---|
| **1** | **A1** | Matrice FFA/duel, tests des transitions et correction des bugs réels | Matrice + 11 cas + contrat livrés le 12/11 ; preuve moteur restante | Aucune |
| 2 | A2 | Renforcer scénarios DataStore hors ordre / départ / verrou | PR + scénarios ledger non-duplicables | Aucune pour l'offline |
| 3 | A3 | Audit remotes/mouvements/pathfinding et tests adversariaux autorisés | PR + tableau des validations serveur | Aucune |
| 4 | B1 | Inventaire certifié des assets : 10 armes / 4 opérateurs / 12 textures | Manifeste de statut + préflight GitHub Actions **sans upload** | Upload réel réservé aux permissions Roblox |
| 5 | C1 | Tests de cycles de vie long, fuites, streaming, 4 bots, CI moins fragile | PR avec scénarios reproductibles | Aucune pour les politiques pures |
| 6 | C2 | Contrats UX de première partie, HUD et contrôles tactiles | Tests layout + scénarios de transition | Ressenti tactile différé |
| 7 | B2 | Polir **un seul gros ensemble visuel à la fois** | Assets/LOD, budgets et fallback audités | Observation en moteur pour clôture visuelle |
| 8 | C3 | Audio/licences et mixage original | Inventaire des sons, tests de priorité/voix, assets valides | Bibliothèque légalement utilisable |
| 9 | D | Validation publiée Android/Studio/DataStore/PBR | Relevés de performance, images et checklist signée | Appareil/session Roblox |
| 10 | E | Extensions après stabilisation | Lots indépendants et fermés | Gates A–D satisfaits |

**Règle de continuité :** tant que le test Android est impossible, passer de A1 → A2 → A3 → B1 → C1 → C2. Ne pas bloquer A2 sur une capture d'écran ou un relevé P95 absent. Ne pas lancer le 2v2, une sixième arme ou de gros packs avant B1.

### Actualisation — B1 (matrice d'acceptation des assets), 12 novembre 2026

- **Matrice générée, pas racontée.** [ASSET_ACCEPTANCE_MATRIX.md](ASSET_ACCEPTANCE_MATRIX.md) est produite depuis `WeaponAssetIds`, `VanguardAssetIds` et `WorldPbrAssetIds` par `scripts/asset_acceptance_matrix.py` ; la CI échoue si le document dérive des modules, si un ID d'arme repasse à zéro, si un propriétaire est nul, ou si un contrôle offline par famille disparaît.
- **État certifié :** 5 armes / 10 IDs propriétaires `READY_OFFLINE` (LOD0 + LOD1, commit source tracé) ; 4 opérateurs VANGUARD et 3 matériaux du monde (12 canaux) `BLOCKED_ROBLOX_ASSET_APPROVAL`.
- **Non certifié, et écrit comme tel :** approbation Roblox, upload réel, rendu moteur, cadrage mobile, comportement au streaming, absence de scripts tiers dans les modèles importés. Aucun upload n'est lancé par un push : les workflows d'upload restent manuels et exigent les permissions du créateur.
- **Collisions et repli intacts :** les IDs ne remplacent que l'apparence ; le viewmodel procédural et les matériaux Roblox natifs restent le repli tant qu'un ID vaut zéro.

## 5. Qualité, sécurité et critères de fusion/publication

Pour chaque PR de code :

1. Inspecter `main` et les derniers workflows ; éviter les écrasements de commits concomitants.
2. Modifier les modules déjà appelés par le jeu, conserver les fallbacks, les IDs de propriétaire et l'autorité serveur.
3. Tester le comportement corrigé par une suite pure Luau si possible ; compléter par Python pour des invariants statiques, compiler **tous** les Luau et construire `rbxlx` via Rojo.
4. Passer la CI complète sur branche/PR **et** sur le SHA fusionné. Corriger les tests en échec, ne pas les ignorer.
5. Pour une évolution du jeu public, utiliser la chaîne d'autorisation unique existante, qui vérifie destinataire/creator, visibilité PUBLIC, place de démarrage, SHA de source et CI verte. **Ne jamais inventer un lien Roblox dont l'ID n'est pas disponible.**
6. Une tâche de documentation seule n'exige **pas** de nouvelle version Roblox.
7. Distinguer explicitement **implémenté dans le dépôt**, **testé automatiquement**, **publié**, **vérifié en moteur** et **mesuré sur Android**.

### Risques actifs, sans cacher les limites

- **R1 — validation manquante** : stabilité réelle des 1v1 et du DataStore dans l'expérience publiée, FPS Android et collisions/animations importées.
- **R2 — pipeline visuel incomplet** : quatre IDs VANGUARD sont approuvés, mais pas encore vérifiés visuellement en moteur ; douze IDs de matériaux du décor PBR restent nuls. Les dix IDs d’armes et quatre IDs d’opérateurs ne prouvent pas la fluidité Android.
- **R3 — dérive documentaire** : ancien audit/V2 et portions du README décrivent encore une publication future ou l'absence de duel alors que la version publique et le 1v1 existent.
- **R4 — optimisation aveugle** : pas de mesure physique du CPU/GPU ni de comparaison avant/après ; privilégier correctness, allocations bornées et instruments jusqu'à un vrai test.
- **R5 — livraison** : asset Roblox non autorisé ou source concurrente ; les gates CI et owner et fallback restent impératifs.

### Actualisation — C1 (dette d'exécution), 12 novembre 2026

- **Registre de cycle de vie livré et câblé.** `src/shared/LifecycleLedger.luau` compte ce qui est vivant par type et nomme une fuite ; `src/server/LifecycleService.luau`, démarré avant `MatchService`, l'alimente depuis `Players.PlayerAdded`/`PlayerRemoving`, le miroir `IronYardEquippedWeapon` de `WeaponService` et le miroir `IronYardRoundPhase` de `MatchService`. Compteurs publiés en attributs de `Workspace` : `IronYardAuditLive`, `AuditPeak`, `AuditLeaks`, `AuditDuplicates`, `AuditOverflow`. Voir [LIFECYCLE_AUDIT.md](LIFECYCLE_AUDIT.md).
- **Les miroirs ne reviennent jamais dans le jeu** : `MatchService` et `WeaponService` les écrivent sans les relire, et le contrat refuse toute lecture. Chaque appel au registre est sous `pcall` : un bug d'audit ne casse ni manche, ni équipement, ni départ.
- **Stress déterministe de 20 manches** : 2 joueurs + 4 bots, presets `ECO`/`BALANCED`/`QUALITY`, 10 échanges d'arme et 5 décès par manche, effets réclamés cinq fois au-delà du plafond ; registre vide après chaque manche.
- **Budget d'IA à quatre bots** : `inFlight ≤ 2`, emplacements tous relâchés, résultat au-delà du bail rejeté alors que son emplacement est libéré séparément.
- **Aucune mesure de performance** : compteurs seulement, **aucun gain de FPS revendiqué** ; le câblage n'a pas tourné en moteur et le registre ne couvre que ce que les services lui déclarent.

## 6. Définition de la sortie recherchée

IRON YARD « prêt pour une exploitation publique crédible » signifie : FFA et 1v1 fiables, tirs et scores autoritaires, sauvegarde annoncée avec sincérité, aucune fuite manifeste sur sessions prolongées, modèles/animations/audio honnêtes et cohérents, contrôles Android utilisables, build reproductible et publication/rollback vérifiés. **La V55 est déjà publique ; elle n'est pas automatiquement validée comme ayant atteint tous ces critères.**

Le chantier commence donc par **A1 : transitions FFA/duel et sûreté des changements d'état**. Aucun test Android n'est nécessaire pour avancer sur ce premier lot.
