# TERMINAL ZÉRO : validation Studio sans publication

Utiliser une **copie locale** du dernier `IRON-YARD-Survie.rbxlx` généré par Rojo, ou construire la place depuis la branche. Ne pas publier cette copie. L’activation des scénarios n’est autorisée que si le serveur confirme qu’il tourne dans Studio. Sans scénario, le jeu démarre normalement en vague 1.

## Préparer une partie

1. Dans la copie locale, **en mode édition avant de lancer** la simulation, créer sur Workspace un attribut de type **String** nommé `IYStudioScenario` avec une valeur de la table ci-dessous.
2. Pour attendre deux personnages, ajouter un attribut **Number** `IYStudioMinimumPlayers=2` et lancer deux clients. Pour un essai solo, omettre cet attribut ou le laisser à 1. Utiliser les [modes de test Roblox Studio](https://create.roblox.com/docs/studio/testing-modes) pour le test serveur/clients et l’émulation d’écran mobile.
3. En jeu, le HUD doit afficher `[STUDIO · …]`. La première manche seule est préparée ; après une défaite ou une extraction, la relance revient à la vague 1 normale. Une extraction ignorée poursuit la même manche préparée en vague 6. Les manches préparées ne modifient pas les records, même ceux de session.

| Valeur exacte | Point de départ | Contrôle à noter |
|---|---|---|
| `RESCUE` | Première vague, deux clients minimum | Le premier joueur est mis à terre à l’ouverture. Faire un maintien annulé, puis un secours complet ; avec un troisième client, vérifier que le guide cesse d’envoyer un renfort vers un secours déjà engagé. |
| `MODULES` | Avant vague 2, 160 points | Trois cartes lisibles et choix personnel sans bloquer l’autre client ; passer ou attendre n’achète rien. |
| `BUILD` | Avant vague 4, Cryogivre équipé, 420 points | Cryogivre ne peut pas être choisi deux fois. Ajouter Bobine puis faire deux impacts successifs sur le même infecté, en confirmant la synergie. |
| `ASSAULT` | Avant vague 5, Cryogivre + Bobine, 650 points | Observer le Brise-quai, la zone avant impact, une esquive et une annulation par élimination. Activer ensuite les deux relais, vérifier remises et porte nord depuis les deux côtés. |
| `PINCER` | Vague 7, Encerclement | Tourner la caméra pendant un signal : gauche, droite, devant et derrière décrivent la même arrivée relative à chaque joueur. |
| `STATIONS` | Avant vague 2, 650 points, -31 PV et 24 d’armure | Comparer la quantité affichée au gain exact, puis recevoir un soin pendant le maintien : aucun point ne doit être débité pour une offre devenue moins avantageuse. |
| `DEFENSES` | Avant vague 5, sans module ni points, 24 d’armure (52 pour le deuxième client) | Vérifier les quatre postes, les relais et le Brise-quai. |
| `EXTRACTION` | Directement dans la fenêtre d’extraction de vague 5 | Activer la balise ; vérifier l’attente du deuxième joueur, la remise à zéro si quelqu’un sort, le résultat individuel et la relance. Refaire un essai sans activer pour confirmer la reprise en vague 6. |

## Validation normale et preuve

- Retirer les deux attributs puis refaire une manche naturelle, sans points offerts : vague 1, modules, premier secours, et extraction en solo ou en escouade. C’est ce parcours qui sert à mesurer le rythme.
- Installer les [relais et balises étalonnés](TERMINAL_ZERO_IMPORT_OBJECTIFS.md), puis vérifier les transitions éteint → ouvert → activé → regroupement.
- Installer les modèles R6 suivant la [procédure des infectés étalonnés](TERMINAL_ZERO_IMPORT_INFECTES.md), puis confirmer `TZVisualState=MOUNTED` pour chaque famille.
- Importer les six GLB du kit dans `ServerStorage.IRON_YARD_FittedInputs` comme indiqué dans [Survie au terminal](survival-terminal.md). Confirmer `IYFittedVisualState=ACTIVE` puis regarder l’alignement et tester les passages/collisions. Vérifier aussi le décor de secours sans les modèles.
- Consigner : commit, scénario, nombre de clients, appareil ou préréglage d’écran, temps mesuré et résultat attendu/observé. L’émulateur d’affichage de Studio n’est pas une mesure de FPS sur Redmi 13C.
- Laisser un cas « non vérifié » si le test moteur ou appareil n’a pas été fait. La compilation et les simulations Luau ne valident pas à elles seules l’affichage, les collisions ou la navigation dans le moteur.

## Kit d’import groupé (local, sans publication)

1. Ouvrir une copie de `Terminal-Zero-Studio.rbxlx` sous Roblox Studio, sans lancer Play.
2. Importer les fichiers `TZ-*-STUDIO.glb` via l’importateur 3D, comme modèles séparés, sans envoyer les modèles au catalogue. Conserver les noms de fichier sans extension. Garder les marqueurs roses de calibration jusqu’à la fin de la commande.
3. Sélectionner uniquement les 46 modèles importés, puis exécuter `INSTALLER.luau` depuis la barre de commandes de Studio. La sortie indique les échecs par nom ; les modèles traités avec succès quittent Workspace pour `ServerStorage.TZ_ImportSources`. Un échec ne remplace pas son ancien modèle.
4. Importer séparément les six modèles de fret, sans modifier leurs noms : les placer directement dans `ServerStorage.IRON_YARD_FittedInputs`. Le jeu vérifie leurs tailles et leur placement avant de cacher les visuels de secours.
5. Pour visualiser les modules, l’opérateur et les équipements importés sans les confondre avec leur branchement en partie, utiliser en mode édition : `print(require(game.ServerScriptService.Server.SurvivalBatchInstall).preview())`. Cadrer `Workspace.TZ_Inspection`, vers Z=230. Supprimer ce présentoir de revue avant toute publication.
6. Lancer une partie locale. Les registres d’infectés, relais, postes et structures sont lus par le jeu. La porte nord doit conserver sa collision fermée, puis libérer ensemble le chemin et son battant visuel après les deux relais. Regarder `TZVisualState` sur les groupes de décor et noter tout repli. Essayer aussi le reset quand un joueur reste sur le seuil.

En partie, les trois modules importés peuvent avoir des vignettes dans le sélecteur. Vérifier qu’en l’absence d’import ou sur un écran étroit les descriptions gardent toute la largeur et que le bouton Continuer reste utilisable. Les accessoires d’arsenal du présentoir ne sont pas validés en partie. La place nue ne contient aucun identifiant de mesh inventé et conserve les visuels natifs en l’absence d’import. Un build Rojo ne prouve ni l’import glTF dans Studio, ni la lisibilité mobile.

### Survivant et mains FPS

- Prendre ensemble **la place et les GLB du même kit récent**. Les quatre marqueurs sont volontairement déportés de dix studs sur X ; l’installateur retranche maintenant ce décalage. Réinstaller les assets déjà importés depuis leurs sources si un ancien installateur les a refusés ou décalés.
- Importer `TZ-OPERATOR-STUDIO.glb` et `TZ-VIEW-STUDIO.glb`. Essayer avec deux clients, dont un avatar R6 aux dimensions standard : `TZOperatorVisual=MOUNTED` indique l’habillage des six parties. Regarder la marche, le sprint, le saut et la réapparition sur l’autre client. Les joints Roblox d’origine restent en place. Un avatar R15 ou de proportions incompatibles garde son corps natif.
- Pour chaque client, en première personne, contrôler `TZViewArms=MOUNTED` sur le modèle de caméra. Vérifier la lisibilité du réticule et des organes de visée à l’arrêt et en déplacement, l’arrivée puis le retrait de la main d’appui au rechargement du pistolet, et le comportement pendant un changement d’équipement. L’animation de la main réutilise la pose existante ; aucune animation de combat publiée n’est nécessaire.
- Retirer une main ou une pièce du corps de **la copie locale** et relancer : ne pas masquer une seule manche ou un seul membre, conserver le visuel natif correspondant. Un échec de chargement des bras ne doit pas retarder une partie.

### Récupérer les kits via GitHub Actions

Télécharger `terminal-zero-studio` dans le workflow **Rojo build** et `terminal-zero-fret-studio` dans **Blender V3 asset validation**, pour la même révision de la PR. Ouvrir les ZIP internes. Comparer les fichiers `REVISION.txt` avant import. Les archives portent des empreintes SHA-256 ; elles ne publient aucun modèle ni aucune place sur Roblox.

## Carte de survie et boss

La place native contient six secteurs : aire de secours, cour des conteneurs, hall de tri, quais hauts, cour des relais et balise d’extraction. Le plan garde le couloir central, les boucles latérales, les accès aux rampes, les deux relais, le départ et le cercle d’extraction libres. Vérifier visuellement les six poches de couvert prévues ; le serveur n’en ajoute pas si un volume natif occupe déjà leur emplacement. Les enseignes et guides sont passifs et ne bloquent pas les déplacements.

- `ASSAULT` démarre à la vague 5 : le **Brise-quai** annonce une onde de proximité. Quitter son cercle ou passer derrière un couvert doit éviter le choc. Il revient aux vagues 15, 25, etc.
- `FRACTURE` démarre à la vague 10 : le **Déphaseur** marque une position au sol en solo et jusqu’à deux positions séparées en coop. Une croix claire et le HUD avertissent presque deux secondes avant l’impact. Les marques ne suivent pas le joueur ; traverser hors de la zone, être sur un autre étage ou arrêter le boss avant l’impact annule les dégâts concernés. Le Déphaseur revient aux vagues 20, 30, etc.
- Vérifier avec deux clients les marques séparées, une esquive à la limite du cercle, un changement d’étage et une protection de réapparition. Confirmer que tuer le boss retire ses marqueurs et que l’extraction reste optionnelle après chaque cinquième vague.

Les tests Luau simulent ces règles, pas le moteur de navigation ni le rendu dans Roblox Studio.

## Trois synergies de manche

Les combinaisons se construisent avec les choix d’avant-vague 2 et 4. Le choix reste facultatif et la vague démarre à la fin du compte à rebours. La seconde carte annonce le résultat de la paire avant de la valider.

| Paire | Résultat et limites |
|---|---|
| Bobine + Cryogivre | **Surtension froide** : un impact suivant sur une cible gelée déclenche une onde renforcée. La coopération entre deux builds distincts est toujours possible. |
| Bobine + Secouriste | **Blindage capacitif** : la première onde qui touche réellement et pour laquelle il manque de l’armure en remet jusqu’à 12. Une activation par vague. |
| Cryogivre + Secouriste | **Givre réparateur** : achever une cible encore ralentie rend jusqu’à 14 PV au porteur blessé. Une activation par vague ; ne relève pas un joueur à terre. |

Le scénario local `BUILD` commence avant la vague 4 avec Cryogivre : comparer les aperçus Bobine/Secouriste, puis poursuivre sans que le choix bloque la vague. Vérifier en partie solo et à deux que les caps, le signal HUD et les décomptes de fin reflètent les gains réels. Un déclenchement qui ne restaure rien n’épuise pas le bonus de la vague.

## Variantes d’assaut et cadence

- **Ruée (3, 8, 13…)** : les sprinteurs arrivent en petits groupes, avec une respiration après chaque groupe de trois. Vérifier qu’on peut reprendre ses appuis et que le plafond d’infectés actifs tient.
- **Cogneurs (4, 9, 14…)** : davantage d’infectés lourds, arrivées un peu plus espacées. Les dégâts de chaque type ne sont pas augmentés par la variante.
- **Encerclement (7, 12, 17…)** : arrivées par paires et préférence pour changer de front. Une entrée trop proche ou obstruée reste exclue ; les routes disponibles priment sur l’alternance.
- **Assauts de boss (5, 10, 15…)** : ordre et extraction inchangés. Si un infecté disparaît hors carte, il est remplacé au même rang sans avancer ou rembobiner les rangs de la vague. Tester qu’un infecté ordinaire disparu ne fait pas réapparaître le boss.

La description de la variante apparaît au compte à rebours. La limite totale de 42 infectés et le maximum de 12 actifs restent inchangés.

### Rester ou s’extraire

À la fin d’une vague de boss, le bandeau indique le choix. L’équipe peut toujours rejoindre le repère et armer la balise comme avant. Tant qu’elle n’est pas armée, **Rester** permet de passer à la vague suivante dès que tous les survivants connectés ont voté et maintenu leur choix pendant 1,5 s. Un nouveau toucher retire la voix. Armer la balise ferme le vote ; l’expiration de la fenêtre sans extraction lance la suite comme auparavant.

Avec `IYStudioScenario=EXTRACTION`, contrôler en solo qu’un vote suffit, puis à deux qu’une voix seule ne suffit pas. Retirer un vote pendant la confirmation, déconnecter un votant, et armer la balise avant la fin du compte à rebours. Les non-participants et les demandes d’une ancienne fenêtre doivent être ignorés. Aucun vote ne paye de bonus ni ne valide le record d’extraction.

### Ravitaillements de terrain

À partir de la vague 2, les 6e et 14e éliminations peuvent laisser une trousse ou une plaque sur un sol accessible. Le boss laisse le type dont l’équipe manque le plus : **trousse (+24 PV maximum)** ou **plaque (+18 armure maximum)**. Il reste au plus deux caisses visibles, pendant 19 secondes maximum ou jusqu’au démarrage de la prochaine vague. La préparation et la fenêtre d’extraction laissent le temps de récupérer la dernière caisse.

Tester avec deux joueurs : le bouton **Partager** bénéficie aux survivants à portée qui en ont besoin, mais pas à un joueur à terre, hors de portée ou derrière un mur. Une caisse n’est pas dépensée si personne ne peut en profiter, ne peut pas être prise deux fois, et disparaît à la fin de la manche. Vérifier la lisibilité de la croix de soins et du losange d’armure sur téléphone.

### Guide d’escouade

Le guide n’affiche qu’un objectif à la fois. Une extraction en cours reste prioritaire. En combat, un secours encore faisable affiche le nom de l’allié, les secondes restantes et sa distance. Le guide indique si la cible est à un autre niveau ou derrière un obstacle ; il ne prétend pas calculer l’itinéraire.

À défaut de secours, vérifier le repère des trousses et plaques gratuites lorsqu’elles sont utiles, proches, à peu près au même niveau et visibles. Il doit disparaître si la caisse expire, est partagée ou si le joueur n’en a plus besoin. Les stations payantes et les relais restent des solutions de repli. Essayer à deux, avec un allié en hauteur, puis avec deux alliés à terre et des échéances différentes. Vérifier la lisibilité sur un petit écran.

### Signaux sonores

Le Brise-quai produit un choc grave et le Déphaseur un son cristallin au début d’une capacité spéciale, localisés sur le boss. Un soin et une plaque reçus ont deux confirmations distinctes ; l’armement de la balise en a une troisième. Le jeu ne lit pas d’anciens signaux en entrant dans la portée ou en réactivant le son. Les sons utilisent le réglage **Effets**, les repères visuels et le HUD fonctionnent sans audio.

Dans Studio, tester les deux scénarios de boss avec les effets à 0 %, puis au volume normal, à proximité et hors de portée. Vérifier que les attaques normales ne déclenchent pas le même avertissement. Partager une caisse à deux : seuls les joueurs ayant effectivement reçu le gain doivent entendre la confirmation.

Dans le scénario `FRACTURE`, le modèle importé `TZ-PHASER-STUDIO.glb` doit être marqué `MOUNTED`. Vérifier les six pivots, la lecture de la crête et de la plaque de poitrine en mouvement, et que les impacts et fissures restent identiques avec l’habillage natif ou Blender.

### Démarches et télégraphes animés

Comparer Marcheur, Sprinteur et Cogneur dans une vraie vague : identifier la jambe traînante, les grandes foulées et le pas court avec les coudes écartés. Observer de profil, puis avec la couleur du décor dominante ; identifier la silhouette avant le contact. Vérifier la transition marche → arrêt → attaque ainsi que la posture en mode Mouvement réduit. En scénario `FRACTURE`, vérifier le geste asymétrique du Déphaseur, distinct du coup de mêlée, qui tient jusqu’à la résolution du serveur, puis revient au repos. En scénario `ASSAULT`, distinguer la garde serrée, l’ouverture des deux bras maintenue jusqu’à l’onde, puis la retombée. Vérifier la lisibilité de l’ouverture depuis l’avant et de trois quarts, sans audio. En mouvement réduit, le Brise-quai montre immédiatement la pose ouverte. En mouvement réduit, la démarche s’efface mais la pose d’avertissement reste visible. Aucun mouvement de caméra, chevauchement de combat autoritaire ni changement dans le délai de frappe.


### Gestes et suivi des secours

Le marqueur proche alterne **À TERRE** (temps restant) et **SECOURS EN COURS** (barre pendant le maintien accepté). Vérifier que le maintien annulé remet immédiatement le secours à disposition, sans crédit ni soins. Répéter en s’éloignant, derrière un obstacle, puis à l’expiration. Le guide de l’escouade n’envoie pas un deuxième joueur sur un secours déjà engagé.

Comparer un avatar qui attend de l’aide et un avatar qui tend les bras pour relever. Ces gestes des équipiers utilisent seulement la nuque et les épaules côté client ; ils ne changent ni la caméra du joueur concerné ni sa position. En mouvement réduit, le texte reste visible, la barre animée est masquée et les gestes passent directement à leur pose. Tester les rigs R6 et R15, la sortie du champ et le retour, puis la relance de manche. Le scénario local ne modifie aucun record et n’est jamais actif dans une partie publique.

### Balise et confirmation d’extraction

Vérifier quatre états distincts dans le scénario `EXTRACTION` : **balise à activer**, **balise armée** avec compteur, **restez dans le cercle** avec anneau en progression, puis **départ confirmé**. L’anneau ne se ferme qu’après la confirmation du serveur ; en mouvement réduit, l’état reste lisible sans animation progressive. Les segments sont purement visuels et ne changent pas le rayon de 9 studs, la hauteur permise ni le maintien de 2,5 s.

À deux, armer et laisser un équipier dehors : le HUD nomme la personne attendue. La faire entrer puis sortir avant la fin : l’anneau revient au regroupement, sans confirmation. Entrer à nouveau, attendre le départ, puis comparer les résultats individuels au groupe présent à l’instant validé. Refaire en choisissant **Rester** ou en laissant expirer la fenêtre : aucun signal de départ ni crédit d’extraction. Confirmer l’absence de repère résiduel à la manche suivante.


### Relais et passage nord

Dans `ASSAULT`, rétablir les relais dans les deux ordres. Au premier, vérifier la confirmation **Relais A/B rétabli** et la direction du relais restant quand aucun soin ou secours n’est prioritaire. Au second, le résumé annonce le passage nord s’il est réellement ouvert, sinon seulement le réseau rétabli et les nouveaux prix. La flèche de porte ne doit pas viser au travers d’un mur, depuis la passerelle ou trop loin.

Regarder les deux bords du seuil : les balises au sol s’allument depuis la porte en s’éloignant, ou d’un seul coup avec Mouvement réduit. Elles ne s’affichent que sur un sol proche du niveau du quai. Les traverser librement des deux côtés. Relancer avec un joueur dans la baie : le signal au sol doit s’éteindre même si la fermeture physique attend que le seuil soit libre. Vérifier également l’absence de signal sur une carte sans passage compatible.


### Première partie, sans fenêtre de tutoriel

Partir d’une partie naturelle, sans attribut de scénario Studio et avec un record de zéro. Vérifier la consigne de déplacement au compte à rebours, le rappel de tir au début de la vague 1, puis le rappel de rechargement uniquement quand le chargeur réellement confirmé est bas. Il disparaît dès que le serveur confirme un rechargement. Comparer écran tactile (FIRE/RLD), clavier-souris et manette (RT/R2 et X/Carré). Aucune de ces consignes ne doit recouvrir des commandes ou remplacer un signal urgent.

Après la première vague, vérifier que le bonus affiché correspond aux points réellement versés et que le module est annoncé seulement tant qu’il est proposé. Aucun clic n’est nécessaire pour continuer. Les joueurs avec un record existant, les scénarios préparés et une relance après la première manche ne doivent pas refaire le tutoriel.


### Arrivée après le départ et suivi de l’escouade

Connecter un client alors qu’une vague est en cours : il suit un équipier vivant, et le texte différencie l’arrivée à la prochaine vague, une escouade pleine ou l’attente de la décision d’extraction. Avec plusieurs équipiers debout, le bouton de suivi permet d’en choisir un autre. Si l’équipier quitte ou tombe à terre, la caméra reprend un autre survivant sans accorder de nouveau personnage ni de commande de combat.

Valider un retour réussi avant la vague suivante et une réapparition lente : l’arme, le réticule et les commandes de combat restent masqués en observation et reviennent quand le personnage est prêt. Comparer un joueur réellement mort à un joueur à terre : ce dernier conserve sa propre caméra pour le secours. Vérifier également l’entrée de deux nouveaux joueurs pour une place : les réservations existantes sont conservées et les arrivants sont admis dans l’ordre de connexion. Aucun droit au résultat de la vague en cours n’est accordé à un spectateur.

### Bilan et revanche

Comparer une fin au chrono avec l’escouade encore active, une fin sans survivant actif, et une extraction. Vérifier le nombre d’infectés encore à éliminer, ou le nombre effectivement dans le cercle au départ. En scénario `ASSAULT` et `FRACTURE`, comparer une défaite avec le boss encore présent et une défaite subie après l’avoir éliminé : le conseil de boss ne doit apparaître que dans le premier cas. Il ne désigne pas le boss comme cause de chaque mort.

Laisser expirer une extraction non armée, refaire en quittant le cercle, puis voter **Rester**. Seules les extractions réellement manquées doivent donner un conseil de regroupement au bilan suivant ; le vote n’est pas un échec. Vérifier le conseil relatif aux secours à deux, les statistiques personnelles, puis le compte à rebours **Rejouer** quand personne n’est prêt, quand tous votent et quand un équipier quitte. Le vote ne change ni les gains ni les records.


### Repères d’Encerclement

En `PINCER` sans les effets audio, vérifier qu’un message directionnel apparaît après une vraie arrivée d’infectés, pas quand une entrée reste obstruée ni lorsqu’un rig est remplacé. L’indication est volontairement approximative et disparaît rapidement : elle désigne un secteur d’arrivée, pas le trajet des infectés. À deux, se tourner dans des directions opposées : le côté affiché doit s’ajuster à chaque écran. Vérifier également l’absence de repère pour les joueurs à terre ou en observation, et la priorité des alertes urgentes. La cadence, les points d’apparition et leurs règles de sécurité ne changent pas.


### Postes de soins et d’armure

Le prix reste sur l’[invite native de Roblox](https://create.roblox.com/docs/fr-fr/ui/proximity-prompts). Le texte personnalisé indique les PV ou points d’armure que ce joueur peut réellement récupérer, ainsi que les points manquants si nécessaire. Commencer un maintien puis faire changer le gain (soin d’équipe) ou le prix (relais) : le serveur accepte un changement favorable, mais ne débite rien si le gain diminue ou si le prix monte. Vérifier également l’annulation du maintien et la distance après déplacement. Les casiers d’équipement et les tarifs ne changent pas.

Dans `STATIONS`, contrôler à deux que le poste affiche des gains différents à chaque client, sans écraser sa plaque de prix. Après un soin, le reçu doit donner le gain et le coût exacts. Sur mobile, vérifier le maintien tactile, les nombres à virgule en français et une seconde visite au poste avec les PV pleins.

### Achat d’équipement

Dans `STATIONS`, les 650 points permettent de vérifier **Mistral** (360 pts), puis **Onde** (il reste 290 pts, donc manque 170 pts). Relâcher tôt le maintien de Mistral ne doit rien débiter. Après un maintien complet, vérifier le reçu « Mistral débloqué · 360 pts », l’équipement automatique existant et « Déjà débloqué » au retour devant le même casier. Réessayer ne doit rien coûter. Le coéquipier garde son solde et ses offres : le déblocage est individuel et ne vaut que pour la partie. Tester ces étapes en mode tactile et vérifier qu’un avertissement de boss n’est pas recouvert par le reçu. Les noms correspondent aux modèles Blender ; ce contrôle n’atteste pas leur montage.

**Allée des casiers** : depuis les deux accès, les enseignes doivent être visibles en approchant sans passer au travers d’un mur (losange Ronde, trois barres Mistral, deux traits Onde, prisme cruciforme, ligne Horizon). Sur écran tactile, distinguer les cinq formes sans se fier aux couleurs. Traverser la rangée et viser à travers les montants pour confirmer que le décor ne bloque ni déplacement ni requête de visée. Aucun import de modèle requis pour ces enseignes.

**Guide facultatif** : dans `STATIONS`, toucher **CASIERS** pendant la préparation (une fois le choix de module quitté). Le premier casier verrouillé est sélectionné ; **CASIER SUIV.** passe au suivant sans achat. Sur le clavier, demander directement un emplacement verrouillé doit aussi le sélectionner. Vérifier le montant restant, « contourner » plutôt qu’une flèche à travers un obstacle, et « ici » près du casier. Le guide doit céder la place aux soins prioritaires, au secours, aux alertes de boss et à l’extraction. Il disparaît à l’achat, à la mort ou après 32 secondes ; aucun point dépensé si le joueur ne maintient pas la commande du casier.

**Bilan collectif** : finir deux vagues à deux, avec une élimination et un secours confirmés par un équipier. Les lignes « Équipe » doivent correspondre sur les deux écrans ; la ligne « Toi » doit rester individuelle. Après avoir délibérément voté pour rester, le bilan suivant doit dire « Équipe restée par choix » avec le numéro de la vague, pas « extraction ratée ». Un boss présent mais encore invaincu ne doit pas compter comme éliminé. Dans les scénarios accélérés, seules les vagues réellement terminées sont comptées (pas les vagues sautées). Vérifier que le bouton de revanche reste accessible en mode paysage sur petit écran.

**Revanche** : toucher « Prêt à rejouer » immédiatement en solo. Le bilan doit rester affiché au moins six secondes. À deux, voter tôt, puis annuler avant l’échéance : le nombre de prêts baisse et le départ automatique revient à dix secondes. Si tous les votes se rejoignent tard, vérifier le court compte à rebours, sans dépasser les dix secondes. Le même bouton autorise puis annule le vote ; aucune possibilité de voter depuis le mode spectateur. Le chrono du bouton constitue l’unique annonce du départ.

**Record personnel** : en jouant une partie normale dans Studio, un nouveau meilleur résultat doit indiquer « Record de session » (pas d’écriture DataStore). Les scénarios accélérés ne doivent pas déclencher de nouveau record. La revanche efface la notification du nouveau record, pas la valeur record. Dans le test automatisé de stockage, un retour vide de la sauvegarde affiche « Non sauvegardé » ; un record d’extraction n’est marqué « sauvegardé » qu’après confirmation de la valeur. Le test simulé n’écrit rien dans le DataStore public.

**Objectif d’équipe** : en partie normale, la première cible est l’extraction après la vague 5. Après une extraction réelle, la revanche avec la majorité de l’escouade vise la fenêtre suivante. En cas de défaite, la cible reste la même. En visant la vague 10, prendre quand même l’extraction à la vague 5 doit rester possible et être indiqué comme une réussite avant l’objectif. Avec une équipe principalement nouvelle, la cible revient à la vague 5. Vérifier la priorité du tutoriel et des alertes ; aucun bonus de points, changement de difficulté ou blocage d’extraction n’est ajouté. Les scénarios Studio accélérés n’alimentent pas cet objectif.

**Extraire ou continuer en solo** : dans la fenêtre d’extraction, le bouton « Continuer » doit annoncer la prochaine fenêtre (par exemple V10 après V5). Le toucher lance la confirmation existante de 1,5 s, annulable ; si la poursuite est confirmée, une seule annonce apparaît à la vague suivante. Pour sortir, maintenir la balise puis rester dans le cercle jusqu’au départ. À moins de 2,5 s de la fermeture, une balise non activée ne doit plus accepter un nouveau départ impossible. Une activation déjà confirmée garde son maintien. À deux, vérifier que le choix reste unanime et qu’armer la balise annule le vote de poursuite. Une expiration n’affiche jamais « Poursuite confirmée ».

### Balisage des itinéraires dans la carte

Partir du point de ralliement : les chevrons bleus « 03 » longent les deux côtés du mur et indiquent les accès au hall, sans flèche au travers du passage verrouillé. Vérifier les plaques A/B aux relais, les trois traits aux rampes des quais et les quatre traits à l’approche de la sortie. Les traits sont lisibles même avec une palette désaturée. Faire un aller-retour par chaque côté et monter chaque rampe ; ni les panneaux ni les chevrons ne doivent influer sur les déplacements, les tirs, les rayons de visibilité ou les infectés. La génération laisse une marque de côté si le sol ou le tronçon immédiatement devant est occupé ; ces marques ne promettent pas un trajet complet sans obstacle.

**Plan du point de ralliement** : tourner vers le grand panneau et vérifier « Vous êtes ici », les casiers devant le départ, les deux postes derrière, puis la balise. Les deux itinéraires vers le hall contournent le portique sur le plan. L’indication « Raccourci ouvert » ne doit apparaître que si la porte est physiquement ouverte ; si le mécanisme de porte est indisponible, le panneau propose les accès latéraux. Le panneau haut en face du départ indique ces accès dès les premières secondes, sans masquer les casiers ni le terrain.

**Quais hauts** : faire les deux tours Est/Ouest. Depuis le sol, suivre « Rampe / Up » ; en haut, distinguer la sortie par la rampe (« Cour / Down ramp ») du retour par l’escalier. Vérifier les deux chevrons en les suivant, les tirets violets sur la pente et l’alignement avec les ouvertures de garde-corps. Si Studio modifie une rampe de sorte qu’elle n’arrive plus sur le quai, aucun nouveau chevron ne doit indiquer cette connexion. Toutes les nouvelles pièces sont décoratives et ne modifient ni les contrôles ni la collision.

**Intérieur du hall** : entrer par l’un des côtés avant d’alimenter les relais. Vérifier les trois baies A à l’ouest et les trois baies B à l’est, ainsi que l’allée centrale dégagée. N’activer que le relais A : seuls ses afficheurs et ses trois bandes en hauteur passent à « Actif ». Vérifier le B séparément, puis la remise à zéro après revanche. Ces bandes sont émissives mais n’ajoutent ni projecteurs, ni flash, ni collision.

**Traverses des cours** : en partie normale, chercher la traverse fret à l’ouest et la traverse relais à l’est. Traverser chacune par dessous puis faire le tour par les deux côtés. L’ouverture centrale laisse dix studs de largeur et 8,2 studs de hauteur ; le placement conserve huit studs latéraux et huit studs à chaque entrée avant de construire. Vérifier en solo puis avec des infectés au sol, sans téléportation ni porte supplémentaire. En Studio, occuper le premier emplacement de test par un obstacle solide : la traverse doit prendre un autre emplacement valide ou ne pas apparaître, jamais se superposer. Les tests hors moteur ne prouvent pas le cheminement des infectés dans Roblox.

**Navigation des infectés aux traverses** : attendre qu’un infecté approche d’une traverse de biais, puis passer de l’autre côté. Il doit pouvoir s’aligner sur l’entrée ou contourner une paroi sans se déporter à travers le décor. Bloquer l’un des flancs en Studio : le trajet court doit être écarté ou recalculé, sans supprimer l’infecté et sans créditer une élimination. Vérifier aussi un joueur au-dessus de l’infecté : un point de passage ne doit pas être considéré comme atteint à travers un étage. Le système standard reste le repli si les trajets locaux ne passent pas.


**Peaux Blender des traverses** : importer les quatre modèles `CROSSING_…` du kit. La traverse fret reçoit la paire Ouest cuivrée et la traverse relais la paire Est bleutée. Omettre l’insert volontairement dans un exemplaire : son habillage natif doit rester visible, sans partie importée isolée. Avec les deux pièces, contrôler l’alignement des jambages et que ni la largeur (10 studs) ni la hauteur (8,2 studs) ne sont réduites. Les panneaux et les trois volumes physiques natifs restent en place. Aucun envoi vers Roblox ni rendu Studio validé par le contrôle des GLB.

### Repères des relais A et B

- Depuis chaque approche au sol, vérifier que les couronnes à quatre faces
  indiquent la lettre et l’état du relais, sans texte visible à travers le hall.
  A porte une barre cuivrée ; B deux barres bleues. Le texte d’état reste
  distinct des couleurs d’identité.
- Activer B avant A : seul B doit afficher « ACTIF / ONLINE ». Activer A,
  puis relancer : à la réinitialisation réelle des relais, les deux repères
  doivent revenir à « À RÉTABLIR / OFF ».
- Avec et sans les GLB d’objectifs, vérifier la silhouette, le prompt tactile
  à courte portée et la lisibilité à la distance d’approche. La couronne
  native ne crée ni collision, ni lumière supplémentaire, ni déclencheur.

### Passage nord : état et dégagement

- De chaque côté de N-01, le panneau indique les deux relais requis, ou
  nomme le relais manquant lorsqu’un seul est actif. Les bandes des circuits
  gardent les couleurs d’identité des couronnes A/cuivre et B/bleu.
- Vérifier les deux ordres A→B et B→A : « OUVERT » ne doit apparaître
  qu’une fois le volet réellement ouvert. Lors d’une perte de courant avec
  l’ouverture occupée, « DÉGAGEZ » remplace l’indication d’ouverture ;
  le volet se ferme seulement une fois la zone vide.
- Faire le parcours avec puis sans les habillages du hangar. Les indicateurs
  se trouvent en dehors de l’ouverture et ne modifient pas les collisions.

### Portique E-01 et consignes d’évacuation

- Repérer E-01 depuis l’arrivée et lire la consigne à pied puis sur mobile.
  Le portique reste derrière le cercle, visible hors fenêtre sans suggérer
  que la balise est disponible. Les deux faces affichent le même état.
- Activer la balise à deux joueurs, avec un joueur hors cercle : vérifier
  le compte réel 1/2. Entrer puis ressortir pendant le maintien : la consigne
  « RESTEZ DANS LE CERCLE » doit redevenir « REGROUPEZ-VOUS ».
- Sur une autre fenêtre, attendre la désactivation du bouton d’armement :
  le portique doit annoncer « TEMPS INSUFFISANT », puis « FENÊTRE FERMÉE ».
  Vérifier la lisibilité avec et sans le modèle de balise importé.

À la limite d’armement, vérifier ensemble le portique E-01, le repère au
centre du cercle, le titre HUD et la flèche. Tous doivent cesser d’inviter
à armer. Une balise déjà armée doit continuer de guider les retardataires
jusqu’à la fin de la fenêtre.

### Défenses G-01 et G-02

- Au lancement, vérifier `TZDefenseStations=2` et repérer le champ de
  la cour du fret et celui de la cour des relais. Le cercle peint correspond
  à un rayon de 10 studs sur le sol et n’ajoute aucune collision.
- Pendant une vague, tenir la commande tactile d’activation : champ gratuit,
  une utilisation par station pour toute l’équipe. Pendant 7 s au maximum
  les infectés ordinaires dans le cercle sont ralentis de 38 %. Aucun
  dégât, aucune gêne pour les joueurs, aucun cumul avec le ralentissement
  des tirs Cryogivre et aucun effet du champ sur les boss.
- Traverser la limite du cercle, essayer en hauteur et activer à deux en même
  temps. Vérifier la réactivation dès la vague suivante et l’arrêt à la fin
  de la vague, même si les 7 s ne sont pas écoulées.


### Leurre du parvis (L-01)

- Vérifier `TZLureStations=1` dans le dossier des défenses. Le socle ambre à quatre repères doit rester identifiable sans se fier à sa couleur. Vérifier l'accès au bouton sur mobile et l'absence de collision.
- En vague active, maintenir « Activer » près du socle. Le leurre gratuit ne peut servir qu'une fois par vague pour toute l'équipe. Il attire pendant 5 s les infectés ordinaires à moins de 16 studs, au même niveau et sans obstacle, puis ils reprennent la poursuite.
- Vérifier qu'un muret bloque l'effet. Un boss ou un infecté dont l'attaque a déjà été annoncée ne doit pas changer de cible à cause du leurre. Aucun dégât, point ou élimination ne doit être attribué au dispositif.
- Activer juste avant la fin d'une vague : l'effet doit cesser à la transition et la charge revenir au prochain assaut. Vérifier en solo, puis à deux joueurs activant le socle presque simultanément.


**Défenses sur le plan de départ** : si une position préférée est occupée, le
repère du plan doit suivre le socle de repli, pas les coordonnées du premier
choix. Un poste non posé n'a ni repère ni ligne dans la légende. Vérifier la
lecture de G-01/G-02/L-01 et de « prêt », « actif », « recharge » et « hors vague »
dans le format mobile ; le panneau de raccourci continue de refléter la porte.


### Balise d’armure (S-01)

- Depuis le plan de départ, rejoindre le secteur fret est. La balise verte a trois
  bandes empilées et huit repères au sol. Vérifier `TZSupportStations=1`,
  son accès tactile et l’absence de gêne pour la navigation.
- Réunir deux survivants blessés en armure, à moins de 9 studs du socle et
  au même niveau. Une activation pendant la vague ajoute jusqu’à 18 points
  d’armure par survivant, sans dépasser 60. L’activation est gratuite et
  ne recharge qu’à la vague suivante. Le plan et la balise reflètent cet état.
- Aucun gain à travers un obstacle, hors zone, à l’étage, ou à terre. Si
  personne n’est éligible, la balise reste prête. Deux activations presque
  simultanées ne doivent distribuer l’armure qu’une fois.


**Retours des défenses** : le joueur qui déclenche le givre ou le leurre voit
le temps restant, plafonné par la fin réelle de la vague. Chaque bénéficiaire
de la balise voit son gain exact (+8 à partir de 52/60, +18 si la réserve le
permet). Sans bénéficiaire, seul l’activateur voit « charge conservée ». Vérifier
que ces messages ne remplacent ni un secours ni une alerte de fin de vague.


**Infectés affectés** : près d’un champ givrant actif, un infecté ralenti
affiche un flocon ; près du leurre, un infecté effectivement détourné affiche
une flèche courbe. Vérifier la lisibilité et l’occultation derrière un mur
dans Studio, l’absence d’icône pendant un avertissement d’attaque, puis sa
disparition à la sortie du champ, à l’expiration ou à la fin de la vague.


**Défenses sous tension** : rétablir les deux relais dans les deux ordres.
Valider que les prochaines activations passent de 7 à 9 s pour le givre et
de 5 à 7 s pour le leurre. Le plan et la plaque indiquent la durée nominale
du poste prêt ; le HUD affiche le temps réel, tronqué si la vague finit.
Une charge déjà lancée conserve sa durée initiale. La balise d’armure et
la limite d'une activation par poste et par vague restent inchangées.

### Essai groupé DEFENSES

1. Dans la copie locale, lancer deux clients avec `IYStudioScenario=DEFENSES`
   et `IYStudioMinimumPlayers=2`. Sur le **serveur de test**, coller le contenu de
   [inspect_survival_defenses.lua](../tools/studio/inspect_survival_defenses.lua)
   dans la barre de commandes. Le script ne modifie rien. Il imprime une ligne
   `[TZ DEFENSES]` avec les positions réelles, les états, les durées, les gains
   d’armure et le nombre d’infectés affectés, sans nom ni identifiant de compte.
2. Capturer l’état de départ : quatre postes, aucune anomalie, givre 7 s, leurre
   5 s. Réactiver les deux relais et capturer les durées 9 s et 7 s.
3. En vague active, rejoindre S-01 ensemble sans prendre de dégâts. Capturer
   avant/après : 24 → 42 et 52 → 60, reçus +18/+8, une seule charge.
   Refaire avec un joueur hors zone ; il ne reçoit rien.
4. Attirer un infecté ordinaire dans le givre puis utiliser le leurre dans le
   parvis. Pendant chaque effet, reprendre une mesure côté serveur et une
   capture côté client. Le Brise-quai ne doit être ni ralenti par le champ ni
   détourné. Vérifier la lisibilité en préréglage mobile et la disparition
   des effets à la fin de la vague.
5. Conserver les lignes JSON et les captures avec le commit testé. Un instantané
   sans anomalie ne suffit pas à valider le rendu, la navigation ou le mobile.


**Silhouettes des défenses** : distinguer sans couleur les deux montants
verticaux du givre, les deux caissons du leurre et les trois cartouches
horizontales de l’armure. Les témoins doivent rester lisibles de dos et ne
briller que pendant l’activation, sans flash. Le script de diagnostic ne doit
signaler aucune nouvelle collision ou modification d’interaction.


**Approches balisées** : chaque poste peut avoir jusqu’à deux approches
courtes, indiquées par des chevrons au sol. Ils convergent vers le poste
depuis le vrai emplacement retenu. Aucun chevron ne doit être posé sur
une rampe, à un étage ou devant un obstacle entre le repère et le poste.
Le diagnostic affiche leur nombre ; zéro est acceptable si aucun passage
n’a l’espace requis. Confirmer le sens et la lecture sur mobile.


**Signal d’escouade** : à deux, déclencher un champ depuis le même secteur.
Le deuxième joueur, debout, au même niveau et à moins de 28 studs sans mur,
voit le code du poste et le temps restant. Refaire de l’autre côté d’un mur
ou depuis la passerelle : aucun signal. Les reçus personnels, les secours et
la fin de vague doivent rester prioritaires.


**Bilan des défenses** : terminer une manche avec et sans activation. La ligne
personnelle compte les postes effectivement déclenchés par le joueur et le
total d’armure réellement distribué lors de ses activations. Un échec, un
doublon ou une balise sans bénéficiaire ne comptent pas. En petit format,
vérifier que le conseil et le bouton de relance restent lisibles. Relancer et
confirmer l’absence de report entre les manches.


**Secours en cours sur le HUD** : dans le scénario RESCUE à deux clients,
vérifier que le sauveteur lit « Maintiens » et que le joueur à terre voit
la progression ainsi que le délai qui lui reste. Relâcher tôt, s’écarter
ou interrompre le secours : les deux messages doivent disparaître, sans
gain. La progression ne dépasse pas 90 % avant la confirmation du serveur.


**Maintien du secours** : dans RESCUE, essayer un maintien complet sur
écran tactile et clavier, puis relâcher avant la fin et laisser un autre
joueur reprendre. Le serveur ne confirme et ne crédite que le maintien
valide en cours, même si le relâchement final est reçu juste avant la
confirmation. Vérifier également l’annulation si le sauveteur s’éloigne.


**Renfort en cours de manche** : rejoindre à partir de la vague 5 et attendre
le déploiement normal. À la prochaine préparation, le renfort doit recevoir
le choix de son premier module, puis celui du second à la préparation suivante.
Vérifier « Passer », l’interdiction du doublon et l’absence de carte pendant
l’assaut. Les autres joueurs gardent leurs propres choix ; le chrono de
préparation ne doit pas s’allonger. À la manche suivante, le rattrapage est effacé.


**File des renforts** : avec une escouade presque complète, faire rejoindre
deux renforts dans l’ordre inverse de leurs identifiants. Le premier peut
entrer au prochain point de déploiement si l’équipe tient ; le second voit
sa position dans la file et ne reçoit aucune promesse de place. Après
admission du premier, le second passe en tête même si l’escouade est pleine.
Quand un siège se libère, vérifier le changement d’indication sans faire
apparaître un joueur au milieu de la vague. Un membre éliminé garde sa place.


**Déploiement retardé** : un chargement de personnage qui dépasse la
préparation ne doit pas faire apparaître un renfort au milieu d’un assaut.
Le joueur garde son siège en spectateur, sans action de combat ni défaite
comptée, puis le déploiement est retenté à la préparation suivante. Vérifier
sur deux clients le retour de la caméra et celui du sélecteur de modules.


**Protection de déploiement** : entrer comme renfort ou réapparaître après
une élimination. Les trois secondes de protection commencent au lancement
effectif de la vague, pas au chargement du personnage pendant la préparation.
Elles ne sont pas renouvelées à la vague suivante pour un survivant resté
debout, et ne remplacent pas une protection de secours plus longue.


**PV du boss** : dans ASSAULT et FRACTURE, confirmer que le HUD affiche
son nom et les PV restants en pourcentage uniquement après son arrivée.
Réduire ses PV puis l’éliminer : la lecture doit suivre la vie du boss et
disparaître sans attendre la fin de la vague. Les avertissements d’attaque,
les secours et le chrono urgent restent prioritaires.


**Alertes de zone des boss** : avec deux joueurs et le son coupé, laisser
un joueur dans le cercle, l’autre à l’extérieur ou sur la passerelle.
Seul celui qui se trouve dans la surface et à la bonne hauteur doit voir
le message d’esquive. Refaire avec les deux fissures du Déphaseur. La
sortie de la zone, la fin de l’attaque ou l’élimination du boss effacent
l’alerte. L’onde reste évitable derrière un obstacle ; les règles de dégâts
et les durées des attaques ne changent pas.
