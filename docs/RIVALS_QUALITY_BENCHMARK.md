# IRON YARD — Benchmark qualité RIVALS / trajectoire du jeu

Date : 10 novembre 2026. Référence de produit, pas une copie de contenus ou de code propriétaires.
Source publique : https://www.roblox.com/games/17625359962/RIVALS

## Qualité recherchée et ordre des travaux

La cible est la **qualité ressentie** de RIVALS : tirs exacts, faible délai perçu, silhouette lisible,
déplacements maîtrisables, explications courtes, manches rejouables, interface utilisable sur téléphone.
Le mode actuel d'IRON YARD est **FFA à 15 éliminations** : il n'est pas présenté comme un duel RIVALS.

1. **Intégrité et précision des tirs** : réconcilier l'axe de caméra avec le rayon partant de la tête.
   Conserver les dégâts, collisions, cadence, munitions et cibles exclusivement côté serveur.
2. **Feedback d'armes** : comparer recul ressenti, impacts, sons différenciés, latence de confirmation,
   compréhension des ratés et headshots sans surcharge visuelle Android.
3. **Assets réellement visibles** : activer les meshes VANGUARD et matériaux PBR déjà créés (IDs Roblox
   autorisés), sans annoncer les assets comme intégrés tant que les ID sont à zéro.
4. **Lisibilité et optimisation** : refaire les essais au combat sur Android/PC avec P95/P99, collisions,
   sprint/slide/wallrun, transitions d'arme, spawn et quatre bots.
5. **Duel original 1v1** : après la stabilisation du FFA, livrer un mode séparé et complet, manches
   premier à cinq, adversaire humain, abandon/rematch, résultats autoritaires; étendre ensuite 2v2–5v5.

## Itération livrée dans le code — convergence camera/head

Les armes à rayons, le shotgun et le couteau conservent **leur origine du tir dans la tête serveur**.
Un point de visée acquis par un raycast serveur depuis l'origine caméra annoncée peut seulement orienter
le tir de la tête vers la surface réellement visée. L'origine caméra est optionnelle, limitée à un offset
de 4,5 studs, et vérifiée non masquée depuis la tête. Aucun résultat de touche envoyé par le client
n'est accepté. Un offset excessif, une caméra bloquée ou un angle incohérent entraîne un repli vers
l'ancien rayon partant de la tête : pas de rejet injuste des tirs en cas de retard réseau.

Cette convergence effectue au plus deux raycasts serveur supplémentaires par tir dont la caméra est
admissible. Elle réutilise le filtre du personnage déjà mis en cache. Pas de dépendance ni d'asset payant.

## Critères de validation dans Roblox Studio (non testables par la CI)

- Tirer au pistolet puis au fusil sur une petite cible à 5, 15 et 50 studs ; comparer l'alignement
  du réticule, le serveur et les impacts visuels avant/après, à l'arrêt et en strafe.
- Tirer contre un conteneur depuis une position collée puis en sortie de couverture : aucun hit
  à travers l'obstacle même si la caméra a momentanément vue sur la cible.
- Exécuter sniper/shotgun/couteau, rechargements, respawns, bots et 100 coups automatiques
  (avec latence simulée si possible) : aucune anomalie de munitions, de cadence ou de killfeed.
- Avec MicroProfiler, mesurer le coût ajouté de 1–2 raycasts pour chaque tir convergé.
- Vérifier les inputs PC et Android, y compris une caméra rapidement déplacée, une pente,
  un wallrun et un joueur derrière une couverture.

La CI compile les modules, vérifie la politique mathématique et les contrats d'intégration.
Elle ne remplace ni le test moteur ni les mesures de FPS/latence.


## Itération suivante — animation des douilles + budget de visée (10 novembre 2026)

- Quatre armes à feu éjectent des douilles métalliques purement locales et originales :
  fusil automatique, pistolet, fusil à pompe (après pompe), sniper (après verrou).
  Le couteau n'éjecte rien. Les modèles existants fournissent le point d'origine
  (EjectionPort, Receiver ou Bolt) sans nouveau mesh externe ni asset payant.
- Trajectoire courte avec élévation puis retombée et rotation, sans collision :
  le pool VFX existant anime les douilles puis les recycle, sans nouveau RenderStepped,
  appel réseau, Tween ou Debris. Les douilles ont priorité 1 (elles cèdent aux impacts
  et flashs), sont désactivées en ECO et sont échantillonnées à une sur deux pour
  l'AR-24 sur Android BALANCED. Les autres armes restent visibles.
- Les transitions d'arme annulent toute douille retardée (pompe/verrou), et les effets
  recyclés réinitialisent les paramètres d'arc/rotation.
- Correction performance : la convergence de caméra issue de l'itération précédente
  se calcule désormais uniquement **après** admission par les cooldowns/munitions serveur.
  Les tirs refusés n'ajoutent aucun raycast.
- Validation automatique : tests Luau (quatre armes, admission 18 000 tirs simulés,
  limites Android et courbe), compilation, contrat d'intégration et build Rojo.
- **À vérifier en moteur** : cadrage réel des douilles sur Android/PC, cohérence du
  temps d'éjection du shotgun/sniper, comportement sous changement d'arme rapide
  et coûts FPS sur 100 tirs continus. Les sons restent provisoires et ne sont
  pas revendiqués de niveau RIVALS tant que des échantillons originaux licenciés
  ne sont pas disponibles.


## Audio : distance et couverture (10 novembre 2026)

Les tirs à proximité conservent leurs deux couches sonores et leur spectre complet.
Les tirs lointains conservent la limite de distance/voix existante, mais atténuent
désormais les fréquences hautes (EQ -10 dB) et médianes (-3 dB).
Un mur ou conteneur réellement solide, vérifié par le raycast audio local déjà
existant, ajoute un filtrage plus prononcé (-24 dB haut, -12 dB médium, -1 dB bas),
en complément du mix de volume à 40 % et du mode monocouche.
Ce filtre est un EqualizerSoundEffect Roblox attaché uniquement aux sons qui en
ont besoin : aucun nouveau raycast, aucun nouveau réseau, ni effet EQ pour le
tireur local et les coups proches non masqués. Le cap de voix reste identique.
Les tests Luau contrôlent les valeurs; la qualité perçue doit être comparée en
Studio avec une source proche, derrière un conteneur et à plus de 100 studs.
Les sources audio intégrées demeurent provisoires, sans promesse d'échantillons AAA.


## ADS et visuel natif, 10 novembre 2026

Le jeu possède toujours les 4 IDs VANGUARD et les 12 IDs PBR à zéro :
leurs vrais meshes/textures n'ont donc **pas été activés** dans Roblox par ce lot.

- Correction d'un défaut de transition : un changement d'arme quitte toujours
  l'ancienne visée avant d'équiper la nouvelle. Le sniper ne récupère plus
  le FOV du pistolet ou du shotgun en cas de switch pendant ADS.
- Les positions visées du pistolet, AR-24 et shotgun sont centrées sur
  leurs mires arrière existantes ou ajoutées, au lieu d'un décalage global
  identique pour toutes les armes. L'ADS réduit sway/bob mais garde recul.
- Le fusil à pompe possède désormais une mire arrière; le tube du sniper
  et sa lentille sont cylindriques avec tourelles latérales dédiées.
- Mêmes hitboxes, munitions et logique de tir. Pas de raycast ni audio ajoutés
  à RenderStepped. Les nouvelles pièces sont strictement cosmétiques.
- La CI compile et teste la géométrie numérique, mais ne valide pas
  encore visuellement le centrage sur Android ou PC.


## Lunette sniper graduée et responsive (10 novembre 2026)

- Révision de la lunette : quatre lignes séparées, point central, graduations latérales et verticales, sans promettre de compensation balistique calibrée.
- Taille adaptative (ratio hauteur, 150–350 px), voile périphérique réduit pour distinguer les cibles sur téléphone Android; aucun effet sur les raycasts de combat ou les hitboxes.
- Confirmations de touches, dégâts et éliminations au-dessus des traits optiques. Tous les éléments sont alloués une seule fois et restent cachés hors ADS sniper.
- Contrôle d'intégration ajouté à la suite Python du build Rojo; rendu en moteur encore à vérifier.


## Réticule dynamique de combat et point ADS (10 novembre 2026)

La mire de tir sans zoom réagit désormais visuellement aux coups tirés, à la marche et au sprint. Chaque arme a sa propre ouverture de base et impulsion, avec récupération exponentielle. Cette ouverture ne reflète pas la dispersion réelle du serveur : il s'agit uniquement d'une indication de mouvement/recul.

Les quatre segments sont repositionnés seulement quand leur rayon arrondi change (et pas plus souvent que toutes les 45 ms), via le RenderStepped existant. Aucun Tween ni nouvel événement réseau. En ADS, les quatre barres laissent place à un point central discret et cerclé ; le sniper conserve sa lunette. Les tests Luau simulent 3 600 images et cinq armes, puis la CI vérifie le câblage.

À vérifier en moteur : emplacement du point ADS avec les mires, comportement sur très petits écrans, lisibilité dans les hautes lumières et absence de gêne dans les duels. Aucune métrique FPS réelle n'est affirmée.


## Robustesse caméra / respawn / ADS — 10 novembre 2026

- Correction : le FOV de la caméra remplacée par Roblox reprend maintenant
  systématiquement la valeur de la visée du **vrai équipement actif**.
  Une nouvelle caméra pendant le zoom sniper ne rétablit plus le FOV standard.
- Correction : chaque réapparition annule l'état ADS précédent, même si le joueur
  rééquipe la même arme. Le HUD, la lunette et le zoom ne peuvent plus persister
  après une mort ou un respawn.
- Correction : absence temporaire de Workspace.CurrentCamera n'empêche plus la
  remise à zéro de l'état local, du HUD et du viewmodel.
- Politique client pure testée : 1 2000-samples simulated camera rebind, changement
  des valeurs de FOV, données invalides et équipement sans visée. Aucun impact
  sur les raycasts serveur, les dégâts, la cadence ou le réseau.
- À contrôler dans le moteur Roblox : se faire éliminer pendant l'ADS sniper
  et pistolet, réapparaître, changer de caméra et d'arme, vérifier le FOV
  et le réticule sur Android et PC.


## Précision compétitive : premier tir et rafales (10 novembre 2026)

Un défaut identifié dans le combat : les tirs du fusil AR-24 utilisaient
toujours le même cône de 1,1°, même après une pause. À longue distance,
cela rendait le premier tir aléatoirement imprécis. Correction côté serveur :
le premier tir AR-24 utilise un cône de 0,17°, puis les tirs successifs
élargissent le cône de 0,23° par coup jusqu'à la limite préexistante
de 1,1°. Une pause d'au moins 0,38 s réinitialise la précision.

Le fusil à pompe conserve sa dispersion fixe de huit plombs et les trois
autres armes leurs réglages existants (pistolet et sniper à 0°).
Le serveur gère seul cadence, timestamp, nombre de tirs de la rafale,
dispersion et dégâts. Les tirs rejetés n'augmentent pas le bloom. Une mort
ou une nouvelle manche réinitialise le compteur; changer d'arme pendant une
rafale ne falsifie pas les délais de tir. Aucun nouveau remote, aucun
raycast ni instance; le réticule client reste indicatif, pas une promesse
sur le point exact d'impact du RNG côté serveur.

Tests Luau : premier tir, sixième tir, pause, changement de cadence, armes
non concernées, horloge/paramètres invalides, 50 000 coups simulés;
contrat Python vérifiant le chemin d'admission puis le raycast.
Validation en moteur restante : 50, 100, 200 studs sur cible,
tir par tap-fire vs automatique, recul ressenti et latence Android/PC.


## ADS server-side validé — 10 novembre 2026

La visée n'est plus seulement un zoom local : un événement dédié SetAiming
(10 par seconde, capacité 8) annonce l'intention de viser. Le serveur enregistre
l'arme et le personnage, puis ne valide le bonus qu'après 140 ms de visée.
Le client ne décide jamais des dégâts, du cône, du temps ou de la cible.
Le bonus est suspendu lorsque le serveur constate sprint, glissade, wallrun,
boost, saut ou vitesse horizontale supérieure à 23 studs/s.

- AR-24 : cône réduit de 30 % par rapport au bloom de rafale serveur.
- Shotgun B-8 : cône des huit plombs réduit de 14 %.
- Pistolet et sniper (0 dispersion) : réglages inchangés; couteau non concerné.
- Réinitialisation à la désactivation, au changement d'arme, au respawn et
  au démarrage de manche. Une visée conservée pendant le countdown est
  réannoncée côté client lorsque la manche passe en LIVE.
- Le sprint volontaire annule la visée locale. Toutes les réductions sont
  calculées uniquement après admission du tir, sans raycast ou boucle ajoutés.
- Tests : 40 000 tirs de simulation, paramètres invalides, mobilité, délais,
  limites de fréquence, et contrats client-serveur.

Essais restant à effectuer dans Studio puis Android : tir rafale et contrôlé,
ADS après sprint, saut, réapparition et changement d'arme; vérifier la
latence ressentie et la précision à moyenne et longue portée.


## Mode duel 1v1 — première version intégrée (10 novembre 2026)

**Mode volontaire et jouable** : deux utilisateurs connectés sur un même
serveur appuient chacun sur « JOIN 1v1 DUEL ». Si les deux sont prêts au
démarrage du prochain match, le serveur choisit DUEL au lieu de FFA.
Le FFA avec bots reste la valeur par défaut; aucun duel automatique
n'interrompt les joueurs qui ne l'ont pas choisi.

- Manches séparées de 80 s, victoire du duel au premier à cinq manches.
  Une mort clôt la manche; double KO = égalité. À la fin du temps,
  le pourcentage de vie détermine le gagnant, égalité si identique.
  Après 24 manches sans vainqueur à cinq, la série est nulle.
- Réapparitions réelles et téléportation sur deux points opposés, inversion
  des côtés à chaque manche. Pause de 7 s (prolongée si le personnage n'a
  pas encore respawn), restauration de la vie, des chargeurs et des états
  serveur avant chaque reprise. Aucune manche à sens unique lancée avant
  que les deux Humanoids soient disponibles.
- Les quatre bots sont retirés immédiatement; les nouveaux sont empêchés
  de naître pendant le duel. Un combattant extérieur ne peut pas tirer ni
  subir des dégâts des deux participants.
- L'arrivée d'un troisième joueur annule la série sans offrir de fausse
  victoire; un départ de l'un des deux constitue un forfait.
- Le mode et les scores sont publiés par le serveur; le bandeau et l'écran
  de résultats affichent les manches gagnées, pas des éliminations fictives.
  Les joueurs peuvent préparer une revanche au prochain cycle de match.
- Le matchmaking entre serveurs **n'est pas fourni** : seuls deux joueurs
  réunis dans la même instance peuvent lancer cette première version.
  Les tests de logique et le build Rojo ne remplacent pas un essai Roblox
  sur deux vrais clients.


## 1v1 : anti-blocage des manches et fair-play (10 novembre 2026)

Le mode duel ne doit plus tomber sur les points de spawn FFA ou tourner
indéfiniment pendant les pauses :

- **Points opposés prévalidés ensemble** : six paires d'emplacements séparés,
  avec alternance A/B des côtés d'une manche à l'autre. Avant de déplacer
  le premier joueur, le serveur vérifie les douze points contre la géométrie
  solide tout en ignorant les deux avatars transitoires. Si aucune paire
  sûre n'existe, la manche ne démarre pas (pas de spawn FFA aléatoire).
  Une simulation Luau explore 4096 masques de collision x 8 manches.
- **Attente bornée à 20 secondes** : en cas de réapparition manquante ou de
  géométrie obstruant tous les points, le serveur termine la série avec
  le motif SPAWN_TIMEOUT sans déclarer de faux vainqueur ni laisser le
  serveur en pause permanente.
- **Consentement renouvelé** : les deux demandes « JOIN 1v1 DUEL »
  sont consommées au début de la série. Pour jouer une revanche, les
  deux joueurs doivent choisir de nouveau. Les requêtes adverses de
  préparation ne peuvent pas être activées en plein duel ou dans un
  serveur de plus de deux joueurs.
- **Équité** : les stations médicales sont désactivées pendant les 1v1,
  et leur prompt l'indique. Les forfaits, interruptions de lobby et
  erreurs de respawn ne créditent pas une victoire XP gratuite ; une
  vraie victoire à cinq manches reste récompensée.
- Les tests en CI vérifient les limites de temps, la sélection physique,
  la non-répétition des consentements, les remotes et l'attribution.
  Essais Roblox à deux vrais joueurs toujours nécessaires.


## Intro synchronisée 1v1 — préparation et départ équitable (10 novembre 2026)

Les points de départ sont maintenant suivis d'une séquence **DUEL_PREP**
de **3 secondes** avant chaque manche. Le serveur immobilise les deux
personnages, invalide les anciennes glissades/boosts et remet leurs
vitesses à zéro. Les commandes de mouvement offensives sont ignorées
pendant la préparation (les commandes d'arrêt restent permises).
La cadence des tirs et les dégâts restent désactivés, car seules les
manches LIVE autorisent le tir.

À la fin de la préparation, le serveur vérifie que les deux avatars
sont exactement ceux placés au départ et qu'ils sont vivants :
- Cas valide : les racines sont déverrouillées, les boucliers de spawn
  sont retirés au même tick, les armes réinitialisées, la manche devient LIVE.
- Respawn intervenu pendant le countdown : déverrouillage des anciennes
  références, retour à DUEL_BREAK et réessai dans le délai global borné.
- Lobby modifié : sortie contrôlée sans ancrage restant.
- Le client réutilise le MatchHud existant pour afficher un panneau métal
  en dégradé avec **3 / 2 / 1**, sans RenderStepped additionnel, et le
  score des manches reste lisible dans la bannière de match.

Le nouveau panneau n'est qu'une présentation : aucune source de temps,
dégâts ou d'autorité n'a été déplacée vers le client. Les scripts doivent
être vérifiés sur deux joueurs Roblox/Android, notamment le remplacement
de personnage pendant le compte à rebours.


## Pistolet et shotgun : pièces réellement liées aux mécanismes (10 novembre 2026)

- Le pistolet possède désormais un chargeur amovible visible et un
  talon de chargeur, animés ensemble pendant le rechargement.
- La culasse du pistolet entraîne sa fenêtre d'éjection et son extracteur
  au lieu de laisser ces pièces fixes et visuellement décalées.
- La pompe du shotgun entraîne également tout le bras de soutien gauche :
  la main n'a plus l'air de flotter à travers la pièce mobile.
- Les trois mécanismes réutilisent la **seule boucle RenderStepped**
  du viewmodel. Aucun nouvel événement réseau, hitbox, objet physique
  ou changement de munitions/dégâts côté serveur.
- Les contrats statiques et la compilation sont vérifiés en CI; les
  animations doivent aussi être contrôlées visuellement dans Roblox Studio.


## Correctifs competitifs du duel : identite du combattant et boost

- Chaque manche conserve la reference exacte des deux characters Roblox
  en LIVE. Une reapparition inattendue ne donne pas une deuxieme vie
  dans la manche : la nouvelle incarnation est comptabilisee comme hors
  combat, sans ressusciter le combattant initial.
- La preparation restaure le carburant complet du boost pour chaque
  joueur et remet a zero les delais de slide/boost, en plus des vitesses.
- Tests de logique Luau sur les references, les remplacements, les
  donnees de sante invalides et controles Python sur les ressources.


## Retours de manches 1v1 cote joueur

Les manches montrent maintenant le score dans le sens du joueur local,
sous la forme YOU 2 : 3 RIVAL (plutot qu'un score A/B anonyme).

Chaque fin de manche publie un resultat serveur strictement type :
A, B ou DRAW. Le MatchHud affiche alors ROUND WON, ROUND LOST ou
ROUND DRAW selon l'identite reelle des participants, avant la
preparation suivante. Les informations sont effacees au debut de la
manche suivante et entre deux matchs. Aucune prediction locale de tir
ne peut modifier un resultat de duel.

La logique de readout possede un module Luau pur, un test executable
pour les deux perspectives et les entrées invalides, et des
verifications d'integration de MatchService/MatchHud dans la CI.


## Transition duel : spawns tardifs et interruptions bornees (10 novembre 2026)

- Un callback CharacterAdded differe ne peut plus deplacer un combattant
  deja engage en duel, ni renouveler son bouclier pendant le countdown.
  En mode DUEL, seul MatchService peut placer les joueurs.
- Les references des deux Player qui ont accepte le duel sont conservees.
  DuelRules.sameParticipants compare les instances reelles, sans
  dependance a GetPlayerByUserId pour les identites negatives Studio.
- La duree de recuperation de 20 secondes est cumulative sur toutes les
  tentatives de preparation ratees. Remplacer son Character durant 3-2-1
  ne renouvelle plus indefiniment le delai.
- La recompense de victoire est conditionnee a la presence effective du
  gagnant dans Players et utilise sa reference d'origine.
- Tests de logique Luau et contrats Python verifient les controles.


## HUD 1v1 : cinq marqueurs de victoire par camp

Le bandeau de match possède une petite jauge de dix segments :
cinq ambre pour les manches gagnées par le joueur local et
cinq bleu acier pour son adversaire. Tous les segments sont
créés une seule fois ; seuls les changements de score répliqués
par le serveur modifient leur couleur.

Le bouton JOIN 1v1 DUEL n'encombre plus l'écran lorsque le serveur
contient plus de deux joueurs ou lorsque l'introduction de partie
est ouverte. Il reste accessible pendant les FFA avec un ou deux
joueurs, et au moment de demander une revanche.

Le bandeau conserve une largeur maximale de 340 px, gagne 10 px
en hauteur pour les jauges, et n'ajoute aucune boucle RenderStepped,
requête réseau ou instance Roblox lors de chaque mise à jour.


## Effets de combat : ricochets physiques cosmetiques et confirmations fatales

- Les impacts metal, bois, verre, terre et beton utilisent desormais des
  trajectoires individuelles : chute quadratique, rotation du fragment
  et scintillement pour les etincelles. La trajectoire est calculee sur
  les Parts deja alloues par le pool de VFX, jamais par des projectiles
  physiques, des RemoteEvents supplementaires ou des Tweens par impact.
- L'etincelle metallique reste breve et vive ; les eclats de verre
  pivotent et scintillent ; bois, beton et terre tombent plus vite.
- Une elimination *confirmee par le serveur* affiche en plus une
  expansion annulaire 3D face a la camera, par recyclage du meme pool.
  Cette couronne n'apparait pas avec le preset ECO.
- Le nouveau profil purement Luau est couvert par les tests de materiaux,
  les limites de deplacement et les budgets. Le volume de Parts reste
  limite par TransientFxPool.cap (24/48/72 Android).


## B-8 shotgun : cartouches, boitier et rechargement synchronise

- Le fusil a pompe B-8 presente deux douilles de 12-gauge sur le
  porte-cartouches, chacune avec son culot dore distinct.
- Son boitier comprend desormais un port d'ejection droit et
  une trappe inferieure de chargement. Les douilles expulsees
  utilisent le port comme ancre et le moment mecanique de pompe
  existant (39 centiemes apres le tir).
- Pendant le rechargement confirme par WeaponFeedback Ammo,
  une cartouche mobile est presentee puis inseree dans le boitier.
  Elle est masquee immediatement lors de l'annulation, d'un
  changement d'arme et en preset ECO. Animation purement locale
  et cosmetique : les six munitions et la duree de 2,55 s
  restent entierement determinees par WeaponService.
- Aucun nouvel appel reseau, Part genere a chaque cartouche,
  Raycast ni boucle RenderStepped. Les 8 elements supplementaires
  du premier-personnage sont detruits/recrees seulement au changement
  de viewmodel. Un test de 10 000 positions verifie la trajectoire,
  le bornage, la visibilite et le comportement du preset ECO.


## Ecran de defaite : information adaptee au mode duel

- En FFA, le joueur conserve son compte a rebours de reapparition
  et l'indication du bouclier de spawn.
- En 1v1, un adversaire elimine ne voit plus le message trompeur
  REDEPLOY IN : le panneau indique AWAITING ROUND RESULT puis
  NEXT BOUT IN, avec le verdict serveur (manche perdue ou egalite).
- Une unique interpolation Tween de 0,26 seconde affiche le panneau.
  Le Tween est annule et le panneau est reinitialise au changement
  de Character, sans accumulation d'effets ni de boucles de frame.
- La logique texte est testable hors de Roblox et est couverte par
  une suite Luau et les contrats de branchement mobile.


## Precision des silhouettes : AR-24 et fusil de precision

- Le fusil d'assaut AR-24 possede une deflection d'ejection en WedgePart,
  un selecteur cylindrique, un bloc des gaz metallique, six ouvertures de
  ventilation et trois dents sur le rail superieur. Les visees existantes
  et les axes de tir serveur ne changent pas.
- Le fusil de precision obtient deux bagues cylindriques de lunette,
  un oculaire metallique et un vrai levier de culasse termine par
  une boule. Le levier et la boule suivent la courbe de recul mecanique
  deja utilisee par la culasse, sans nouvelle boucle d'animation.
- Toutes les formes sont uniquement locales et non collidables, adaptees
  aux couleurs de finition de l'operateur. Les details ne s'allouent
  qu'a l'equipement du viewmodel, pas aux tirs.
- Les contrats de presentation imposent le maintien d'une seule
  connexion RenderStepped et verifient les pieces ajoutees.


## Pistolet et couteau : details fins avec LOD automatique

- Le pistolet possede desormais sa deuxieme plaquette de crosse,
  sa bague de bouche cylindrique, son cache de rail et sa securite
  de detente. Les configurations plus riches revelent des vis
  de fixation et des stries arriere/avant du bloc-culasse ; toutes
  les stries suivent le vrai mouvement du slide lors du tir.
- Le couteau comporte un pommeau renforce, des plaquettes de
  prise en main, des rivets, une gorge longitudinale sur la lame
  et des encoches de dos en configuration haute qualite.
- Le module de donnees WeaponDetailPlan ajoute en mode ECO
  seulement quatre details par arme ; sur Android BALANCED dix
  details au pistolet et neuf au couteau ; en QUALITE / ordinateur
  jusqu'a quinze et quatorze. Aucun ajout de boucle RenderStepped,
  d'envoi reseau ni de physique.
- Les couleurs s'adaptent aux finitions de carriere deja acquises.
  Le niveau de detail des pieces est choisi lors de l'equipement :
  apres avoir change de preset graphique, re-equiper l'arme applique
  le nouveau niveau sans ralentir chaque frame du combat.
- Test Luau des tailles, materiaux, formes, unicite de chaque piece
  et de 25 000 consultations de plans caches ; contrat Python
  de cablage et de cycle d'animation.


## Presets graphiques en direct : LOD du pistolet et du couteau

Le joueur peut passer de ECO a BALANCED puis QUALITY au milieu
d'une manche. WeaponVisuals conserve les pieces toujours utiles,
ajoute les details desormais autorises et detruit uniquement celles
qui sont retirees en descendant de qualite. Le traitement n'a lieu
qu'au signal de changement de preset graphique, jamais par frame.
L'arme equipee, son rechargement, le recul et la visee ne sont pas
reinitialises. Les couleurs et finitions de progression sont appliquees
aux nouvelles pieces. Les listes des differentes qualites partagent
les memes definitions de pieces pour garantir leur identite.


## Armes longues : détails adaptatifs sans surcharge Android (10 novembre 2026)

- L'AR-24, le B-8 et le sniper utilisent désormais le plan de détails local
  `WeaponDetailPlan`, comme le pistolet et le couteau.
- Preset ECO : **zéro pièce ajoutée** sur les armes longues. BALANCED tactile :
  **six détails** sur l'AR-24 et **cinq** sur chaque B-8/sniper. QUALITÉ ou
  ordinateur : **douze** sur l'AR-24 et **onze** sur chaque B-8/sniper.
- Plaques de boîtier, ferrures, bagues, supports de lunette, inserts de crosse
  et fixations distinctes rendent les silhouettes moins uniformes. Les nouveaux
  détails restent fixés sur les parties statiques : ni la pompe, ni la culasse,
  ni le levier d'armement n'ont de pièces flottantes.
- Passage ECO/BALANCED/QUALITY en match : ajout et retrait uniquement au
  changement de preset, sans changer l'arme, les munitions, le recul ou la
  logique serveur. Le changement de preset en visée sniper conserve les
  nouveaux détails invisibles pendant l'affichage de la lunette.
- Plans mis en cache, ordre stable d'un tier à l'autre ; aucun RemoteEvent,
  RenderStepped supplémentaire, rayon, collision ou asset payant.
- Validation automatisée : tests Luau et contrats d'intégration Python, plus
  build Rojo. **L'aspect et le FPS restent à mesurer dans Roblox Studio/Android.**
  Les maillages PBR véritablement intégrés sont toujours la priorité pour
  atteindre une qualité visuelle comparable à RIVALS.


## Synchronisation caméra et armes en première personne — 11 novembre 2026

- La caméra native Roblox se met à jour à `Enum.RenderPriority.Camera`. Le traitement local du roulis en slide/wallrun et du FOV passe **ensuite** à priorité Camera + 1, puis la pose du modèle d'arme est calculée à Camera + 2. Un ancien `RenderStepped:Connect` sans priorité pouvait placer l'arme à la position de la frame précédente lors de rotations rapides Android / manette / souris.
- Le rendu de l'arme conserve sa seule boucle existante : aucun deuxième callback, RemoteEvent, raycast, asset ou coût réseau. La direction du tir, les dégâts et les hitboxes serveur restent inchangés.
- Seules les interpolations cosmétiques (sway, bob, ADS, rechargement) bornent désormais leur pas à **50 ms** lorsqu'une frame dure anormalement longtemps. Les expirations VFX et la récupération du recul continuent d'utiliser le temps réel.
- Les tests Luau vérifient les deltas normaux / invalides / saccades ; le contrat d'intégration vérifie l'ordre explicite des deux callbacks et les quatre usages du pas borné.
- **Validation en moteur encore nécessaire :** rotations rapides Android 30/60 FPS, cadrage ADS mires PBR, wallrun avec caméra inclinée, retour après freeze, 100 tirs en continu et comparaison frame P95/P99 avant/après sur un téléphone réel. Le CI vert ne constitue pas une mesure FPS Roblox.


## FX alignés sur les armes PBR et le rendu caméra final — 11 novembre 2026

Auparavant les flashs de tir locaux et les douilles AR/pistolet étaient émis à l'instant de l'input, tandis que la mise à jour du modèle en première personne attendait le RenderStep suivant. Les douilles pompe/verrou sortaient aussi avant la mise à jour de la pose du modèle. Sur les rotations rapides et sous 30 FPS, l'effet pouvait donc être placé à la position précédente du canon ou du mécanisme, même avec les nouveaux sockets Blender calibrés.

- **Nouveau chemin unique** : après caméra native, mouvement de caméra IRON YARD et animation de toutes les pièces du viewmodel, le même RenderStep crée le flash local et/ou la douille exigible depuis la position courante de leurs sockets.
- **Priorité réactivité** : le son, le tracer de visée et les requêtes de tir restent immédiats, seul le flash visuel attend la pose 3D de l'image courante. Pas de changement du raycast, des hitboxes, de la cadence, du PBR, du rythme serveur ou de la publication publique.
- **Gestion des blocages** : pas de flash vieux de plus de 170 ms ni de douille en retard de plus de 180 ms après un freeze Android, ni de douille/flash d'une arme quittée. Les coups de fusil automatiques supplantent volontairement une vieille douille en attente plutôt que de gonfler la liste VFX.
- **Budget** : une seule boucle RenderStep préexistante, aucune instance réseau, aucun raycast ni allocation par frame supplémentaire ; les effets restent gérés par le pool local déjà limité (ECO désactive les douilles).
- **Tests** : régressions Luau horaires immédiats/différés, retards, changement d'arme, invalides et contre-ordre dans le contrat d'intégration, compilés en CI.
- **À confirmer dans Roblox** : tir continu AR/PC/Android, rotations rapides 30/60 FPS, mires ADS PBR, quatre bots, coup de shotgun puis switch immédiat, sniper après verrou, et framerate P95/P99.


## Animation manuelle de recharge et support PBR (11 novembre 2026)

- **AR-24** : l'intégralité du bras gauche (avant-bras, manche, gant, protections) quitte progressivement le garde-main pour rejoindre le chargeur physique indépendant, suit son extraction verticale puis revient à sa prise initiale. Les pièces PBR et le modèle procédural utilisent la même chronologie et la même autorité de rechargement serveur.
- **B-8** : la main de soutien se déplace depuis la pompe vers la cartouche visuelle déjà animée et suit son insertion de 27 % à 74 % de la recharge. Elle retourne ensuite vers la pompe. Pendant une recharge confirmée, la pompe ne doit pas entraîner la main comme lors du cycle de tir. En mode ECO, le mouvement est atténué car la cartouche facultative n'est pas affichée.
- **Interruption et synchronisation** : la nouvelle pose du bras est amortie par interpolation sur la boucle visuelle déjà existante. Un refus/arrêt serveur fait revenir le bras sans téléportation. Changement d'arme réinitialise le bras; échange tardif entre Part et PBR/LOD sauvegarde les trois composantes d'animation.
- Aucun changement de cadence, munitions, dégâts, collisions, serveur de tir, input, réseau ou cycle RenderStep. La politique Luau pure n'alloue aucune table ni Instance par image. Tests : trajectoires, bornes, ECO, invalides, interruption et échange LOD.
- **Contrôle moteur obligatoire :** vérifier le chemin spatial du gant gauche et du chargeur Blender en ADS/hip-fire à 30 et 60 FPS Android, recharge interrompue, interruption par changement d'arme, basculement PBR LOD, visibilité des cartouches ECO/QUALITY. Pas de preuve visuelle moteur à ce stade.


## Pistolet et sniper — gestes de recharge et verrou (11 novembre 2026)

- **Pistolet** : une seconde main locale, auparavant absente des deux viewmodels PBR et Part, est désormais créée au même point d'ancrage. Elle reste masquée au repos et devient progressivement visible pendant la recharge confirmée par le serveur. Le fallback procédural suit le chargeur réellement animé ; le pistolet PBR de la version courante conserve son chargeur physiquement solidaire du corps et n'effectue qu'une vérification de prise, sans inventer d'extraction.
- **Sniper** : pendant le cycle du verrou déclenché par le tir, le gant, l'avant-bras, le bracelet et la manche de la main droite suivent la cinématique mécanique existante. Le geste est absent pendant la recharge ou la visée optique où l'arme est masquée. Aucun second RenderStep, timer ni modification serveur.
- **Interruption** : la visibilité de la main de pistolet est annulée immédiatement si la recharge est arrêtée par le serveur. Les positions reviennent progressivement à la normale et le changement d'arme réinitialise l'état.
- **Contrôles ajoutés** : valeurs bornées, trajectoires PBR/procédurales distinctes, main cachée hors recharge, absence de geste sniper sous lunette, validation par Luau et contrats d'intégration. Reste à réaliser un contrôle en jeu (Studio/Android 30/60 FPS) et mesurer le P95/P99.



## Verrou de précision en quatre phases — 12 novembre 2026

Le sniper original PBR et le fallback procédural utilisaient auparavant un
seul mouvement triangulaire pour la culasse et la main. Le rendu client
emploie désormais une chronologie mécanique plus lisible : déverrouillage
de la poignée (0,17–0,25 s), recul (0,25–0,43 s), retour de culasse
(0,43–0,56 s) puis verrouillage (0,56–0,66 s). L'éjection locale de la
douille reste calée sur **0,43 s**, au recul maximal, dans la boucle
RenderStep existante déjà synchronisée avec la caméra.

La poignée, le levier et le verrou PBR se déplacent ensemble, tandis que
la main droite suit les deux degrés d'animation (élévation puis traction)
et reste masquée avec l'arme pendant la visée optique. En cas de recharge
confirmée par le serveur, le cycle cosmétiques de tir est supprimé.
Aucune modification de cadence réelle, munitions, raycast, dégâts, FOV,
configuration des assets, requête réseau ou physique.

Tests Luau : neuf repères de phase, trajectoires bornées à 900 échantillons,
correspondance avec le délai de douille, valeurs invalides et interruption
par reload. Contrat Python d'intégration garantissant les mêmes courbes
pour le bolt importé et la main. Reste à mesurer sur Android/Studio :
visibilité et alignement des gants et de la poignée PBR à 30/60 FPS,
aucune gêne ADS, retour après chute de fréquence.



## Pistolet PBR — annulation de recharge sans téléportation et coût Android (12/11/2026)

La version 14 pouvait replacer le chargeur PBR immédiatement à sa prise
initiale lorsque le serveur annulait la recharge, alors que la main gauche
continuait son interpolation. Cela provoquait une désynchronisation visible
et pouvait faire apparaître une main seule. Le chargeur utilise désormais le
**même filtre temporel exponentiel** que la position du gant et l'opacité
du bras de soutien. À 30/60/120 FPS la transition a la même dynamique
en temps réel, et un hitch Android est borné à 50 ms par passe cosmétique.

Un bras de pistolet complètement invisible n'a pas besoin que ses six
pièces transparentes soient déplacées à chaque image. Les six CFrame
concernés sont donc ignorés tant que l'opacité est à 100 %, puis rétablis
dans la frame où la main redevient visible. Les pièces restent sans collision,
sans requête physique ni ombre : aucun changement de gameplay.

Les deux valeurs d'interpolation sont conservées lors des mises à jour
tardives PBR/LOD et réinitialisées sur un véritable changement d'arme.
Tests Luau : équivalence 30/60/120 FPS, annulation sans snap,
arguments invalides ; contrat d'intégration d'absence de callback
supplémentaire et test de conservation de l'état entre LOD.
Contrôle de rendu 30/60 FPS sur Android toujours nécessaire.



## ADS / recharge cohérentes et indépendantes du FPS — 12 novembre 2026

Un ancien comportement pouvait conserver la visée ADS et l'overlay de
lunette sniper pendant une recharge pourtant confirmée par le serveur.
Désormais, **seul le message Ammo validé pour le bon weaponId et epoch**
met fin à la visée (HUD, FOV et animation), et interdit de ré-entrer
en ADS jusqu'à la fin de la recharge. Un simple clic de demande
ReloadWeapon ou un refus (magasin plein, délai) ne désactive pas la visée.
Les snapshots d'une autre arme et les messages refusés par FireEpochPolicy
sont ignorés. Un message répété ne déclenche pas un deuxième SetAiming.

Le fondu ADS, l'atténuation de recul/mouvement de la vue et le retour
de recharge utilisent la même interpolation exponentielle bornée que
la main gauche/chargeur. Tests exécutables à 30, 60 et 120 FPS,
simulations de snapshots répétés et validations de cablage.
Aucune autorité de tir, dégâts, munition, raycast, FOV serveur ou
RemoteEvent nouveau. La qualité visuelle et la mesure Android restent
à vérifier en moteur.


## Scope optique sniper : suppression des transformations invisibles — 12 novembre 2026

Lorsque le joueur vise avec la lunette, le HUD optique masque intégralement
l'arme. Jusqu'à la version 16, le rendu recalculait et écrivait malgré tout
chaque CFrame des matériaux PBR, mécanismes, gants et bras à **chaque image**
même sans tir. Le nouveau filtre `ViewmodelRenderPolicy.skipHiddenSniper`
évite cette étape tant que le modèle est effectivement masqué,
qu'aucune recharge n'est en cours et que les files de flash de bouche
et de douille différée sont vides.

**Sécurité du rendu :** les effets transitoires et marques d'impact
continuent à être mis à jour ; l'échange de LOD est toujours vérifié ;
les rafales/douilles doivent encore passer par le rendu de l'arme et
les coordonnées des sockets du frame courant. Avant de sauter les
CFrame invisibles, le système enregistre la caméra courante et amortit
le sway. La sortie de lunette n'hérite donc pas d'un vieux mouvement
de caméra, même après de grands balayages tactiles.

Aucune allocation, boucle ou connexion supplémentaire. Tests Luau
de la matrice des cas avec FX en attente, recharge confirmée et HUD
caché, plus contrat d'intégration vérifiant l'ordre des opérations.
Le nombre d'animations/écritures inutiles supprimées est vérifiable
dans le code ; aucun gain de FPS réel n'est annoncé sans mesure
Android Studio / MicroProfiler.


## Pool VFX : priorité des impacts confirmés et effets immobiles — 12 novembre 2026

Lors d'un tir nourri, l'ancien `TransientFxPool` choisissait le candidat
remplaçable au délai d'expiration le plus proche, **même si un effet de
dégâts confirmés / flash de tir important était actif alors qu'un débris
moins important restait visible**. La sélection applique désormais
d'abord la priorité la plus faible (1 débris, 2 tracer, 3, 4 confirmation
et flash local), puis l'expiration la plus proche **à priorité égale**.
Le plafond existant de 24/48/72 pièces tactiles et 80/96 sur ordinateur
demeure strictement inchangé ; aucune augmentation de charge graphique.

Autre coût inutile sur Android : les noyaux de flash, petites étincelles
immobiles et glints restent fixés au point de tir pendant leur courte vie.
Ils n'ont pas besoin d'interpoler et d'écrire leur CFrame chaque image.
Le pool calcule désormais **une fois à chaque émission** un booléen
`slot.moves` indiquant une cible, une trajectoire en arc, une chute
ou une rotation. Une pièce recyclée qui devient une douille ou un tracer
retrouve toujours l'animation ; seule sa position fixe est ignorée
lorsque l'effet est immobile. Taille, transparence, scintillement et
extinction des lumières continuent de s'actualiser normalement.

Tests Luau sur rafale prolongée, ordre de remplacement des quatre
priorités, égalité des priorités et changement de type du même slot.
Contrat Python d'intégration et Rojo. **Le gain réel en millisecondes
GPU/CPU reste à mesurer sur Roblox Android** : le code ne fournit pas
de benchmark de FPS réel.



## Flashes de tir différenciés et marques d'impacts matérielles — 12 novembre 2026

Les quatre armes PBR et les variantes procédurales partagent désormais
**quatre signatures de flash originales**, sans nouvelle texture ni asset
payant : le pistolet a une impulsion compacte, l'AR-24 un flash directionnel
court, le B-8 un panache plus large et incandescent, le sniper un flash
allongé. Les mêmes profils s'appliquent aux tirs vus chez les autres
joueurs et les bots dès lors que leur message serveur fournit l'ID
d'arme. Un ID non reconnu retombe sur le profil générique de l'AR ;
le couteau n'émet aucune flamme.

Les **cicatrices d'impacts** ne sont plus des disques de dimensions
identiques sur toutes les matières. Le métal reçoit une perforation
compacte aux reflets métalliques, le bois une empreinte allongée
comme une écharde, le verre une trace fine et la terre une dispersion
plus large ; béton/pierre conserve un cratère discret. Toutes les
dimensions, proportions et profondeurs sont bornées dans le module
`CombatVfxProfile` et réutilisent le `ImpactMarkPool` existant.

**Budgets inchangés** : ECO 0 ailette de flash, Android BALANCED 1,
Android QUALITY/desktop 2 ; aucun nouvel objet par frame, rayon,
transfert réseau, dégâts, gameplay ou connexion de rendu. Les tests
Luau couvrent toutes les matières et armes, y compris les ID inconnus,
et un contrat statique vérifie les branches de dessin.
L'esthétique PBR finale et les FPS doivent encore être contrôlés dans
Roblox Studio / sur Android réel.



## Éjection des douilles : trajectoires propres à chaque arme — 12 novembre 2026

Le rendu précédent utilisait une **même trajectoire de douille** (écart
latéral, chute et rotation) pour l'AR-24, le pistolet, le B-8 et le sniper,
indépendamment des mécanismes des armes. De plus, la cartouche rouge
du shotgun était affichée avec le matériau métallique des étuis en laiton.

Chaque arme possède désormais un profil original d'éjection depuis son
port physique, toujours après la position du viewmodel calculée pour
la caméra actuelle. L'AR projette les petits étuis rapidement vers la
droite, le pistolet les expulse plus près de la glissière, le B-8
rejette une **douille rouge en matériau polymère** plus lourde, et le
sniper libère le grand étui au recul maximal de son verrou (0,43 s).
Le B-8 conserve l'animation différée de pompe (0,39 s). Une retombée
gravitationnelle analytique est ajoutée aux arcs et rotations déjà
gérés par le pool, sans simulation physique ou collision.

Les quatre profils sont bornés par tests Luau : dimensions, directions,
matériaux, intensité de chute et délais. Le **même seul élément recyclé**
par douille demeure, avec les budgets existants ECO (aucune douille),
BALANCED Android (AR un tir sur deux) et QUALITY.
Le rendu réinitialise également la réflectance des pièces à chaque
réutilisation du pool pour éviter qu'une douille métallique ne rende
brillant un futur nuage de poussière. Aucune nouvelle boucle, aucun
objet réseau, aucune modification de dégâts ou de serveur.

L'alignement PBR des ports d'éjection et le résultat visuel à 30/60 FPS
restent à constater en jeu, faute de capture Roblox Studio/Android réelle.



## Armement du pistolet / levier AR après recharge confirmée (12/11/2026)

Le pistolet PBR et le fusil d'assaut possèdent déjà des pièces mobiles
(glissière, port d'éjection, levier). Elles ne bougeaient toutefois que
pendant les tirs, et pas au retour du chargeur plein. Désormais **seule**
une notification de munition du serveur attestant d'une transition
`reloading=true` vers `false` **avec augmentation du compteur validé**
déclenche un mouvement discret et complet (recul, maintien, retour)
de 320 ms de ces mêmes pièces. Aucune animation sur demande de
recharge refusée, interrompue, sur changement d'arme, ou après une
remise à zéro d'époque. Le B-8 et le sniper conservent les cycles
de pompe et verrou existants.

Les deux valeurs cosmétiques de référence (dernier compteur de munitions
et instant de fin de recharge) survivent aux hot-swaps LOD/PBR et
sont réinitialisées lors d'un véritable changement d'arme. Un mouvement
de tir simultané conserve sa priorité de course avec `math.max`.
Aucune nouvelle boucle, Instance, RemoteEvent, autorité de tir ou
son externe. Tests Luau couvrant les validations/refus et 320 phases
continues du retour en batterie. QA visuelle Android toujours requise.


## Chargeurs PBR détachables : extraction inclinée — 12 novembre 2026

Les chargeurs du pistolet PBR récent et de l'AR-24 adoptent un léger
basculement lors de leur extraction et réinsertion, en plus du déplacement
vertical existant. La pose est échantillonnée par une fonction Luau pure
`WeaponMagazinePose.sample`, sans nouvelle animation indépendante : elle
utilise exactement le `magazineDipBlend` synchronisé avec le gant de support
et le rechargement validé par le serveur. Le vieux modèle PBR du pistolet
sans chargeur séparé reste immobile. Aucun objet 3D, rendu par frame,
remote, dégâts ou mécanique de recharge n'est ajouté. Un test Luau
vérifie le début/fin, les limites, l'identité PBR/fallback et le modèle
hérité ; le contrat Python vérifie le branchement. Les effets visuels
réels et le FPS restent à mesurer dans Roblox Android/Studio.

## Build interne v131 — lisibilité compétitive et identité de visée (9 décembre 2026)

Quatre lots locaux, sans toucher aux dégâts, à la cadence, aux collisions, aux
spawns ou à l'autorité serveur. Aucun nouvel asset : uniquement la géométrie
Roblox native et les attributs déjà répliqués.

- **Tableau des scores complet.** Le serveur publie un roster séparé
  `IronYardRoster` (jusqu'à 20 lignes, noms UTF-8 bornés, entiers nettoyés,
  classement figé pendant RESULTS) tout en conservant le top 3 existant de
  `IronYardStandings`. Le client affiche un panneau centré avec rang,
  opérateur, éliminations et morts, ligne du joueur surlignée, top 3 accentué
  et bots grisés. Ouverture en **maintien TAB**, **maintien ButtonSelect** à la
  manette ou bouton tactile **SCORE** (≥ 480 px de large). Les vingt lignes
  sont créées une fois puis mutées ; aucun `RenderStepped`, aucun remote.
  Le 2v2 transmet les identifiants des deux coéquipiers pour que chacun
  reconnaisse sa ligne.
- **Réticule personnalisable.** `SET → CROSSHAIR` propose cinq couleurs
  (BONE, AMBER, MINT, CYAN, CRIMSON), trois écarts (TIGHT, STANDARD, WIDE) et
  un point central optionnel, avec aperçu et bouton BACK. La géométrie vient
  de `CrosshairStylePolicy`, pure et bornée ; le point ADS reprend la couleur
  choisie. Les attributs joueur survivent au respawn ; aucun réglage ne touche
  la dispersion, les tirs ou le serveur.
- **Fil d'éliminations enrichi.** `KillFeedPolicy` valide chaque payload,
  borne les noms, remplace les armes inconnues par `WEAPON` et distingue le
  kill local (vert), la mort locale (rouge) et le headshot (badge HS ambre).
  Le serveur ajoute les identifiants attaquant/cible et les drapeaux bot ;
  un bot ne peut jamais revendiquer un identifiant joueur. Les lignes restent
  limitées à 2 (mobile) ou 4 (PC) et se contentent de muter les textes.
- **Inspection d'arme (F).** Une enveloppe de 1,15 s fait pivoter l'arme en
  première personne sans masquer le réticule. `WeaponInspectPolicy` est pure,
  démarre uniquement au repos (pas de rechargement, visée, sprint ou menu) et
  annule immédiatement l'animation au tir, rechargement, visée, changement
  d'arme, sprint, mort ou fermeture du menu. Aucun recul, dégât ou munition
  n'est modifié.

**État honnête :** compilation Luau de toute la source, suites exécutables,
contrats statiques et build Rojo verts. Le lot n'est **pas publié** sur
Roblox et **n'est pas vérifié en moteur** : le rendu réel du panneau, la
lisibilité du réticule sur Android, le cadrage du fil, la vitesse perçue de
l'inspection et le FPS restent à observer en Studio et sur l'appareil du
joueur.

## Build interne v132 — podium de fin de manche et premier sang (9 décembre 2026)

Deux lots de mise en scène, sans modification des scores, dégâts, cadences,
collisions ou autorité serveur.

- **Podium FFA de fin de match.** Après une manche FFA terminée, un podium
  plein écran présente le top trois depuis le snapshot serveur figé
  `IronYardFinalStandings` : vainqueur au centre, deuxième et troisième sur
  les côtés, hauteurs et couleurs distinctes, nom, éliminations, badge **YOU**
  et mise en avant du joueur local ; le 2v2 conserve sa carte de duel dédiée.
  Les égalités de rang partagent la même
  hauteur, les bots restent grisés et la carte de résultats attend la fin du
  podium avant de s'afficher. Durée 3,4 s, respect de la réduction des
  animations, aucune écriture de score ni remote. `PodiumPolicy` est pure et
  bornée.
- **Premier sang.** La première élimination d'une manche affiche
  **FIRST BLOOD** dans la médaille de combat, avant les libellés de série.
  `CombatMedalPolicy` centralise désormais les paliers (élimination, headshot,
  DOUBLE / TRIPLE / MULTI-KILL, ON A ROLL, RAMPAGE, DOMINATING, UNSTOPPABLE) ;
  les paliers de série restent actifs au-delà du seuil au lieu de retomber sur
  le libellé générique. Aucun XP, dégât ou score supplémentaire n'est accordé :
  le premier sang est purement présentationnel et se réinitialise à chaque
  manche.

**État honnête :** compilation Luau, suites exécutables, contrats statiques et
build Rojo verts. Le lot n'est **pas publié** et **n'est pas vérifié en
moteur** : cadrage du podium sur Android, lisibilité des noms, chevauchement
avec les résultats et FPS restent à observer dans Studio et sur l'appareil.

## Build interne v133 — caméra d'élimination locale (9 décembre 2026)

- **Killcam court et autoritaire sur la source.** Quand le joueur local meurt,
  le serveur publie sur son personnage un instantané validé de la position de
  l'attaquant (`IronYardDefeatPosition`). Le client cadre brièvement l'attaquant
  depuis l'épaule de la victime, puis rend la main à la caméra Roblox.
- **Bornes et sorties propres.** Distance 1–300 studs, position finie et
  magnitude bornée, durée 1,6 s, approche lissée sur le premier tiers, respect
  de la réduction des animations, aucun démarrage en spectateur ou en practice.
  Toute réapparition, sortie de phase, entrée en spectateur ou destruction du
  script débinde le render step et restaure le type de caméra d'origine.
- **Aucune autorité ajoutée.** Pas de remote, pas d'écriture de score, de
  dégât, de spawn ou de collision. Le snapshot sert uniquement la présentation
  locale ; un attaquant éloigné ou corrompu est ignoré.

**État honnête :** compilation, suite Luau, contrat statique et build Rojo
verts. Le lot n'est **pas publié** et **n'est pas vérifié en moteur** : cadrage
perçu, transitions de caméra, spectateur 2v2 et FPS restent à observer en
Studio et sur Android.

## Build interne v134 — introduction versus des duels (9 décembre 2026)

- **Carte versus pendant DUEL_PREP.** Pendant la préparation d'un duel, une
  carte plein écran introduit les deux camps : noms réels (ou libellés TEAM A /
  TEAM B en 2v2), format 1v1/2v2, numéro de manche, arène, score courant et
  badge **MATCH POINT** lorsqu'un camp est à une manche du seuil.
- **Aucune donnée inventée.** Les identifiants, scores, manche et arène
  proviennent des attributs serveur déjà répliqués. Les noms introuvables
  retombent sur un libellé stable ; la politique pure `DuelIntroPolicy` borne
  les identifiants, les noms, les scores et le seuil.
- **Sortie propre.** La carte ne vit que pendant DUEL_PREP, dure au plus
  1,8 s (bornée par le temps restant), s'efface en LIVE, à l'ouverture d'un
  menu ou des réglages, et se nettoie à la destruction. Aucun remote, aucune
  écriture de score, aucun render step. Respect de la réduction des animations.
- **Empilement maîtrisé.** `DisplayOrder = 29`, sous la carte de résultats (30)
  et au-dessus du HUD de match, pour ne jamais masquer les résultats.

**État honnête :** compilation, suite Luau, contrat statique et build Rojo
verts. Le lot n'est **pas publié** et **n'est pas vérifié en moteur** :
lisibilité des noms sur Android, chevauchement avec la préparation, cadence
des transitions et FPS restent à observer en Studio et sur l'appareil.

## Build interne v135 — bandeau d'arsenal et série de kills (10 décembre 2026)

- **Bandeau d'arsenal sur PC.** Cinq cases compactes reprennent l'ordre
  autoritaire de `WeaponConfig.Order` avec la touche réelle (1–5) et un
  libellé court (AR, PISTOL, B-8, SNIP, KNIFE). L'arme équipée est accentuée
  en ambre, les autres restent discrètes. Construit une seule fois, mis à jour
  uniquement lors d'un changement d'arme, masqué en visée et absent sur
  tactile où la bande d'armes existante reste prioritaire.
- **Badge de série.** À partir de trois éliminations consécutives, le HUD
  affiche le palier de série (`ON A ROLL`, `RAMPAGE`, `DOMINATING`,
  `UNSTOPPABLE`) et le compteur exact, uniquement en LIVE. Il disparaît à la
  mort puisque le serveur remet la série à zéro. Aucun son, aucun remote,
  aucune écriture de gameplay.
- **Politiques pures.** `LoadoutBarPolicy` valide l'ordre, les libellés, les
  touches et les données hostiles ; `CombatMedalPolicy` fournit déjà les
  paliers de série. Les deux bandeaux sont construits une fois et ne créent
  aucun travail par image.

**État honnête :** compilation, suites Luau, contrats statiques et build Rojo
verts. Le lot n'est **pas publié** et **n'est pas vérifié en moteur** :
lisibilité du bandeau sur PC, chevauchement avec le nom d'arme et les
commandes, contraste du badge de série et FPS restent à observer en Studio.

## Build interne suivant — boucle SCRAP visible, aperçus et fiabilité (23 décembre 2026)

- **Récompense lisible.** `ScrapRewards` (pur, testé) fixe 5 SCRAP par élimination, 40 par victoire et 10 par manche terminée. `CombatAwards` crédite toujours via `ProfileService` et publie `IronYardRoundScrap`, remis à zéro à chaque manche. Les résultats affichent le gain et le solde total ; le hub affiche le solde et le nombre de contrats prêts à réclamer.
- **Boutique et collection.** L'aperçu 3D de l'AR-24 équipé montre le wrap et le charme actifs ; chaque article expose un nuancier de ses couleurs avant achat. `ArsenalPreview` accepte une taille optionnelle sans changer le gabarit de l'arsenal.
- **Contrats.** Noms FR/EN via `Contracts.label`, période QUOTIDIEN/HEBDO visible ; le hub ne montre plus les libellés anglais en français.
- **Fiabilité.** `ProfileService` réessaie le chargement (3 tentatives, 2 s puis 4 s) et refuse d'écraser un enregistrement plus récent déjà écrit. Les contrats statiques réticule et inspection d'arme sont réalignés.
- **État honnête.** Suites Luau, simulation hub, contrats statiques et compilation OK. Non vérifié en moteur Roblox : cadrage réel du ViewportFrame 540×130, lisibilité des nuanciers sur Android, affichage des résultats en 360 px de large, comportement DataStore réel en cas de panne.
- **Page caisses (complément du même jour).** Les caisses étaient servies côté serveur mais sans entrée dans le hub : la base expose désormais `CAISSES` (bouton 8), les deux crates avec prix, le nom du dernier objet tiré, le drapeau doublon remboursé (`IronYardLastCaseItem` / `IronYardLastCaseDuplicate`) et l'aperçu 3D. Vérifié en simulation hub et contrats ; à contrôler visuellement en Roblox (largeur du libellé dernier tirage, lisibilité des nuanciers).

## Build interne suivant — première session et inventaire de contenu (23 décembre 2026)

- **Accueil première session.** Le pied du hub, à l'ouverture pour un joueur dont l'XP carrière est à 0, affiche un rappel court : « NOUVEAU : joue une manche, gagne du SCRAP, dépense-le dans BASE ». Il s'efface dès la première XP gagnée et reste compatible des trois périphériques.
- **Inventaire prouvé.** Nouveau test `test_content_catalog.luau` : 8 armes avec types, dégâts, têtes, cadences, portées et chargeurs tous distincts ; 5 arènes (FREIGHT YARD, SORTING BAY, FOUNDRY, SKY DEPOT, DRY DOCK) avec libellés uniques et rotations `DuelSpawnPlan.options` valides.
- **État honnête.** Suites Luau, simulation hub, contrats et compilation OK. La lisibilité réelle du rappel d'accueil sur mobile et la navigation manette complète du hub restent à vérifier dans Roblox.

## Build interne suivant — résultats Gun Game et signature sonore des arènes (23 décembre 2026)

- **Résultats Gun Game.** Le snapshot final porte `mode = "GUN_GAME"` et le palier atteint par chaque humain (`GunGameService.stageOf`). L'écran de résultats affiche le titre dédié, la colonne `PALIER x/7` et la ligne personnelle avec le palier ; le vainqueur reste celui du serveur.
- **Réverbération par arène.** `YardStyle.reverb` mappe YARD, SORTING, FOUNDRY, SKY et DOCK vers cinq réverbérations Roblox natives (`ParkingLot`, `StoneRoom`, `Hangar`, `Mountains`, `Quarry`), appliquées localement par `EnvironmentLighting` sur changement d'arène. Aucun asset, remote, raycast ou travail par frame.
- **État honnête.** Compilation, `test_yard_style`, `test_gun_game`, contrats et identité visuelle OK. À écouter/voir en Roblox : rendu du titre et des colonnes sur mobile, perception de la réverbération entre arènes (et absence de gêne sur les tirs).

## Build interne suivant — navigation du hub simulée et correctif boutons (23 décembre 2026)

- **Correctif réel.** La fabrique `button()` du hub ne retournait pas son bouton : les pages contrats, passe et caisses appelaient `b.Name = ...` sur `nil` et auraient planté à l'ouverture en jeu. `button()` retourne désormais le bouton, et la simulation étendue couvre accueil → base → caisses → contrats → boutique → collection → classement → retour.
- **Preuves.** `test_operator_hub.py` vérifie les titres des pages, l'envoi `open` vers `SalvageCrate` et les retours ; compilation et contrats OK. Le rendu réel et la navigation manette restent à contrôler dans Roblox.

## Build interne suivant — accès direct à la base au clavier et à la manette (23 décembre 2026)

- **Raccourci Base.** Depuis l'accueil du hub, la touche **B** (clavier) ou **X** (manette) ouvre directement la base ; le bouton tactile existant reste inchangé et les indications de périphérique mentionnent le raccourci. Aucun conflit avec les autres commandes hors de la page d'accueil.
- **Simulation.** `test_operator_hub.py` couvre base → caisses → contrats → boutique → collection → classement → retours, puis l'ouverture de la base par ButtonX et par B. Compilation et contrats OK ; navigation manette complète et lisibilité restent à vérifier dans Roblox.

## Build interne suivant — résultats de manche et contrats HUD responsive (23 décembre 2026)

- **Zone sûre mobile.** L'écran de résultats de manche utilise désormais `CoreUISafeInsets` comme les autres HUD interactifs ; son `UIScale` existant (`min(viewport.X/470, viewport.Y/416)`, borné 0,54–1) et celui du podium (0,5–1) sont verrouillés par le contrat HUD mobile, ainsi que le plafond 340×80, le `UIScale` du panneau de score, ses trois troncatures `AtEnd` et sa réaction aux changements de taille.
- **Portée honnête.** Ces vérifications sont statiques et locales : elles garantissent la présence des mécanismes de mise à l'échelle et de troncature, pas leur rendu perçu. La lecture réelle à 1080p et sur Galaxy A52 reste dans la recette Roblox.

## Build interne suivant — politique HUD pure et testée (23 décembre 2026)

- **Module pur `HudFit`** : regroupe les trois calculs de mise à l'échelle (panneau de score, résultats de manche, podium), consommé par `MatchHud`, `RoundResults` et `Podium`. Le plancher du panneau de score passe de 0,45 à 0,6 pour garder un texte lisible sur écran étroit.
- **Test `test_hud_layout.luau`** : exécuté pour 7 largeurs (320 à 1920) et 5 viewports (360×780, 780×360, 844×390, 1280×720, 1920×1080). Vérifie que le panneau de score tient dans la largeur, que son titre reste ≥ 9,6 px et son détail ≥ 7,2 px, que les résultats (434×392) et le podium (700×430) mis à l'échelle tiennent dans chaque viewport, et que l'échelle vaut 1 en 1920×1080.
- **Portée honnête.** Il s'agit de géométrie calculée localement, pas d'une capture d'écran en moteur : le rendu perçu à 1080p et sur Galaxy A52 reste dans la recette Roblox.

## Build interne suivant — jeu solo contre l'IA (23 décembre 2026)

- **Règles solo.** `src/shared/SoloPlayPolicy.luau` autorise `FFA` et `GUN_GAME` dès un humain et plafonne les bots à 3 en solo (4 en multi). `BotService` et `MatchService` la consomment ; `IronYardSoloActive` est publié par le serveur. Le verrou `candidates < 2` de Gun Game est supprimé.
- **Présentation.** Le hub base affiche « FFA (SOLO VS IA) » et « GUN GAME (SOLO VS IA) » quand un seul joueur est présent, le pied de page indique « SEUL · BOTS ACTIFS », le HUD et les résultats ajoutent « SOLO VS IA », et la recherche de duel sans autre joueur guide vers `H` puis `B`.
- **Vérifications exécutées.** Compilation OK, 135 suites Luau CI sans échec, simulation hub OK, contrats solo/Gun Game/profil/parité/HUD mobile/traductions (288 entrées)/RemoteGuard/identité visuelle OK. Aucun test moteur Roblox : le ressenti 1 humain + 3 bots, la charge CPU et l'affichage mobile restent dans la recette manuelle.

## Build interne suivant — pipeline de rendu, IBL, ombres de contact et PBR étendu (23 décembre 2026)

- **Lumière et post-traitement.** `Lighting.Technology` passe à `Future` dans `default.project.json` ; `ArenaArt.applyLighting` crée `IronYardSky` (6 faces stock Roblox) et règle l'IBL ; `EnvironmentLighting` consomme `RenderPipelinePolicy` pour le tone mapping, le bloom (QUALITY desktop uniquement), l'atmosphère, `ShadowSoftness` et `SunRaysEffect` (QUALITY desktop uniquement).
- **Ombres de contact.** `ContactShadow.client.luau` entretient un pool de 8 parts visuelles locales (0 en ECO, 2 mobile, 4 desktop équilibré, 6 desktop qualité), raycasts locaux à 10 Hz maximum, aucune collision/requête/toucher, aucun coût serveur.
- **PBR.** Trois familles optionnelles (`yard_concrete`, `painted_metal`, `timber_crate`) ajoutées à la politique avec validation partielle sûre : les 3 familles existantes restent requises, les nouvelles ne s'activent que si leurs 4 cartes propriétaires sont présentes. Générateur/uploader passent à 6 familles, 24 images ; les IDs ne sont pas inventés et le fallback natif reste actif.
- **Limites honnêtes.** Roblox n'offre pas de TAA ni de motion blur par vélocité réglables par script ; aucun faux effet coûteux n'a été ajouté. Détail dans `docs/RENDERING_PIPELINE.md`.
- **Vérifications exécutées.** Compilation OK, 137 suites Luau CI sans échec, contrats rendu/PBR/identité visuelle/parité/HUD/traductions (288)/RemoteGuard/solo/profil OK, simulation hub OK, tests PBR Python (`test_world_pbr_pipeline.py`, `test_world_pbr_checkpoint.py`) OK. Aucune mesure FPS ni capture Roblox dans cet environnement : recette manuelle 1080p/Galaxy A52 requise, avec repli `ShadowMap`/`Voxel` documenté si le budget Android est dépassé.

## Mesure locale des temps de frame — sonde F3 (23 décembre 2026)

- `src/shared/FrameTimeStats.luau` : statistiques pures sur anneau fixe de 120 échantillons (P50, P95, P99, max, moyenne), rejet des valeurs non finies ou hors 0–1000 ms, budgets 16,7 ms bureau et 33,3 ms tactile.
- `src/client/PerfProbe.client.luau` : sonde locale activée/désactivée par `F3` ; aucune remote, aucune écriture serveur, une seule étiquette réutilisée mise à jour deux fois par seconde. La couleur passe du vert à l'orange quand P95 dépasse le budget.
- **Aucune mesure réelle n'a encore été exécutée dans Roblox** : les valeurs P95/P99 restent à relever manuellement en 1080p PC et sur Galaxy A52, en ECO/BALANCED/QUALITY, pendant environ 60 s de manche. La sonde mesure le temps de frame côté client, pas la latence réseau ni le temps serveur.
- Preuves locales : `scripts/test_frame_time_stats.luau` (`IRON YARD frame time stats: OK`), `scripts/check_perf_probe_contract.py` (`IRON YARD perf probe contract: OK`), compilation Luau complète.

## VFX — surfaces polymère, tissu/cuir, verre/glace (23 décembre 2026)

- `CombatVfxProfile` mappe `Plastic`/`SmoothPlastic`/`Rubber` vers `POLYMER` (éclats clairs, marque compacte, pas de poussière de béton), `Fabric`/`Leather` vers `SOFT` (éclats souples, pas de poussière dure) et `Neon`/`Ice` vers `GLASS` (reflets/éclats de verre).
- `WeaponVisuals.drawImpact` n’émet plus de nuage de poussière quand `surface.dust == false` ; `MovementContactAudio` et `MovementAudio` possèdent des profils POLYMER/SOFT pour éviter toute erreur d’index et conserver un son de pas/glissade discret.
- Budgets inchangés : mêmes pools, mêmes plafonds par preset, aucun nouvel asset, remote ou Instance par frame. Preuves locales : `test_combat_vfx_profile.luau`, `check_surface_vfx_contract.py`, contrats feedback/weapon OK, compilation OK. Recette Roblox à faire : impacts sur caisses plastiques, tissus, panneaux néon et glace, contrôle visuel et audio sur PC et Android.

## Modèles 3D — détails de viewmodel Marksman et Revolver (23 décembre 2026)

- `WeaponDetailPlan` ajoute les deux armes absentes des plans de détail : `Revolver` (4 pièces en ECO, 10 en BALANCED, 15 en QUALITY : dos de crosse, couronne de bouche, cache-poussière, sécurité de détente, panneaux de poignée, bandes de barillet, nervure supérieure, guidon, marteau, anneau de dragonne, sous-canon, encoches de mire) et `Marksman` (0/6/12, conforme au contrat long fusil ECO sans pièce permanente : incrustations de boîtier, attaches de garde-main, joue de crosse, collier de canon, renforts de crosse, rail supérieur, plaque de chargeur, rail de ventilation, talon de crosse).
- Les pièces restent dans les limites existantes (`size < 1`, noms uniques, cache par palier, aucune collision/requête/toucher, matériaux et rôles de finition existants). Le câblage `WeaponVisuals:_addDetailGeometry` / `_syncDetailTier` s’applique automatiquement aux deux armes.
- Preuves locales : `scripts/test_weapon_detail_plan.luau` (7 armes, budgets 0/6/12 et 4/10/15, ECO long fusil zéro, cache LOD), `check_weapon_presentation_contract.py`, compilation OK. Recette Roblox obligatoire : cadrage et occlusion des nouvelles pièces en ADS, changement de preset en manche, charge mobile ; aucun rendu moteur n’a été observé ici.

## Matériaux natifs des armes variantes (23 décembre 2026)

- `src/shared/WeaponVariantFinish.luau` (pur, testé) mappe les pièces des viewmodels procéduraux VectorSMG, Marksman et Revolver vers `SmoothPlastic` pour les éléments polymère/sombres (poignée, crosse, joue, fenêtre d’éjection, incrustation de culasse, cannelures) et vers `Metal` pour le boîtier, le canon, le barillet, le chargeur, les organes de visée et les accents. Auparavant `_buildVariant` forçait `Enum.Material.Metal` sur chaque pièce, ce qui rendait les poignées brillantes comme de l’acier.
- Preuves locales : `test_weapon_variant_finish.luau`, `check_weapon_variant_finish_contract.py`, `check_weapon_presentation_contract.py`, compilation OK. Recette Roblox : contrôle visuel des trois armes en ECO/BALANCED/QUALITY et compatibilité avec les finitions cosmétiques ; pas de validation moteur effectuée ici.

## Modèles 3D — plan de détail VectorSMG, 8 armes couvertes (23 décembre 2026)

- `WeaponDetailPlan` ajoute VectorSMG (0 pièce en ECO, 6 en BALANCED, 12 en QUALITY) : incrustations de boîtier, attaches de garde-main, talon de crosse, nervure de poignée avant, renforts de crosse teintés, rail supérieur, plaque de chargeur, collier de canon et pont de mire. Tous les viewmodels procéduraux des 8 armes disposent désormais d’un plan tiercé mis en cache.
- Preuves locales : `test_weapon_detail_plan.luau` (8 armes, ECO long fusil zéro, cache LOD), `check_weapon_presentation_contract.py`, compilation OK. Recette Roblox : cadrage VectorSMG en ADS, absence d’occlusion du réticule, changement de preset en manche et charge Android à vérifier en moteur.

## Ambiance d’arène — exposition, saturation et brume (23 décembre 2026)

- `src/shared/ArenaMoodPolicy.luau` définit cinq profils distincts et bornés (exposition ±0,08, saturation 0,95–1,06, densité 1,00–1,16, brume jusqu’à +0,06) appliqués par `EnvironmentLighting` par-dessus `RenderPipelinePolicy` : YARD neutre, SORTING plus frais, FOUNDRY chaud et poussiéreux, SKY plus clair, DOCK brumeux.
- Preuves locales : `test_arena_mood_policy.luau`, `check_arena_mood_contract.py`, `check_visual_identity.py`, `check_render_pipeline_contract.py`, compilation OK. Aucune capture ni mesure moteur : la cohérence visuelle des cinq arènes en ECO/BALANCED/QUALITY reste à vérifier dans Roblox.

## Animation — carte de finisher et mouvement réduit (23 décembre 2026)

- `src/shared/FinisherCardMotionPolicy.luau` (pur, testé) centralise les durées et l’amplitude de la carte de finisher : 0,25 s / montée 0,02 / maintien 2,4 s en mode normal, 0,01 s / sans glissement / maintien 2 s lorsque le mouvement réduit est activé.
- `FinisherCard.client.luau` lit `GuiService.ReducedMotionEnabled` sous `pcall` (repli mouvement normal si indisponible), réinitialise la position avant chaque entrée et consomme le plan ; aucun remote, aucune écriture de score.
- Preuves locales : `test_finisher_card_motion.luau`, `check_finisher_card_motion_contract.py`, compilation OK. Recette Roblox : affichage de la carte au RESULTS avec un finisher équipé, bascule du paramètre d’accessibilité, absence de clignotement si la carte est rejouée.

## Poussière de pas, de glissade et d'atterrissage (29 décembre 2026)

- `src/shared/FootstepDustPolicy.luau` (pur, testé) borne la couche cosmétique : budgets 0 en ECO, 2 (mobile équilibré), 3 (mobile qualité), 4 (bureau équilibré) et 6 (bureau qualité) sur un pool maximal de 8 parts ; intervalles d'émission 0,26 s (pas), 0,18 s (atterrissage) et 0,14 s (glissade) ; taille 0,30–1,60 stud, opacité 0,08–0,30 et durée de vie 0,30–0,90 s. Seules les surfaces meubles `STONE` et `EARTH` de `CombatVfxProfile.surfaceKind` soulèvent de la poussière ; métal, bois, verre, polymère et tissu restent propres et une matière inconnue n'est jamais devinée.
- `src/client/FootstepDust.luau` n'utilise que des `Part` locales : `Anchored`, sans collision, sans requête, sans toucher, sans ombre, sans lumière, sans `Tween`, sans `Debris` et sans réseau. Le budget est vérifié **avant** la moindre création : en ECO, aucune part n'existe. La part suit le contact réel du pas (`Humanoid.FloorMaterial`), sans raycast supplémentaire.
- `MovementAudio` publie le même cadencement que le mix audio (`contactListener` pour `STEP`, `LANDING` et `SLIDE`) : aucun second compteur de foulée n'est dupliqué. `init.client.luau` branche `FootstepDust.emit` et appelle `FootstepDust.step(now)` dans le pas caméra existant ; quand aucune particule n'est vivante, l'appel s'arrête sur une seule lecture de compteur. Un passage en ECO pendant une manche efface immédiatement la poussière vivante.
- Preuves locales : `scripts/test_footstep_dust_policy.luau` (budgets, matières, cadences, bornes pour toute intensité, créneau libre, minute simulée à 60 FPS), `scripts/check_footstep_dust_contract.py`, compilation Luau complète et build Rojo. Recette Roblox : comparer ECO/BALANCED/QUALITY en marche, sprint, glissade et atterrissage, vérifier l'absence totale de poussière en ECO, la discrétion autour du réticule et la tenue du P95. Aucune mesure en moteur n'a été exécutée ici.

## Retour haptique manette (29 décembre 2026)

- `src/shared/ControllerHapticsPolicy.luau` (pur, testé) décrit sept retours bornés : tir `Fire` (0,24 / 0,05 s), tir lourd `FireHeavy` pour le fusil à pompe et le sniper (0,38 / 0,075 s), touche confirmée `Hit` (0,42 / 0,075 s), `Headshot` (0,58 / 0,10 s), élimination `Kill` (0,62 / 0,14 s), dégâts subis `Damaged` (0,55 / 0,16 s) et début de rechargement `Reload` (0,18 / 0,05 s). Amplitude plafonnée à 0,75, durée à 0,03–0,18 s et délai propre à chaque événement : une rafale ne peut ni maintenir un moteur ni vibrer deux fois pour la même touche.
- `src/client/ControllerHaptics.luau` n'utilise que `HapticService` (`SetMotor`, `IsMotorSupported`) sur la manette réellement utilisée (`GetConnectedGamepads` + `GetLastInputType`) : un clavier, une souris, un écran tactile ou une manette simplement branchée ne vibrent jamais. Les retours sont coupés par le réglage Roblox « réduire les mouvements », par le menu Roblox/système, à la mort, à la fin de la manche et dès qu'un moteur n'est pas pris en charge ; chaque impulsion relâche son moteur après sa durée et un jeton empêche une impulsion plus récente d'être coupée par l'ancienne.
- Les événements sont ceux déjà autoritaires côté client : tir local accepté (`WeaponService` décide toujours des dégâts), `WeaponFeedback` `Hit` uniquement (aucune vibration « touche » prédite), `Ammo` avec `reloading = true` une seule fois par rechargement, et l'attribut serveur `IronYardLastHitTime` pour les dégâts subis. Aucun remote, aucune écriture serveur, aucun fichier serveur modifié.
- Preuves locales : `scripts/test_controller_haptics_policy.luau` (bornes, cooldowns, reprise après retour arrière d'horloge, garde mouvement réduit/menu/manette, table fraîche à chaque impulsion, rafale à 10 Hz simulée), `scripts/check_controller_haptics_contract.py`, compilation Luau complète et build Rojo. Recette Roblox : manette Bluetooth sur PC et Android, tir unique et rafale, touche confirmée et élimination, dégâts subis, rechargement, bascule du réglage de mouvement réduit et ouverture du menu système. Aucun ressenti n'a été mesuré ici.

## Kill feed — lignes recyclées, zéro allocation par élimination (29 décembre 2026)

- `src/shared/KillFeedRowPool.luau` (pur, testé) est une liste libre bornée (capacité maximale 8) : `create`, `acquire`, `release`, `count`, `reset`. Un emplacement saturé n'est jamais dupliqué, une libération en double est refusée, un index invalide est ignoré et la capacité est plafonnée.
- `src/client/KillFeed.client.luau` construit **une seule fois** ses 2 (tactile) ou 4 (bureau) lignes complètes — cadre, coin, contour, bande de rôle, trois étiquettes, contrainte de taille de texte, badge headshot, et tous les `Tween` de fondu. Une élimination ne crée plus aucune `Instance`, n'en détruit aucune et ne crée aucun `Tween` : elle réécrit textes, couleurs, ordre d'affichage et transparences de départ, puis rejoue les tweens existants. Quand toutes les lignes sont affichées, la plus ancienne est recyclée comme elle était auparavant détruite. Un jeton par ligne empêche un fondu en attente de libérer une ligne déjà réattribuée.
- Effet mesurable en simulation (`test_kill_feed_row_pool.luau`) : 10 000 éliminations à capacité 4 → **4 emplacements alloués au total**, 9 996 recyclages, jamais plus de 4 lignes vivantes. Les données restent exclusivement serveur (`KillFeed`), la validation `KillFeedPolicy.describe` est inchangée, ainsi que les couleurs, la mise en page tactile et la disparition au briefing.
- Preuves locales : `scripts/test_kill_feed_row_pool.luau`, `scripts/check_killfeed_contract.py` (aucun `Instance.new`, `:Destroy()` ni `TweenService:Create` dans `addEntry`), `scripts/test_kill_feed_policy.luau`, compilation Luau complète et build Rojo. Recette Roblox : enchaîner plusieurs éliminations rapides en FFA à quatre bots, vérifier l'ordre, le badge headshot, la disparition après 5 s, la limite 2/4 lignes et l'absence de ligne fantôme après réapparition.

## Particules ambiantes par arène et budget des effets locaux (29 décembre 2026)

- `src/shared/ArenaAmbiencePolicy.luau` (pur, testé) décrit cinq identités bornées : poussière en suspension au YARD et au SORTING BAY, braises montantes à la FOUNDRY, brume d'altitude au SKY DEPOT et embruns au DRY DOCK. Tailles 0,10 à 0,32 stud, dérive ≤ 1,25 stud/s, durée de vie 1,8 à 3,4 s, opacité ≤ 0,62.
- `src/client/ArenaAmbience.client.luau` entretient un pool local de 10 parts maximum, sans collision, requête, toucher, ombre portée, lumière, `Tween`, `Debris`, rayon ni réseau. Budgets par preset : 0 en ECO, 3 (mobile équilibré), 4 (mobile qualité), 5 (bureau équilibré), 8 (bureau qualité) ; cadence d'émission 0,30 s à 0,75 s. La boucle de suivi 30 Hz n'est connectée que tant qu'au moins une particule est visible, et un changement d'arène ou le passage en ECO libère immédiatement les parts.
- Preuves locales : `scripts/test_arena_ambience_policy.luau` (`IRON YARD arena ambience policy: OK`), `scripts/check_arena_ambience_contract.py`, `check_parity_contract.py`, compilation Luau complète et build Rojo. Recette Roblox : comparer les cinq arènes en ECO/BALANCED/QUALITY, vérifier l'absence totale de particules en ECO, la discrétion autour du réticule et le P95. Aucune mesure en moteur n'a été exécutée ici.

## Équité du changement de mode public — majorité stricte (29 décembre 2026)

- `src/shared/ModeRequestPolicy.luau` (pur, testé) : un seul humain éligible garde le changement immédiat ; à deux humains ou plus, le serveur attend une majorité stricte (2/2, 2/3, 3/4…) dans une fenêtre fixe de 45 s. Les votes d'un joueur parti, expirés, répétés ou corrompus ne comptent jamais deux fois et la fenêtre n'est pas prolongée par un second vote.
- `MatchService` consomme la politique dans le gestionnaire `ModeService` et publie `IronYardModeVote` (« GUN GAME 1/2 ») ; un vote en attente est effacé au passage en LIVE. Le hub affiche ce compteur dans le pied de la page BASE et traduit la réponse `VOTE` en français. Aucun dégât, score, spawn ni cadence n'est modifié ; la validation `SoloPlayPolicy.canRequest` reste prioritaire.
- Preuves locales : `scripts/test_mode_request_policy.luau` (`IRON YARD mode request policy: OK`, 4 000 requêtes simulées), `scripts/check_mode_request_contract.py`, `test_duel_network.py`, `check_solo_contract.py`, `check_match_language.py`. Recette Roblox : à deux joueurs, demander GUN GAME depuis la base, vérifier `GUN GAME 1/2` puis l'accord du second joueur, et confirmer que le solo reste immédiat.

## Budget par image — ombres de contact, viewmodel et pas caméra (29 décembre 2026)

- `src/shared/ContactShadowPolicy.luau` gagne `Policy.order(entries, eyeX, eyeY, eyeZ)` : une distance au carré est calculée une seule fois par candidat, puis triée par distance croissante et ordre de découverte ; une position ou un œil invalide reste en fin de liste sans erreur.
- `src/client/ContactShadow.client.luau` réutilise une liste de candidats bornée, un ensemble `seen` vidé par `table.clear`, un sac de tables d'entrée et une liste de filtre unique pour `RaycastParams` : le rafraîchissement 10 Hz ne trie plus avec `Workspace.CurrentCamera` dans le comparateur et n'alloue plus de table par tick. Les budgets (0/2/2/4/6), l'intervalle de 0,1 s et les propriétés non physiques sont inchangés.
- `src/client/init.client.luau` résout les parties du personnage une seule fois par image dans `IronYardClientCameraFeel` (au lieu de deux), et `WeaponVisuals:_render` lit `Players` mis en cache au lieu de `game:GetService("Players")` à chaque image. Aucune règle de tir, de dégât, de FOV ou d'ADS n'est modifiée.
- Preuves locales : `scripts/test_contact_shadow_policy.luau` (tri, égalités, entrées invalides, 24 candidats), `scripts/check_render_pipeline_contract.py`, `scripts/check_frame_budget_contract.py`, compilation Luau complète et build Rojo. Aucune mesure de FPS n'est revendiquée : la comparaison P95/P99 avant/après reste à faire dans Studio et sur Android.

## Tir réactif, signatures de traceurs et budget par tir (30 décembre 2026)

- `src/shared/ShotBufferPolicy.luau` (pur, testé) gère un seul emplacement de pression retardée pour les armes semi-automatiques : une pression pendant le cooldown local restant est mémorisée si elle devient valide sous 0,18 s, consommée une seule fois avec une tolérance de réveil de 0,08 s, et n'est jamais prolongée par des appuis répétés. Les armes automatiques restent hors du tampon ; le serveur garde la cadence, les munitions et les dégâts autoritaires.
- `src/client/init.client.luau` arme ce tampon dans `fireWeapon` sans seconde boucle, puis l'annule au changement d'arme, au rechargement, à l'ouverture du menu, à la perte de focus, à la mort, ou dès qu'un tir régulier est admis. Le même fichier réutilise `shotRaycastParams`/`shotRaycastIgnore` pour la prédiction locale et `movementRaycastParams`/`movementRaycastIgnore` pour les sondes `getWallHit` et `requestMantle` : plus de `RaycastParams` ni de table de filtre créés par tir ou par sonde de wallrun.
- `src/shared/CombatVfxProfile.luau` ajoute `tracerStyle(weaponId, distance)` : chaque arme conserve sa teinte de bouche et reçoit une largeur, une longueur, une opacité et une durée bornées (Sniper long et clair, Shotgun large et doux, VectorSMG fin et rapide, etc.). `WeaponVisuals:drawTracer` transmet la signature d'arme au pool `TransientFxPool` existant, sans nouvelle instance, boucle ou réseau ; `playFireSound` réutilise un unique `occlusionRaycastParams` et sa table de filtre pour les tirs distants.
- Preuves locales : `scripts/test_shot_buffer_policy.luau` (2 000 pressions simulées, un seul token vivant), `scripts/test_combat_vfx_profile.luau` (styles bornés des 7 armes à feu et repli sûr), `scripts/check_shot_feel_contract.py`, compilation Luau complète et build Rojo. Recette Roblox non exécutée : vérifier qu'un clic arrivé juste avant la fin du cooldown d'un pistolet, du B-8, du sniper et du revolver déclenche un unique tir sans double détonation ; comparer les traceurs à 20, 50 et 100 studs ; contrôler la stabilité du P95 pendant une rafale et une course sur mur. Aucun gain de FPS n'est avancé sans mesure en moteur.

## Confort de combat, cache de personnage et audio local poolé (30 décembre 2026)

- **Rechargement automatique sur chargeur vide** : `AutoReloadPolicy` (pur, testé) réagit uniquement à un instantané `Ammo` serveur avec `loaded = 0`, `capacity > 0`, `reloading = false`, un combattant vivant et une phase autorisée. Une même arme n'est pas redemandée avant 0,75 s ; le serveur conserve la cadence, l'acceptation, la durée et l'annulation du rechargement. Aucun nouveau remote, le chemin `ReloadWeapon` validé reste utilisé.
- **Cache des parties du personnage** : `CharacterPartCache` (pur, testé) résout `Humanoid` et `HumanoidRootPart` seulement au changement de personnage, au détachement d'une partie ou pendant les premières images d'un spawn ; `init.client.luau` et `WeaponVisuals:_render` le partagent. Les recherches `FindFirstChildOfClass` / `FindFirstChild` par image disparaissent des boucles de mouvement, caméra et viewmodel ; `ContactShadowPolicy.order` réutilise aussi un comparateur unique et `ContactShadow.client.luau` des vecteurs constants.
- **Voix audio locales bornées** : `WeaponAudioPolicy.claimLocalVoice` (pur, testé) gère au plus huit voix réutilisables (0,65 s de bail, recyclage de la plus ancienne) ; `WeaponVisuals:_playLocalFireSound` réemploie `Part` et `Sound` au lieu d'en créer et d'en détruire à chaque balle locale. Les tirs distants conservent `Debris`, `remoteSoundEmitters`, l'étranglement par preset et la rampe d'occlusion existants.
- **Fumée de bouche poolée** : `MuzzleSmokePolicy` (pur, testé) ajoute un souffle court et translucide dans `TransientFxPool` après les tirs locaux, uniquement sur bureau BALANCED (0,32 s) et QUALITY (0,20 s) ; aucun émission en ECO ni sur tactile, aucune nouvelle instance au-delà du pool, aucun asset ni réseau. Les tirs distants ne l'émettent pas.
- Preuves locales : `scripts/test_auto_reload_policy.luau`, `scripts/test_character_part_cache.luau`, `scripts/test_weapon_audio_voice_pool.luau`, `scripts/test_muzzle_smoke_policy.luau`, `scripts/check_combat_comfort_contract.py`, `scripts/check_frame_budget_contract.py`, compilation Luau complète et build Rojo. Recette Roblox non exécutée : videur de chargeur jusqu'à zéro, fumée des huit armes en BALANCED/QUALITY, absence en ECO/tactile, absence de coupure audio pendant une rafale de VectorSMG et P95 avant/après.

