# Prompt de travail — Amener IRON YARD au niveau de qualité de RIVALS

Agis comme responsable produit et développeur Roblox d’IRON YARD. Continue le jeu existant à chaque « go » ou « continue ». Prends RIVALS, le FPS de Nosniy Games, comme référence pour la clarté du parcours, la réactivité du combat et l’envie de rejouer. La présentation officielle décrit des duels de 1v1 à 5v5 au premier à cinq, des récompenses à débloquer et une prise en charge de plusieurs appareils. Garde l’identité du terminal de fret, les mécaniques propres à IRON YARD et des assets originaux ou sous licence vérifiée. [RIVALS sur Roblox](https://www.roblox.com/games/17625359962/RIVALS)

## Partir de la version qui fonctionne

1. Vérifie le dépôt, les modifications locales, le dernier commit de `main`, le build Rojo et la dernière publication Roblox. Lis le code des parcours concernés. Les anciens audits reflètent leur date de rédaction.
2. Prends la version publique 126 comme base. Les essais sur le smartphone du joueur reprendront à sa demande. Poursuis les améliorations avec les vérifications automatisées disponibles. La vérification du retour groupé avec quatre clients Roblox reste ouverte. Les objectifs FFA et Shift Lead sont enregistrés à part des XP. La simulation a vérifié un aller-retour par la version 107. Le test de reconnexion de la progression FFA avec le DataStore Roblox reste à faire. [Publication de la version 126](https://github.com/dbrckk/Roblox-shooter/actions/runs/44741072980)
3. Exécute un lot cohérent par intervention. Corrige d’abord tout blocage constaté dans le parcours normal. Favorise ensuite fiabilité, équité, maintenabilité, performances et finition. [Ordre des prochains lots](#prochain-cycle-de-progression)

## Lot local après la version 126

Le saut spécial consomme une seule glissade, dans les 420 premières millisecondes. L’AR-24 attend le temps restant avant le prochain tir autorisé. Les duels annoncent la manche décisive et protègent le retour en FFA contre les doubles appuis. Sur écran tactile, les effets suivent la charge et les informations secondaires se masquent si la place manque.

Comparer avec la version 126 dans le stand et le terminal, sur le même appareil et au même niveau graphique. Mesurer 240 images par scène avec PERF, relever P95 et P99 et filmer la sortie de sprint, la rafale en visée et les impacts sur métal. Vérifier en partie les scores 4–3 et 4–4, le retour en FFA et la lisibilité des quatre secteurs. Mesures sur appareil et publication en attente.

### Parcours solo et stand

En FFA, ouvrir **DUELS → 1v1** sans adversaire disponible et sélectionner **TRAIN SOLO · RANGE**. Une recherche en cours doit être annulée avant l’entrée. Tester le refus dans les cinq secondes suivant un combat, le réessai, puis le retour par **SET → BACK TO FFA**. En Studio solo, le bouton apparaît directement dans **DUELS**.

Les cibles indiquent leur distance horizontale depuis la ligne de départ (20, 44, 66, 89 et 113 studs) et décomptent les cinq secondes avant réapparition. Pendant les défis, la troisième ligne du HUD compare le score au record du mode choisi. Les simulations couvrent les égalités départagées à la précision, les réponses tardives et la suppression des anciennes cibles. Vérifier en moteur les étiquettes sur petit écran et la navigation manette.

## Prochain cycle de progression

**Collection publiée en version 104.** Les simulations couvrent le choix d’une finition débloquée, le refus d’une finition verrouillée et la récupération après reconnexion. L’utilisation du DataStore en partie reste à vérifier sur un serveur de la version 104. [Fonctionnement et stockage](PROGRESSION_PERSISTENCE.md#collection-des-finitions)

| Ordre | Lot | Critère de livraison |
| --- | --- | --- |
| 1 | **Stand d’entraînement publié en version 105.** Ouvrir **SET → PRACTICE RANGE** depuis le FFA. Le stand individuel comporte cinq cibles à des distances différentes. **SET → BACK TO FFA** rétablit les munitions de la partie. | Vérifier en jeu le parcours clavier, tactile et manette. Les simulations des callbacks serveur couvrent les cinq armes, le rejet des anciens tirs et rechargements et l’isolation des scores, des XP et des cibles. |
| 2 | **Tir mobile amélioré en version 106.** Le tir et le traceur démarrent localement. Les traces de contact et les sons d’impact suivent les rayons du serveur. Le réticule réagit dès l’image suivante pour chaque arme, et le recul à l’écran tourne moins pendant une visée tactile. | Comparer la séquence de tir ci-dessous sur Android. Relever le P95 et le P99 du temps d’image dans `PERF`. |
| 3 | **Sorting Bay publié en version 107.** La nouvelle halle de tri comprend deux allées de service, des couverts proches et des départs symétriques. Le serveur garde la même arène pendant la série et change de carte à la revanche. | Vérifier une série et sa revanche avec deux clients Roblox, puis le retour au FFA. Relever le P95 et le P99 sur Android dans les deux arènes. |
| 4 | **Objectifs FFA quotidiens publiés en version 108.** Finir une FFA après une élimination, obtenir cinq éliminations et utiliser trois armes distinctes pour éliminer. Le premier cycle terminé débloque **Shift Lead** dans **SET → COLLECTION**. | La progression s’affiche dans le HUD et les résultats. Simuler les rediffusions de sauvegarde, le changement de jour UTC et la reconnexion. Vérifier ensuite la sauvegarde sur Roblox. |
| 5 | **Groupes et 2v2 publiés en version 109.** Depuis le FFA, ouvrir **DUELS**, choisir **2v2** et inviter un coéquipier du même serveur. Le binôme rejoint la file après acceptation. Deux binômes sont envoyés dans la même salle réservée. | Les simulations couvrent les invitations, l’arrivée à quatre, les tirs alliés, la revanche et le forfait. Le retour en FFA après une arrivée incomplète et la restauration de la caméra ont aussi été simulés. Vérifier le transfert, la caméra sur Android, la revanche et le retour en FFA avec quatre clients Roblox. Relever le délai de recherche. |

**Suivi du 2v2.** Le joueur confirme que le mode fonctionne en version 109. La version 110 affiche 1v1 et 2v2 côte à côte dans **DUELS**. Après acceptation, le 2v2 affiche le coéquipier et le temps écoulé pendant la recherche d’une autre équipe. Le briefing indique les commandes d’accès à **DUELS** au clavier, au tactile et à la manette. Le délai réel de recherche et la lisibilité restent à mesurer sur Android. La simulation exécute la mise en page du menu à partir du code du jeu à la taille minimale de 260 × 210 dans la zone sûre. Elle couvre aussi la réponse à une invitation après la disparition de la ligne sélectionnée à la manette. Depuis la version 111, le correctif place le focus sur **JOIN TEAM** ou **ACCEPT** quand l’élément sélectionné n’est plus disponible. À l’envoi d’une invitation 1v1 ou 2v2, le menu reste ouvert et affiche le destinataire. Sans confirmation après trois secondes, le joueur peut réessayer. La simulation vérifie qu’un réessai conserve l’échéance de l’invitation initiale. Depuis la version 112, une invitation entrante affiche le format et le temps restant pour répondre pendant une recherche ou après l’échec d’un envoi. La simulation couvre ces cas, l’ouverture tactile et R3 et la reprise du focus après le menu Roblox.

Le lot publié en version 113 couvre l’affichage des arrivées en 2v2, le transfert groupé après les résultats, le réessai individuel vers le même serveur public s’il est connu et la redirection d’un joueur arrivé tard. Ces scénarios sont couverts en simulation. En partie, vérifier l’arrivée dans le même serveur public avec quatre clients Roblox. [Transitions de match](MATCH_TRANSITIONS.md)

### Stand d’entraînement

Depuis la version 115, le HUD affiche la précision, les tirs qui ont touché sur le total des tirs validés et les cibles abattues. Une cartouche du B‑8 compte comme un tir. Chaque visite commence à zéro et ne contribue pas au score, à l’XP ni aux objectifs FFA. Depuis la version 116, **SET → RESET STATS** remet les compteurs à zéro dans le stand. Le jeu ferme les réglages lorsque le serveur confirme la remise à zéro, et un couteau encore en vol est retiré.

Depuis la version 117, **SET → RANGE STATS** est disponible dans le stand. Les cinq armes sont comparables par précision, tirs réussis sur tirs validés et cibles abattues pendant la même visite. La remise à zéro efface simultanément les totaux et le détail par arme.

Depuis la version 118, **SET → RANGE STATS → START 30S DRILL** lance le défi chronométré. Après trois secondes de préparation, le joueur a 30 secondes pour abattre le plus de cibles possible avec les armes du stand. Chaque essai débute avec cinq cibles rétablies. Le dernier résultat reste consultable dans **RANGE STATS** pendant la visite et le joueur peut relancer l’exercice.

Depuis la version 119, **RANGE STATS** affiche **SESSION BEST** sous le résultat du dernier essai. Le record départage d’abord les essais au nombre de cibles abattues, puis à la précision exacte. Il est conservé lors des allers-retours entre le FFA et le stand tant que le joueur reste connecté au même serveur.

Depuis la version 120, le jeu sauvegarde **PERSONAL BEST** dans le DataStore Roblox pour le retrouver après reconnexion. Le jeu signale une sauvegarde en cours ou à réessayer. Les serveurs départagent deux résultats concurrents selon la même règle que le défi. La simulation couvre les écritures concurrentes et le joueur a confirmé que le record réapparaît après reconnexion.

Depuis la version 121, **DRILL** et **RETRY** sont accessibles dans le HUD du stand. Le raccourci est **V** au clavier et **R3** à la manette. À chaque départ accepté, le serveur replace le joueur sur la ligne de tir et remplit les chargeurs du stand avant le début du chrono.

Depuis la version 122, **SET → RANGE STATS** propose un sélecteur **DRILL**. Le joueur peut choisir **OPEN**, **AR-24**, **PISTOL**, **B-8**, **SNIPER** ou **KNIFE**. Le serveur équipe l’arme sélectionnée au départ et l’impose jusqu’au résultat. Chaque arme a son propre **PERSONAL BEST** sauvegardé, et **OPEN** conserve ses records existants.

Depuis la version 123, le tableau **SET → RANGE STATS → RECORDS** affiche les six records personnels avec les cibles abattues, les tirs réussis sur tirs validés, la précision et l’état de chaque score. L’ouverture du tableau charge les autres modes à la demande. **REFRESH** permet de réessayer après une erreur de chargement.

Depuis la version 124, à la fin d’un défi, le HUD affiche l’écart avec le record précédent du mode joué. Il compare d’abord les cibles abattues, puis la précision à nombre de cibles égal. L’annonce d’un nouveau record personnel suit la confirmation de la sauvegarde.

Depuis la version 125, le HUD affiche pendant le compte à rebours le record du mode joué avec le nombre de cibles, les tirs réussis et la précision. Quand aucun record n’existe encore, une cible abattue suffit à établir le premier. Le HUD indique si le record est encore en cours de chargement ou de sauvegarde.

Depuis la version 126, le bouton sous **DRILL / RETRY** dans le stand indique le mode et permet de passer au suivant. Raccourcis de sélection **B** au clavier et **LT + R3** à la manette. Le lancement attend la confirmation du serveur et le mode reste verrouillé pendant le compte à rebours et l’exercice.

**Build interne suivant (non publié).** Le tableau des scores complet s'ouvre en maintien **TAB** ou **ButtonSelect**, et par un bouton tactile **SCORE**. Le réticule se personnalise dans **SET → CROSSHAIR** (couleur, écart, point central). Le fil d'éliminations affiche l'arme, le badge headshot et la ligne du joueur. **F** inspecte l'arme au repos et s'annule au tir, rechargement, visée, changement d'arme, sprint ou menu. Ces quatre lots sont compilés, testés et construits par Rojo, **pas encore publiés ni vérifiés en moteur**.

**Build interne suivant.** Le podium FFA de fin de match présente le top trois depuis le snapshot serveur figé, puis laisse la carte de résultats apparaître. La première élimination d'une manche affiche **FIRST BLOOD** via `CombatMedalPolicy`, sans XP supplémentaire. Compilé, testé et construit par Rojo, **pas encore publié ni vérifié en moteur** : vérifier le cadrage du podium sur Android, le chevauchement avec les résultats, la lisibilité des noms et le FPS.

**Build interne suivant.** Une caméra d'élimination locale de 1,6 s cadre l'attaquant depuis l'épaule de la victime à partir d'un instantané serveur validé, puis restaure la caméra Roblox. Elle est ignorée en practice, en spectateur et hors LIVE. Compilé, testé et construit par Rojo, **pas encore publié ni vérifié en moteur** : vérifier le cadrage perçu, les transitions, le spectateur 2v2 et le FPS sur Android.

**Build interne suivant.** Une carte versus de 1,8 s introduit les deux camps pendant DUEL_PREP : noms, format, manche, arène, score et badge MATCH POINT, puis s'efface en LIVE ou à l'ouverture d'un menu. Compilé, testé et construit par Rojo, **pas encore publié ni vérifié en moteur** : vérifier la lisibilité des noms, le chevauchement avec la préparation et le FPS sur Android.

**Build interne suivant.** Le HUD PC gagne un bandeau d'arsenal à cinq cases (touches 1–5, arme active accentuée, masqué en visée) et un badge de série dès trois éliminations consécutives. Aucun remote ni écriture de gameplay. Compilé, testé et construit par Rojo, **pas encore publié ni vérifié en moteur** : vérifier la lisibilité, les chevauchements et le FPS en Studio/Android. Vérifier sur PC et Android : lisibilité du panneau, ouverture tactile, rendu du réticule sur sol clair, cadrage du fil, vitesse de l'inspection, absence de chevauchement avec les commandes tactiles, et FPS.

### Vérifier le tir sur Android à la demande du joueur

Depuis la version 114, le B‑8 affiche une seule confirmation par cartouche, avec le total des dégâts retirés et le nombre de plombs validés sur huit. Le son des impacts du B‑8 sur le décor est ramené à 45 % de son niveau précédent. Comparer un tir sur le butoir seul et un tir qui touche à la fois une cible et le butoir.

- Depuis le stand, garder le même appareil, la même orientation et le même profil graphique pour chaque comparaison. Lancer `PERF → MESURER 240 IMAGES` pour relever 240 images à chaque essai.
- Faire une capture avec une rafale d’AR-24 au centre du butoir métallique, puis une avec le B-8 en visant le bord d’une cible proche. Sur le B-8, comparer le départ du tir, les contacts des plombs sur la surface et la confirmation quand la cible est touchée.
- Refaire une capture au pistolet ou au sniper en visée. Relever le P95, le P99 et le build indiqué. Vérifier également que quitter le stand pendant un tir ne ramène pas un impact dans le FFA.

## Ordre des chantiers et critères de livraison

| Chantier | Travail attendu | Preuve demandée |
| --- | --- | --- |
| P0 · Première partie | Un nouveau joueur comprend le mode courant, trouve le 1v1 depuis le FFA et peut chercher, annuler ou répondre à une invitation tout en comprenant la raison d’un échec. Présente les commandes adaptées au clavier, au tactile ou à la manette. | Exécuter le parcours depuis une session neuve. Vérifier les phases, le changement de mode, les commandes visibles et l’absence de chevauchement sur petit écran. Cible de conception : deux actions au plus pour lancer la recherche depuis le HUD, délai de matchmaking mesuré à part. |
| P0 · Intégrité du 1v1 | Consolider le parcours de bout en bout : choix, transfert, attente de l’adversaire, premier à cinq, forfait, revanche et retour. Garder l’autorité serveur sur le score, les dégâts, les récompenses et les transitions. | Vérifier avec deux clients et un troisième joueur restant en FFA. Couvrir arrivée tardive, départ en préparation, départ en manche, retour échoué, reconnexion et progression. |
| P1 · Sensations de combat | Affiner une arme ou une interaction à la fois. Travailler la cohérence du réticule, du recul, du son, des impacts et du rechargement. Garder les silhouettes lisibles et limiter les effets qui couvrent la cible. | Comparer la même séquence avant/après à plusieurs distances, en mouvement et derrière une couverture. Distinguer tir local, hit confirmé par le serveur, et temps réel de confirmation. |
| P1 · Arène et mobile | Renforcer les repères du terminal, la lisibilité des angles et des voies, les spawns et l’éclairage. Conserver des commandes utilisables sur petit écran et une qualité graphique adaptée au téléphone de référence. | Captures Android/PC aux mêmes positions. Comparer P95/P99 du temps d’image, pics de latence et coût des effets sur la même scène. Publier les mesures avec l’appareil, le profil graphique et le nombre de joueurs. |
| P2 · Progression et rejouabilité | Rendre le prochain objectif visible, puis ajouter une récompense cosmétique obtenue en jouant. Étendre le contenu seulement quand les parcours existants sont fiables. Les choix compétitifs doivent rester accessibles par le jeu. | Vérifier attribution unique, sauvegarde, reconnexion et échec temporaire de stockage. Expliquer où le joueur voit la récompense et comment il l’équipe. |
| P3 · Variété compétitive | Étudier une deuxième arène et le 2v2 après validation du 1v1. Estimer l’impact sur le temps d’attente avant d’ajouter des files, du classé ou de plus grandes équipes. | Prouver la qualité des spawns, l’équilibre des routes, le remplissage des parties et le retour au lobby dans chaque format. |

## Exécuter et rendre compte

- Reproduis le problème et note le comportement de départ. Modifie le parcours réel et réutilise son architecture. Réserve le nouveau contenu aux changements utilisables, avec les assets et leurs preuves de chargement quand le chantier en dépend.
- Vérifie chaque scénario corrigé, les régressions proches, les contrats existants, la compilation Luau et le build Rojo. Vérifie les états réseau, les réponses en retard, le spam et la reconnexion quand ils concernent le lot.
- Utilise la CI pour la logique et l’intégration. Pour le rendu, la latence, la sensation de tir, la téléportation et la persistance, distingue explicitement simulation, essai Studio et vérification Roblox en conditions réelles. Garde les objectifs chiffrés comme objectifs tant qu’ils ne sont pas mesurés.
- Termine par le résultat visible pour le joueur, la preuve avant/après, les fichiers et la PR, puis les vérifications qui restent. Une fusion sur `main` prépare une version. Une demande distincte de mise à jour déclenche le circuit de publication publique existant avec CI du commit exact.
- Ajoute une courte entrée de suivi à un changement de priorité ou à la clôture d’un chantier. Au prochain « continue », reprends la première vérification ou amélioration utile qui manque.

## Validation de la version 97 et prochains lots

### Bilan du 18 novembre 2026

- **Publication confirmée.** Roblox a accepté la version de place 97 issue du commit `535ce0ec7ed79d54f23d15161c62379a63f14b3f`. Le workflow a contrôlé le propriétaire, l’univers, la place publique et la CI du commit exact. [Journal de publication](https://github.com/dbrckk/Roblox-shooter/actions/runs/44283980844)
- **Vérifications reproductibles terminées.** Compilation Luau, 149 commandes de test et de contrôle, et build Rojo réussis sur la source publiée. Les suites incluent les phases FFA et 1v1, les sauvegardes simulées, le combat, les spawns, les bots, les assets et les commandes tactiles. [CI du commit publié](https://github.com/dbrckk/Roblox-shooter/actions/runs/44283884563)
- **Retour en partie.** Le joueur confirme que le correctif tactile fonctionne. La couverture géométrique des trois tailles de commandes et les séquences de maintien, relâchement et annulation du saut–boost sont vérifiées en simulation.
- **Mesures encore ouvertes.** Transfert 1v1 avec deux clients, retour en FFA, persistance après reconnexion, FPS et temps d’image Android, rendu et chargement des assets PBR en jeu.

### Ordre de travail

| Priorité | Amélioration | Critère de livraison |
| --- | --- | --- |
| 1 | **Fiabiliser le parcours 1v1 public.** Rejouer recherche et invitation, transfert, départ de l’adversaire, revanche et retour en FFA. Réutiliser les délais et reprises de `DuelRoom` pour corriger les défauts observés. | Deux volontaires se retrouvent dans la même instance réservée, un troisième joueur reste en FFA et chaque échec permet de reprendre le jeu. Relever le build dans les résultats. [Scénarios réseau](MATCH_TRANSITIONS.md) |
| 2 | **Guider la première minute.** Faire évoluer le briefing de `FirstMatchGuide` selon les actions réalisées. Afficher l’objectif, l’action suivante et la touche adaptée au périphérique. | Un nouveau joueur trouve le tir, le rechargement et le 1v1. Les conseils cessent après l’action et restent hors des commandes et des écrans de duel. |
| 3 | **Polir les sensations de l’AR-24.** Comparer le premier tir et la rafale en mouvement et près d’une couverture. Accorder recul, retour sonore et confirmations de touche à leur événement réel. | Les retours restent lisibles pendant une rafale et près des couvertures. Les vidéos avant/après montrent le même scénario. Les dégâts et la cadence restent contrôlés par le serveur. [Référence de combat](RIVALS_QUALITY_BENCHMARK.md) |
| 4 | **Améliorer le rendu et la fluidité Android.** Relever avec `PERF` les sources des modèles, les temps d’image et les pics pendant un combat à quatre bots puis une traversée du terminal. Prioriser la silhouette, les repères de trajet ou le pire pic mesuré selon les résultats. | Comparaison ECO/BALANCED/QUALITY sur le même appareil, avec captures des armes, de VANGUARD et des surfaces PBR. Comparer le P95 et le P99 sans modifier les colliders de jeu. [Audit visuel Android](AUDIT_ANDROID_VISUAL_2026-11-13.md) |
| 5 | **Rendre la progression plus lisible.** Vérifier la sauvegarde et la récupération de l’XP en rejoignant une nouvelle session, puis afficher le prochain déblocage cosmétique dans le parcours de carrière existant. | Les gains restent visibles après reconnexion, une erreur de sauvegarde est identifiable et la récompense est attribuée une seule fois. [Persistance](PROGRESSION_PERSISTENCE.md) |

Les livraisons de ce cycle figurent ci-dessous. [Prochain cycle](#prochain-cycle-de-progression)

**Lot 2 publié en version 98.** Le briefing FFA guide le premier tir, le rechargement et l’accès au 1v1. L’indication suit le clavier, le tactile ou la manette, et le rechargement accepté par le serveur retire le conseil correspondant. Les simulations couvrent les actions anticipées, le changement de périphérique, les menus et le passage en duel. Vérifier ensuite l’enchaînement en jeu sur petit écran. [Publication de la version 98](https://github.com/dbrckk/Roblox-shooter/actions/runs/44287293265)

**Lot 3 publié en version 99.** L’AR‑24 distingue le premier tir après 380 ms de pause des tirs suivants. Le réticule peut réagir dès l’image suivante, et l’inclinaison du modèle ainsi que le volume local sont atténués en rafale. Comparer en jeu le tir isolé et la rafale à l’arrêt, en déplacement et près d’une couverture. Les confirmations de touche proviennent toujours du serveur. [Publication de la version 99](https://github.com/dbrckk/Roblox-shooter/actions/runs/44289437185)

**Lot 4 publié en version 100.** Le client répartit les mises à jour du décor PBR sur plusieurs images et lit le dernier profil graphique au moment d’appliquer chaque variante. En simulation, un lot de 144 surfaces passe de 144 applications immédiates à un maximum de 12 par image sur mobile. Trois événements de matériau consécutifs passent de 432 recherches de variante à 36. Vérifier dans `PERF` la couverture des matériaux et les temps d’image sur Android, pendant une traversée puis après une bascule ECO/BALANCED/QUALITY. [Publication de la version 100](https://github.com/dbrckk/Roblox-shooter/actions/runs/44291604676)

**Captures PERF publiées en version 101.** Le panneau propriétaire enregistre des captures de 240 images distinctes par profil et pour la dernière bascule. Le panneau se masque pendant la collecte pour éviter ses recalculs dans les échantillons. [Publication de la version 101](https://github.com/dbrckk/Roblox-shooter/actions/runs/44293393361) · [Protocole Android](WORLD_PBR_ROOF_ANDROID_QA_2026-11-13.md#comparer-les-temps-dimage-sur-android)

**Lot 5 publié en version 102.** La carrière et les résultats affichent la prochaine finition et les XP restants. Les tests comparent les quatre paliers au calcul du rang côté serveur et couvrent l’arrivée des XP avant le rang. La reconnexion simulée retrouve la finition de rang 3 et le palier suivant après sauvegarde et réessai. La reconnexion à un serveur Roblox réel reste à tester. [Publication de la version 102](https://github.com/dbrckk/Roblox-shooter/actions/runs/44294376128) · [Progression persistante](PROGRESSION_PERSISTENCE.md#prochain-déblocage-cosmétique)

**Fin de partie en version 103.** Les résultats affichent la finition obtenue par un gain d’XP pendant la partie si la progression a déjà été chargée. Les tests couvrent les seuils, la localité au match et les niveaux restaurés. [Build de la version 103](https://github.com/dbrckk/Roblox-shooter/actions/runs/44301063091) · [Publication](https://github.com/dbrckk/Roblox-shooter/actions/runs/44301142206)

## Première application

Corriger la première impression du 1v1. Le briefing FFA utilise le même bandeau que le score et peut brièvement afficher un objectif FFA en plein duel, tandis que le bouton 1v1 disparaît pendant le briefing du lobby. Garder l’accès au 1v1 visible pendant les conseils FFA, suspendre les conseils quand le menu 1v1 est ouvert et préserver le score et la préparation en duel. Vérifier aussi que les conseils différés d’une ancienne manche ne réapparaissent pas dans le duel suivant.

**Suivi du lot.** Les simulations Luau vérifient l’accès au menu pendant le briefing, le passage FFA → duel dans la même phase, le démarrage d’un duel réservé, les conseils retardés et la priorité de la manette sur le tactile. Les 148 vérifications existantes et le build Rojo passent. La prochaine vérification prioritaire est une session neuve sur Android, suivie d’un 1v1 à deux clients depuis le lobby jusqu’à la revanche ou au retour en FFA.

**Suite du lot P0.** Le 1v1 est accessible à la manette avec R3. Les simulations Luau couvrent la sélection de l’invitation et son expiration, le changement de périphérique, la reprise après le menu système, la revanche et le retour en FFA. La compilation, les 148 vérifications et le build Rojo passent. La validation sur deux clients Roblox inclut désormais le parcours complet avec une manette Bluetooth et le passage du tactile à la manette.

**Retour immédiat sur la recherche.** Le HUD montre l’envoi ou l’annulation sans attendre la réplication. Les actions de matchmaking sont temporairement indisponibles, puis un réessai est proposé au bout de trois secondes sans confirmation. Les simulations couvrent les appuis répétés, la sélection manette, le délai dépassé, la confirmation tardive et le départ vers le duel.

**Réponse aux invitations.** Le même retour immédiat couvre l’acceptation et le refus. Les simulations vérifient les appuis répétés, l’expiration, le passage à l’invitation suivante et le début du transfert. La prochaine validation en partie doit vérifier ces états avec deux clients Roblox et une connexion lente.

**Validation réseau reproductible.** La CI exécute le HUD et le matchmaking du jeu avec deux clients simulés. Elle vérifie la confirmation après le seuil de trois secondes, l’arrivée tardive d’une réponse à une invitation expirée, le refus pendant une recherche et la réservation commune après acceptation. Pour valider le transfert réel, il reste à rejoindre la même FFA avec deux comptes Roblox, inviter, accepter, vérifier que les deux joueurs arrivent dans la même salle, puis tester la revanche et le retour en FFA. Relever le build affiché pour rattacher le résultat à la version testée.

**Échéance de revanche.** Le serveur ferme les votes à l’échéance des résultats. La simulation couvre le vote à la limite, les deux votes reçus à temps et une annulation reçue avant ou après l’échéance. Le test Roblox reste à faire.

**Retour en FFA après les résultats.** Le serveur vérifie la phase et la série affichées au moment de la demande. La simulation utilise le bouton des résultats et le vrai serveur de match pour couvrir un retour qui arrive pendant la revanche, un retour issu de la série précédente et un retour accepté depuis les résultats courants.

**Confirmation des tirs.** Les touches, tirs à la tête et éliminations ont des marqueurs à centre ouvert, différenciés par leur forme et leur signal sonore. Une confirmation prioritaire reste visible pendant sa durée minimale, même sous un tir soutenu. Les marqueurs et le son sont réutilisés par le HUD. Vérifier leur lisibilité en visée et le niveau sonore sur Android et PC, en tir isolé et en rafale.

**Changements de manche.** Les confirmations de touche et de bouclier suivent la génération de combat du serveur. À la prochaine manche ou reprise du 1v1, le HUD efface les anciens marqueurs et coupe leur son. La CI couvre l’ordre variable des confirmations, des mises à jour de munitions et de la réplication de la génération.

**Réglage sonore.** Le menu propose trois niveaux pour les sons de confirmation, de la coupure complète au volume standard. Les marqueurs et le texte restent visibles au niveau OFF. Vérifier le réglage au tactile et à la manette, ainsi que le niveau LOW pendant une rafale.

**Réduction des mouvements.** Le réglage Roblox désactive l’inclinaison et l’élargissement du champ de vision liés aux déplacements, le flash de dégâts plein écran et la pulsation des marqueurs. La visée, la direction des dégâts, le texte et les sons de confirmation restent disponibles. Vérifier la bascule en partie sur Android et PC, en déplacement et en visée.

**Entrées de combat et menu Roblox.** À l’ouverture du menu, les commandes maintenues sont relâchées et les commandes tactiles sont masquées. Après fermeture, tirer ou reprendre le boost demande une nouvelle pression. La CI simule les événements du menu, la perte de focus, le clavier et la manette.

**Direction des dégâts.** Le chevron contouré suit l’origine du dernier impact pendant que la caméra tourne. Son angle reste calculé à l’horizontale, y compris en visée haute ou basse. Le mode de mouvement réduit conserve un chevron fixe en opacité jusqu’à sa disparition. Vérifier sa lisibilité sur fond clair et sombre dans l’arène.

**Votes de revanche.** Le serveur accepte un vote ou son annulation uniquement depuis les résultats de la série en cours. La simulation rejoue les actions des deux joueurs et vérifie qu’un ancien écran ne peut ni compter un vote ni annuler un choix de la nouvelle série.

**Confirmation de la revanche.** Le bouton indique immédiatement l’envoi d’un vote ou d’une annulation. Les appuis répétés pendant l’attente ne renvoient pas l’action et la manette garde sa sélection. Le bouton accepte un réessai après trois secondes sans confirmation. La simulation vérifie également qu’un troisième joueur reste en FFA et qu’un retour échoué peut être relancé après le réessai automatique.

### Suivi local — reconnexion et maîtrises

Le test de départ pendant une sauvegarde lente passe désormais avec conservation des gains et des préférences. Choix de la finition dans Carrière puis Maîtrise des armes. Voir docs/EXTENSION.md pour la preuve simulée. La persistance réelle lors du passage FFA vers une salle réservée reste à vérifier.

### Suivi local — transfert entre serveurs

Le scénario de départ prématuré après annulation passe avec la confirmation de salle V2. Vérifications simulées dans test_duel_network.py et test_expansion.luau. Prochain contrôle en conditions réelles avec deux serveurs et quatre joueurs, y compris interruption après confirmation.

### Suivi local — mesure des budgets d’image

Correction du faux dépassement à 30 FPS et ajout du budget 60 FPS. Tests synthétiques dans test_client_frame_window.luau et test_perf_capture.py. Protocole dans docs/EXTENSION.md. Aucune mesure sur appareil déduite des simulations.

### Lot pilote visuel — vérifications ouvertes

Inspection, aperçu 3D de l’arme équipée, palettes et VFX intégrés au projet local. Rendu Blender indépendant des essais Roblox. Valider en priorité les cadrages AR-24 et le chargement PBR sur le terminal, puis les autres cartes et les profils mobiles. Prototypes hors moteur et étapes d’intégration dans docs/EXTENSION.md.

### Accueil — opérateur 3D

Présentation de tenue intégrée au hub avec rotation manuelle. Test de projection et navigation hors moteur ajouté à la CI. Prochain contrôle visuel sur écran compact en français et anglais avec avatar chargé ou en réapparition.

### Combat — visée et rechargement

Le test test_weapon_transactions.py reproduisait un tir accepté avant remplissage tardif. Il passe après correction pour sept armes. test_expansion_aim.luau couvre les courbes et positions de visée des trois variantes. Les calculs à 25, 100 et 180 studs ne mesurent ni le taux de réussite en jeu ni la latence perçue.

### Mobile — placement du tir et de la visée

Éditeur du hub et préférence KitPlacement. Tests hors moteur sur sept formats, trois tailles, inversion et sauvegarde simulée. Contrôler sur téléphone le glissement, le saut simultané, la rotation et la réouverture après reconnexion.

### Parcours de duel — français et anglais

Le menu 2v2 précise qu’un duo peut chercher sur plusieurs serveurs. Le test réseau vérifie le changement de langue avec une invitation et un vote en attente sans modifier les noms ni dupliquer les actions. Vérifier la lisibilité des textes sur téléphone.

### Stand — consignes et résultats français

Ajout de scénarios de changement de langue en exercice et duel IA. Les contrôles du catalogue couvrent les doublons, les clés littérales et les paramètres de formatage. Les essais de lisibilité restent à effectuer sur Android.

### Fumigène — perception et fin de manche

La simulation test_smoke_visibility.py couvre les intersections, l’acquisition des cibles par les bots, la mémoire, les nuages superposés et le nettoyage du voile. La comparaison visuelle entre appareils reste ouverte.

### Audio tactique

Ajout des rebonds et des deux signatures de grenade. La simulation test_tactical_audio.py vérifie les limites, la réutilisation et le délai théorique avec un retard intermédiaire. Écoute spatiale réelle encore à réaliser.

Historique de carrière livré. Tests Luau simulés de la revanche 2v2 avec forfait, de la reprise après perte de confirmation de sauvegarde et de la navigation française. Vérifier aussi la persistance entre serveurs Roblox et le rendu sur téléphone réel.

Retour au lobby — sauvegarde anticipée testée en simulation avec confirmation perdue et nouveau résultat pendant la reprise. La visibilité immédiate interserveur reste à vérifier en jeu.

PERF — interruptions temporaires couvertes par test simulé. Pour les essais physiques conserver les relevés hors Studio avec comparable=true et noter appareil, parcours et profil graphique.

Grenades — réutilisation et nettoyage des effets testés en simulation. Vérifier visuellement les silhouettes en bord de fumée et les étincelles en mouvement sous Roblox sur les trois profils.

Guide FFA — traduction des douze combinaisons action/périphérique et objectif dynamique testés en Luau. Vérifier en Studio une attente de plus de 60 secondes dans le hub avant la première entrée en FFA et un changement de manette pendant une indication.

Test automatisé du contrôleur de première partie ajouté à la CI. Simulation de 95 s au lobby, 80 s dans les réglages, 75 s au stand, bascule tactile/manette/clavier et ouverture du menu des duels avant la glissade.

Voies de duel — 36 trajets testés sur grille de collision statique avec gabarit de 4 × 6 studs. Vérifier lisibilité et déplacements avec avatars réels en Studio.

Sorting Bay — test géométrique de 225 segments entre départs opposés à 6 studs de haut, avec décalages latéraux de ±2 studs. Contrôler les tirs après saut et les franchissements dans Studio.

Repères de départ — tests Luau des 36 positions FR/EN et des échanges de côté 2v2 des halls. Contrôler la troncature du nom adverse sur petit écran.

Comparateur — formule par plomb partagée avec le serveur, sans changement de réglage. Parcours français simulé, contrôle des bornes de portée et des dégâts aux distances entières.

### Recette de la version locale enrichie

Voir les scénarios Carrière, mixage et modèles en jeu dans EXTENSION.md. Avant de qualifier la version, conserver les preuves suivantes avec le numéro de build.

- Serveur de test Roblox à deux puis quatre clients. Vérifier transfert, adversaire absent, déconnexion en manche, forfait, revanche unanime, retour groupé et récupération des réglages et résultats après reconnexion. Répéter avec un refus de revanche.
- PC Windows 11, GTX 1650 à 1080p et Galaxy A52 Android à résolution native comme cibles de référence proposées. Pour chaque profil, capturer trois séries PERF de 240 images après échauffement avec MicroProfiler, au lobby et au stand à un joueur puis en FFA à huit avec fumée et tirs croisés sur chacune des cinq cartes. Comparer les temps d’image médians et p95 à 16,7 ms sur PC et 33,3 ms sur Android. Vérifier sur les captures que silhouettes, impacts et couverts restent lisibles.
- Manette et écran tactile compact en français puis anglais. Vérifier accès aux quatre parcours, sélection des finitions, volumes, historique et retour au jeu. Garder le classé fermé tant que la fiabilité et le remplissage ne sont pas établis.
