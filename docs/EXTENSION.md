# IRON YARD — version locale pour Roblox Studio

Ouvrir IRON-YARD-Expansion.rbxlx dans Studio et lancer Jouer. Pour reconstruire depuis les sources, utiliser `rojo build default.project.json -o IRON-YARD-Expansion.rbxlx`.

## Parcours de jeu

- Ouvrir le hub avec H, le bouton HUB ou Sélection sur manette. LANG change la langue du hub. Certains écrans historiques restent en anglais.
- Dans Arsenal, choisir un des trois équipements et régler les armes et la grenade. Les touches 1 et 2 suivent cet équipement. G lance une grenade pendant le combat. La fumée gêne aussi la vision des bots.
- Dans Commandes, régler le viseur, la sensibilité en visée, le côté du bouton de tir et la difficulté du partenaire d’entraînement. Le déplacement tactile se limite à des positions prédéfinies.
- Rejoindre Entraînement puis rouvrir le hub et choisir Duel IA. Le stand propose aussi un exercice libre et huit exercices par arme.
- Consulter les maîtrises dans Carrière. Une finition cuivre se débloque après 25 éliminations avec une arme. Le défi hebdomadaire demande 30 éliminations. Dans Studio, les préférences et la progression du hub restent locales à la session.
- En partie publique, chercher un duel seul ou avec un coéquipier. La recherche automatique peut s’étendre aux autres serveurs après huit secondes. Le vote entre trois propositions a lieu dans la salle réservée avant la série.

## Validation avant diffusion

Les tests hors moteur simulent les files, les transferts, les votes et les collisions des arènes. Pour vérifier Roblox en conditions réelles, utiliser une expérience de test isolée avec deux serveurs et quatre comptes. Contrôler l’intégrité des équipes en 2v2, l’annulation, la déconnexion, le retour en chacun pour soi, la revanche et la restauration des préférences après reconnexion. Vérifier les huit armes, le cadrage tactile et les performances en combat avec fumée. Les cibles de 60 images/s sur PC et 30 sur Android restent à mesurer.

Le classement 1v1 reste désactivé. Son code prévoit dix placements, six divisions et des saisons de 90 jours. L’attribut booléen IronYardRankedEnabled sur Workspace est lu au démarrage côté serveur. Avant activation publique, vérifier les abandons et l’écriture des résultats dans une expérience isolée puis confirmer que la fréquentation permet de séparer les files.

## Sauvegarde et finitions

Dans Carrière puis Maîtrise des armes, le bouton inférieur active ou désactive le cuivre pour toutes les armes maîtrisées. Le choix standard conserve la finition de carrière. Le cuivre est un effet local en première personne, sans bonus de combat.

Le scénario profile de scripts/test_duel_network.py simule une écriture de 12 secondes suivie d’une confirmation perdue et d’un départ pendant la sauvegarde. Avant correction, le dernier lot était abandonné. Le serveur attend désormais la transaction en cours et renvoie le lot avec son identifiant pour éviter tout double crédit. La simulation vérifie aussi le départ pendant une panne de lecture. En cas de panne prolongée, une sauvegarde peut encore échouer à la fermeture du serveur.

## Confirmation de salle entre serveurs

La recherche publique utilise désormais IronYardExchangeV2. Les serveurs exécutant une ancienne version ne partagent pas cette file. Une réservation devient utilisable seulement lorsque l’autre serveur confirme que son groupe est toujours en recherche. Pendant la confirmation finale, le groupe passe en connexion et ne peut plus accepter de nouvelle partie locale. Une annulation reçue avant cette confirmation libère la proposition. En cas de panne persistante, la recherche se débloque après 40 secondes. Un départ après confirmation reste soumis au délai d’arrivée de la salle.

Les tests hors moteur couvrent le retrait après réservation, la confirmation en 1v1 et 2v2 et la perte d’accès à MemoryStore. La vérification sur deux serveurs Roblox reste ouverte.

## Mesures PC et Android

Dans Studio ou avec le compte propriétaire individuel, ouvrir PERF et choisir MESURER 240 IMAGES. Le panneau se masque pendant la capture. Hors budget 60/30 donne les nombres d’images dépassant respectivement 16,67 et 33,33 ms, avec une tolérance de 1 µs. Les P95 et P99 sont des durées en millisecondes.

Chaque capture complète écrit une ligne [IRON YARD PERF] dans la console client, sans nom ni identifiant de joueur. Elle contient les statistiques, la version de place, le profil et les contextes au début et à la fin. Si les deux contextes diffèrent ou si un menu du hub, des réglages ou des duels reste ouvert, le résultat ne remplace pas la dernière mesure stable. Un changement de profil est enregistré à part. Un changement temporaire entre les deux relevés peut échapper à la détection.

Pour chaque appareil, noter le modèle et la qualité Roblox. Refaire trois captures du même parcours en combat sur chaque profil, puis répéter avec fumée. Vérifier la moyenne et les valeurs extrêmes sur chaque appareil. Une capture de 240 images ne suffit pas à démontrer une performance soutenue. Les essais automatisés injectent des temps synthétiques.

## Lot visuel — terminal et arsenal

Dans le hub, ouvrir Arsenal puis Arsenal 3D. Les flèches parcourent les huit armes à partir de la principale du kit. Les commandes ±30° et 1×/1,5× modifient la vue. Équiper sélectionne l’arme en main, sous réserve du verrouillage du défi actif. Inspecter ou X en jeu lance la pose pendant 1,8 seconde. Le tir, la visée, la course et le rechargement sont prioritaires. Le réglage de réduction des mouvements réduit l’amplitude.

Dans Carrière puis Maîtrise, la meilleure finition débloquée remplace automatiquement la précédente aux seuils 25, 100, 250 et 500. Le choix Standard désactive cette personnalisation. La préférence existante Copper active la série complète. Les matériaux importés protégés conservent leurs couleurs.

Les cinq palettes et les éclairages locaux utilisent les effets natifs Roblox. Vérifier la lisibilité sur ECO, BALANCED et QUALITY, surtout sous les toits. Comparer les écrans de fumée entre deux appareils et les effets simultanés de quatre grenades. Le cœur d’occlusion reste commun et les détails sont locaux.

Les fichiers Blender et WAV dans le pack séparé sont des prototypes hors moteur. Les GLB utilisent des paramètres de matériau et des groupes mécaniques. Avant une intégration dans la chaîne PBR existante, préparer les cartes de textures, adapter les noms des composants et les attaches, valider les pivots, la visée et les deux niveaux de détail. Vérifier le mixage des sons et les autorisations Roblox. Aucun nouvel identifiant distant n’est activé.

Reproduction locale avec Blender 4.3 et Python avec NumPy

```sh
blender -b --python-exit-code 1 -P tools/weaponforge/expansion.py -- build/Art
blender -b --python-exit-code 1 -P tools/weaponforge/preview_expansion.py -- build/Art
python3 tools/weaponforge/soundbank.py build/Art/Audio
```

## Accueil 3D

Dans le hub, utiliser les flèches sous l’opérateur pour tourner autour de sa tenue par pas de 45°. La présentation stylisée reprend le niveau et la finition de carrière. Ce modèle est propre au menu et indépendant de l’avatar Roblox. Sa caméra ne remplace jamais la caméra de combat. Le modèle est détruit à la fermeture ou au changement de page.

Le test test_operator_hub.py simule huit angles de vue, les limites des commandes, la finition et les sorties vers Jouer et Duels. La taille réelle des libellés, les marges système et le coût de rendu sur téléphone restent à contrôler dans Roblox.

## Tir et rechargement

La dispersion du VX-9 passe de 0,38° à 1,45° en six tirs, avec récupération après une pause de 0,38 s. Le serveur réduit la dispersion en visée stabilisée de 18 % pour le VX-9, de 50 % pour le DR-12 et de 25 % pour le H-40. Ces valeurs sont provisoires. Les trois armes utilisent une position de visée spécifique à leur modèle procédural.

Le serveur attend la fin effective du rechargement avant de valider un tir. La simulation reproduit un retard de 10 ms du remplissage et vérifie aussi le changement d’arme, les demandes répétées et le décompte des tirs des sept armes à chargeur. Au stand, comparer des tirs isolés et des rafales à courte et moyenne portée puis contrôler la lisibilité du guidon en mouvement.

## Éditeur tactile

Sur un appareil tactile, ouvrir Hub → Commandes → Déplacer tir / visée. Faire glisser les boutons turquoise dans la moitié droite. Une cible rouge indique une zone bloquée. Relâcher dans une zone bloquée rétablit la dernière position valide. Enregistrer applique les deux positions, Annuler abandonne la modification et Réinitialiser puis Enregistrer restaure la disposition d’origine.

Les coordonnées sont relatives à la zone sûre. Le réglage Côté tir intervertit les deux emplacements. Si la disposition devient incompatible avec la taille des boutons, les marges ou le bouton de saut, le jeu emploie la disposition automatique sans supprimer la préférence. La persistance en conditions réelles et les gestes tactiles sur Android restent à vérifier.

## Langue des matchs

LANG dans le hub modifie aussi les commandes du menu de duel, les invitations, les messages de transfert, le score, les principales lignes de résultat et le vote de revanche. La langue du compte sert de valeur initiale. Les noms des joueurs restent inchangés. Certaines indications du stand, de carrière et des réglages sont encore en anglais.

## Stand bilingue

La langue du hub pilote les objectifs en direct, le chrono, les écarts au record, les résultats du duel IA et les tableaux de scores du stand. Les commandes de lancement du panneau des statistiques sont désactivées pendant le duel IA. Les chiffres et les identifiants de sauvegarde sont communs aux deux langues.

## Fumigènes et perception

La caméra reçoit un voile progressif dans les 1,4 derniers studs avant la zone dense du nuage. Le rayon total est de 10 studs. Les nuages superposés utilisent le voile le plus dense. Le HUD reste au-dessus du voile. Les bots ne reçoivent plus de position actualisée si la fumée coupe les deux lignes de vue vers la tête et le torse. Les tirs de joueurs peuvent toujours traverser la fumée.

Contrôle réel à effectuer sur deux clients en ECO et QUALITY avec passage à travers le nuage, visée au bord, changement de manche et observation d’un allié.

## Repères sonores des grenades

Les rebonds francs produisent un son métallique, au maximum trois fois par lancer. Le fumigène et la grenade explosive disposent de sons distincts et spatialisés. Les sources utilisent les sons intégrés de Roblox. Les WAV du pack de prototypes restent séparés. Le jeu réutilise deux sources de rebond et quatre sources de détonation.

Le minuteur cible 1,2 seconde après le lancer et compense les retards intermédiaires de simulation. Une interruption du serveur au moment du déclenchement peut encore retarder l’effet. Vérifier en partie les volumes relatifs face aux bruits de pas et aux rafales avec casque et haut-parleurs de téléphone.

### Carrière et historique

Les cinq derniers résultats sont accessibles via Carrière → Historique. En FFA, au moins une élimination est requise et les chiffres indiquent éliminations et morts. En duel, les manches gagnées et perdues sont affichées du point de vue du joueur. Un forfait conserve le score réel et concerne les joueurs encore connectés. Les interruptions techniques et le stand sont exclus. Le profil conserve les résultats dans IronYardKitV1, en mémoire uniquement dans Studio. Le résumé répliqué ne contient aucun identifiant de participant.

La sauvegarde du profil opérateur démarre 250 ms après le résultat et reprend après un chargement tardif. Trois échecs consécutifs rendent la main au cycle périodique et à la sauvegarde de départ. Le transfert reste indépendant de DataStore.

PERF privé — Le rapport JSON inclut comparable et interruption. Une ouverture temporaire de menu, une perte de focus, un changement de caméra ou de résolution, une réapparition, un changement de participants, de manche ou d’exercice invalident la comparaison des profils. Les transitions graphiques restent séparées. Comparer uniquement des parcours identiques sur le même appareil. Le champ comparable ne certifie ni le matériel ni les FPS cibles.

### Effets des grenades
Quatre emplacements par type de grenade empêchent les explosions de remplacer les panaches. Les étincelles suivent leur vitesse. Les braises sont réservées au profil QUALITY sans tactile dans les 55 studs. Le panache décoratif émet 5 particules en ECO ou au-delà de 95 studs, 9 sur écran tactile proche et 16 autrement. Le volume répliqué et le voile intérieur restent communs.

### Première partie
Le guide FFA démarre lors du premier affichage en jeu hors menus. Les indications de tir, rechargement, glissade et duel suivent la langue et le périphérique actifs. Les libellés tactiles FIRE, RLD, RUN et SLIDE correspondent aux boutons affichés.

Le minuteur du guide FFA se suspend dans les menus et au stand pendant la même manche. Les indications interrompues reprennent si leur action reste à effectuer.

### Orientation en duel
Foundry, Sky Depot et Dry Dock indiquent les voies 01 (ouest) et 02 (est) depuis chaque départ et sur les murs latéraux. Les marquages suivent les surfaces existantes sans collision et disparaissent au-delà de 115 studs.

Sorting Bay — les palettes d’expédition font 7 studs de haut pour protéger les départs croisés en 2v2 sans modifier les emprises au sol.

L’avant-manche utilise les mêmes numéros de voie que les panneaux des trois halls. Les 36 positions des cinq cartes ont un intitulé en français et en anglais.

### Arsenal → Comparer
Sept armes à feu et six distances de 5 à 500 studs. Les colonnes indiquent dégâts théoriques par tir au corps ou à la tête, cadence maximale, chargeur et portée. Le calcul du B-8 suppose huit impacts à la même distance. La dispersion peut diminuer les dégâts effectifs. Les armes du kit actif apparaissent en or.

### Validation de la version candidate

La version locale compile, les contrôles de la CI passent et Rojo produit le fichier de jeu. Les résultats ci-dessous restent à relever dans le moteur Roblox. Aucun relevé simulé ne valide les performances sur appareil.

| Parcours | Essai Roblox | Résultat attendu |
| --- | --- | --- |
| Accueil et stand | Depuis une session neuve, essayer les menus en français et en anglais, entrer au stand, lancer un défi et revenir au FFA. Tester clavier, tactile et manette. | Objectif et commandes visibles. Le dernier impact indique la distance, les dégâts et les PV retirés. Un changement de session, une remise à zéro ou un nouveau défi efface la mesure précédente. |
| 1v1 et 2v2 | Jouer avec deux clients, puis quatre clients sur deux serveurs d’origine. Tester une arrivée tardive, un forfait, la revanche et un transfert raté. | Résultats cohérents pour tous les joueurs, réessai disponible et retour groupé. Les autres joueurs continuent leur partie FFA. |
| Carrière | Après un duel puis un retour au FFA, vérifier l’historique, les maîtrises et les réglages. Se reconnecter pour vérifier les records du stand et les finitions. | Chaque match enregistré apparaît une fois et les préférences reviennent après reconnexion. |
| Combat et rendu | Comparer l’AR‑24, le B‑8 et le sniper à trois distances. Vérifier la visée, le rechargement, la sortie de glissade, l’alignement des modèles et les impacts. Faire le premier passage sur Freight Yard et Sorting Bay. | Silhouettes lisibles, mouvements d’arme alignés, signaux audio et visuels distincts. |
| Performances | Dans le client Roblox sur PC et Android, conserver trois captures PERF de 240 images avec `comparable=true` pour chaque scène. Scènes de référence : stand en rafale, FFA actif et 2v2 avec effets simultanés. | Relever FPS, P95, P99 et pic, avec appareil, version, profil graphique et nombre de joueurs. Cibles de 60 FPS sur PC et 30 FPS sur Android. |

PERF distingue le tir libre, le duel contre l’IA et les phases du défi. Un changement de scénario invalide la capture, tandis que les compteurs d’impacts continuent d’évoluer pendant une mesure valide.

### Rechargement et revanche

Le client déduit la progression initiale de l’échéance serveur à la réception de l’état des munitions et lors d’un rééquipement. Les sons de l’AR‑24, du B‑8 et du sniper utilisent deux voix locales. Comparer les gestes, la jauge et les sons à 30 et 60 FPS dans Roblox, avec un changement d’arme et une mort pendant le geste.

Un vote unanime en salle réservée limite le temps de résultats restant à trois secondes. Un retrait restaure la fenêtre initiale de douze secondes moins le temps écoulé. Vérifier avec deux et quatre clients, puis contrôler le vote de carte et le retour en FFA. Les indications du hub et de l’arsenal suivent le périphérique actif.

### Arme et maîtrise à l’accueil

L’opérateur porte une copie de l’arme équipée en bandoulière. Le bouton de progression ouvre la maîtrise et affiche la prochaine finition, le total des éliminations avec cette arme et le seuil à atteindre. La barre représente le progrès entre deux paliers. Le test du hub simule les huit angles et les paliers jusqu’à Prestige. Vérifier dans Studio le contact entre les sangles et les modèles importés, puis la lisibilité sur téléphone.

### PERF dans les vues 3D

Ouvrir l’accueil ou Arsenal 3D, régler la rotation et le zoom puis lancer la mesure privée de 240 images. Le champ `scene` du relevé indique la page, l’arme, la rotation relative en degrés et le zoom. Les mesures de chaque cadrage sont conservées séparément par profil graphique. Une rotation, un changement de zoom, de page ou de modèle pendant la capture impose une nouvelle mesure. Pour comparer les appareils, retenir trois relevés valides dans le même contexte.

### Carrière, mixage et modèles en jeu

- Dans Carrière, les cinq derniers résultats enregistrés indiquent les touches et les tirs si disponibles. Les anciennes lignes restent lisibles. Vérifier en FFA et en duel que le B‑8 touchant deux cibles avec une cartouche compte une touche pour un tir.
- Les défis hebdomadaires demandent 30 éliminations, 3 victoires ou 5 matchs à 50 % de précision minimum avec au moins 10 tirs par match. Les deux derniers excluent les forfaits. La semaine commence lundi à 00 h UTC. Les badges restent acquis.
- Dans Maîtrise, chaque arme peut suivre le réglage automatique ou conserver une finition acquise. Contrôler après reconnexion les seuils de 25, 100, 250 et 500 éliminations. Dans Commandes, tester les volumes armes et effets séparément à 0, 50 et 100 % et vérifier que les pas restent audibles.
- Les variantes H‑40, VX‑9 et DR‑12 utilisent des pièces Roblox. Dans Arsenal 3D puis au stand, contrôler le dégagement de la visée, la rotation du barillet au tir, sa sortie au rechargement et son retour lors d’une interruption. Les prototypes Blender restent séparés.

### Précision au bilan

La carte de résultats affiche la précision personnelle à côté du résultat FFA ou du score de duel. Elle compte uniquement les tirs d’arme à feu validés pendant la partie. Une cartouche du B‑8 donne au plus une touche confirmée, même si plusieurs adversaires subissent des dégâts. Le stand, les couteaux et les grenades sont exclus. Un participant FFA sans élimination voit son bilan comme les autres joueurs. Les conditions d’enregistrement dans Carrière restent les mêmes.

Recette Roblox à effectuer sur ce build. Terminer un FFA sans élimination, puis vérifier un tir de B‑8 multicible, un tir raté et une partie sans tir. Enchaîner un 1v1 et un 2v2 à deux et quatre clients, avec un forfait puis une revanche, pour vérifier la réinitialisation de la précision et le retour groupé. Sur un écran tactile compact, contrôler la lisibilité de la carte en français et en anglais. À la manette, vérifier le passage de Revanche à Retour FFA quand un adversaire quitte.

### Sélection des défis au stand

Au stand, ouvrir le hub puis Entraînement pour choisir directement le défi libre ou l’une des huit armes. Chaque case affiche le record du défi dès qu’il est chargé. Sélectionner l’arme, puis lancer le défi de 30 secondes. Le menu se ferme à la confirmation du serveur et indique si la demande n’a pas été confirmée après trois secondes. Le dernier résultat est visible à la réouverture et le bouton Retour FFA reste accessible.

Sur Roblox, vérifier le chargement des records après reconnexion, le lancement à la manette et en tactile, puis la reprise pendant un défi et le retour FFA. Garder la page ouverte pendant la fin d’une manche FFA pour vérifier que le stand reste utilisable.

### Version candidate locale et pilote VX‑9

Le bilan de précision et les défis du stand sont inclus. La jauge et le modèle d’arme suivent la même échéance serveur pendant le rechargement. Le clic du B‑8 suit la fin de chaque insertion simulée. La bascule de modèle conserve la progression et les sons déjà joués. Sorting Bay affiche les voies 01 et 02 aux deux approches, sur des plaques décoratives sans collision, avec un affichage limité à 88 studs.

Le pack pilote VX‑9 contient deux GLB, la source Blender avec textures incorporées, les cartes PBR et le rapport de validation hors moteur. Dans une copie locale du build Studio, importer les deux GLB comme modèles et conserver les noms VectorSMG_LOD0 et VectorSMG_LOD1. Sélectionner les deux modèles racine, puis exécuter `tools/studio/install_weapon_meshes.lua` dans la barre de commande. Après le démarrage du test, équiper le VX‑9 et vérifier l’apparition du modèle PBR en vue subjective, la visée, la position du flash et le mouvement du chargeur sous QUALITY et ECO. Sans paire importée, le jeu utilise le modèle procédural. Le pilote PBR s’active uniquement dans Studio.

Les relevés restent à effectuer en moteur. Comparer à 15, 50 et 100 studs, avec gel d’image au clic du B‑8 et au verrouillage de l’AR‑24 et du sniper. Sur Freight Yard et Sorting Bay, comparer les vues de départ et de couverts dans les trois profils. Garder les captures par appareil et le contexte PERF à 240 images. La recette de la version candidate ci-dessus couvre les transferts 1v1 et 2v2, la reconnexion et les entrées clavier, tactiles et manette.

Le bouton Défis dans le HUD du stand ouvre directement cette page. Raccourcis B au clavier et LT + R3 à la manette. Le bouton de lancement rapide et ses raccourcis V et R3 relancent le défi sélectionné.

### Duels rapides et progression visible

En salle réservée, le serveur prévoit 1,65 s avant la réapparition. La première préparation dure trois secondes. Entre les manches, le score reste affiché deux secondes, puis le compte à rebours dure deux secondes si tous les personnages sont prêts. Un retard de réapparition affiche son propre état et conserve la limite de récupération de vingt secondes. Le bouton Forfait pendant la pause termine la série avec le verdict correspondant et renvoie le joueur en FFA. Une demande d’une manche ou d’une série précédente est ignorée.

Le bilan met en avant le défi hebdomadaire non acquis le plus avancé lorsque Carrière indique une sauvegarde ou une session Studio. La prochaine finition de rang reste visible tant que ce résumé hebdomadaire est indisponible. L’Arsenal donne accès au choix des finitions. La carte versus ne couvre plus la préparation des manches suivantes. Les grands marquages de Freight Yard cessent de s’afficher à 110 studs.

La simulation contrôle la transition prête entre quatre et quatre secondes et demie avec quatre clients, ainsi que l’attente d’un personnage, la revanche, le forfait et le retour. Les mesures comparatives Roblox restent ouvertes. Sur les appareils de référence, consigner le temps du dernier impact à la reprise du contrôle et capturer les repères de Freight Yard et Sorting Bay aux positions fixes. Vérifier AR‑24, B‑8 et sniper à 15, 50 et 100 studs, puis les six captures PERF par scène et appareil retenu pour la comparaison avant/après.

Pendant la pause d’un duel, le verdict reste en haut du HUD avec le score et le compte à rebours ou l’état de réapparition. Le forfait demande deux pressions dans la même pause. La confirmation expire après trois secondes, à l’ouverture du menu Roblox ou si la manche change.
