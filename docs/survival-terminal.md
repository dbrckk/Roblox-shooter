# TERMINAL ZÉRO : Survie au terminal

Voir le [cahier des charges produit](CAHIER_DES_CHARGES_TERMINAL_ZERO.md) pour les objectifs et critères de sortie.

Branche de développement PvE, indépendante du jeu publié. Ambiance et contenu originaux : une équipe de 1 à 8 joueurs défend un terminal industriel contre des infectés. La difficulté monte par vagues. Un joueur à terre a 18 secondes pour être relevé par un coéquipier proche. Il ne peut pas tirer ni utiliser le poste de soins avant d’être relevé. Les joueurs éliminés peuvent revenir entre deux vagues ; si l’équipe tombe ou dépasse le temps de vague, elle repart de la vague 1. Les éliminations donnent 100 points de manche, sans XP ou classement PvP. Le poste de soins coûte 200 points et rend jusqu’à 45 PV. Le poste de protection coûte 350 points et fournit 60 points d’armure. L’armure absorbe au plus la moitié de chaque attaque, tient d’une vague à l’autre tant que le personnage survit et repart à zéro à la réapparition. La fin de vague crédite 60 à 150 points aux survivants ; le HUD affiche le solde et l’armure.

Toutes les cinq vagues, la balise au point de départ offre une extraction optionnelle. L’équipe a de 20 à 40 secondes, selon la distance du survivant le plus éloigné à l’ouverture, pour activer la balise et rester au complet dans le cercle pendant 2,5 secondes. Le HUD précise s’il faut rejoindre la zone, activer la balise, attendre l’équipe ou tenir jusqu’au départ. Si quelqu’un sort du cercle ou si l’équipe présente change, le décompte de départ recommence. Sans activation ou si le délai expire, les vagues continuent. L’extraction réussie clôt la manche sur une victoire.

Les attaques sont annoncées par un mouvement des bras, plus lent chez les infectés lourds. Les dégâts sont vérifiés après le geste : sortir de la portée, se couvrir ou rompre le suivi de la cible fait manquer le coup. L’animation des membres reste une présentation locale ; la tête et le torse restent alignés sur les volumes de combat.

Le Brise-quai apparaît à partir de la vague 5, à raison d’un seul par assaut. Plus grand et lent, il annonce une onde par un disque au sol fixe pendant 1,35 s au minimum. Sortir du disque, changer de niveau ou mettre une couverture entre soi et le centre évite l’onde. Éliminer le Brise-quai avant l’impact annule l’attaque.

Deux relais A/B peuvent être rétablis dans n’importe quel ordre. Le courant est alors rétabli pour toute l’équipe jusqu’à la fin de la manche : soins à 150 points, armure à 250. Avant cela, les deux services restent disponibles au tarif normal. La remise se calcule au moment de l’achat, côté serveur.

Le second relais ouvre aussi le passage nord à travers la cloison du hangar. La porte laisse passer les joueurs et les infectés, et le contournement reste praticable hors courant. Le prix des postes ne dépend pas du franchissement. La porte attend qu’aucun joueur n’occupe le seuil avant de se refermer au début d’une nouvelle manche.

L’équipement de départ inclut la carabine, le pistolet et le couteau. Les casiers près du départ débloquent des armes avec les points de la manche : revolver (320), Vector SMG (360), pompe (460), carabine de précision (620) et fusil de précision (780). Les achats ne sont pas débités une seconde fois, restent acquis jusqu’à la fin de la manche et ne touchent ni le compte ni le PvP. Le bouton « Arme suiv. » fait défiler uniquement les armes disponibles.

Le repère HUD privilégie l’extraction pendant sa fenêtre et un allié à terre pendant une vague. Sinon il indique les soins s’ils sont nécessaires et abordables, le prochain relais ou l’armure. Il indique direction et distance sans signaler la position des infectés.

Le repère d’un allié à terre indique aussi le temps restant avant son élimination. Le premier secours manuel réussi par joueur et par vague rapporte 75 points de manche ; le relevage automatique de fin de vague ne rapporte rien. Le HUD confirme le secours au sauveteur et la protection temporaire au joueur relevé.

Un infecté qui ne progresse plus recalcule son itinéraire, puis peut reprendre depuis un point libre hors de la vue proche de l’équipe. Le déplacement ne compte pas comme une élimination, ne soigne pas l’infecté et est suspendu s’il vient d’être touché. `IYSurvivalReentries` indique combien de reprises ont eu lieu dans la vague pour vérifier le comportement dans Studio.

Le bilan affiche le nombre de vagues tenues et le record personnel, puis détaille les modules choisis, les éliminations, les secours et les relais du joueur. Il met aussi en avant une action réellement comptée (synergie, secours, relais ou effet d’un module). Être dans une équipe extraite ne suffit pas à être marqué comme extrait individuellement. « Rejouer » écourte l’attente dans la même place si tous les participants encore connectés sont prêts, après au moins trois secondes de bilan. Sinon le redémarrage normal de dix secondes reste inchangé. Un spectateur ne peut pas voter. Les meilleurs scores de vague et d’extraction utilisent un DataStore séparé des statistiques PvP dans une expérience publiée. Les records sont sauvegardés aux jalons et à la fin de la manche ou au départ du joueur ; aucun score inférieur n’écrase un record supérieur. En Studio ou si l’enregistrement échoue, l’interface indique un record de session.

L’éclairage utilise quatre lampes de chantier sans ombres dynamiques. Elles passent de l’ambre d’urgence à une lumière plus claire quand le courant revient. Les assauts et l’extraction changent la teinte sans clignotement ; en mouvement réduit, seuls les états réseau restent. Aucun effet plein écran supplémentaire n’est ajouté.

## Charger les six modèles industriels

Dans une copie locale du jeu, importer les quatre GLB ajustés et les deux variantes de palette. Placer les MeshParts ou Models, nommés comme les fichiers sans leur extension, dans `ServerStorage.IRON_YARD_FittedInputs`. Le serveur aligne les visuels sur les huit conteneurs et cinq palettes existants. Les collisions, tailles et positions de la carte ne sont pas modifiées. Sans modèles importés ou si les dimensions sont invalides, le décor natif reste en place.

Vérifier `IYFittedVisualState` sur Workspace : `ACTIVE` confirme le placement serveur des visuels présents dans la copie ; `NATIVE_FALLBACK` indique que le décor natif est utilisé. Le code n’attribue aucun ID Roblox fictif et ne crée aucun asset dans le compte.

Le HUD affiche le temps restant pendant la vague à partir de l’horloge serveur et signale les vingt dernières secondes sans animation. Le bilan distingue le temps écoulé de la chute de l’équipe, et affiche le nombre d’infectés restants quand le délai est dépassé.

Les postes et les cinq casiers ont des plaques bilingues lisibles des deux côtés. Elles affichent le prix en jeu, y compris les remises après rétablissement du courant. Quatre petites balises matérialisent la zone d’extraction pendant sa fenêtre et changent de teinte à l’activation ou au regroupement. Elles n’ajoutent ni collision, ni ombre dynamique, ni clignotement.

## Modules de manche

Une fois la première vague tenue, chaque survivant dispose de l’intervague pour un choix gratuit et indépendant : Bobine (onde non létale de 18 dégâts sur deux cibles proches et visibles), Cryogivre (ralentissement 28 % pendant 1,5 s) ou Secouriste (+20 armure à la fin d’une vague, jusqu’au plafond, et protection de 5 s aux alliés relevés manuellement). Passer ou ne rien faire ne bloque pas la vague 2. Les modules durent une manche et ne modifient ni les données persistantes ni le PvP. Après avoir tenu la vague 3, chaque survivant peut ajouter un deuxième module différent, même s’il a passé ou raté le premier choix.

**Surtension froide :** une Bobine disponible qui touche un infecté ralenti par Cryogivre déclenche l’onde sans attendre l’élimination. Elle affaiblit jusqu’à deux infectés visibles (28 dégâts non létaux) et prolonge le ralentissement de la cible d’environ trois quarts de seconde si elle survit. La même application de Cryogivre ne déclenche la synergie qu’une fois et la Bobine garde sa récupération de 3 secondes. Les deux joueurs voient la confirmation en coopération. Avec les deux modules, un joueur solo doit confirmer un premier impact pour ralentir puis un deuxième impact pendant le ralentissement pour déclencher l’onde. Le vêtement de la cible ralentie prend une teinte glacée sans créer de lumière ou de contour à travers les murs.

## Début de manche

Le compte à rebours complet de neuf secondes commence dès qu’au moins un personnage est chargé côté serveur. Si aucun personnage n’est prêt au bout de 20 secondes, le serveur réessaie sans annoncer de défaite. Le HUD présente l’objectif de départ et le repère des relais en français et en anglais. Le temps de chargement côté serveur ne réduit plus la préparation ; l’affichage sur un client mobile plus lent reste à vérifier.

## Jalon Studio

Voir le [protocole reproductible des quatre scénarios](TERMINAL_ZERO_VALIDATION_STUDIO.md). Les scénarios locaux n’enregistrent pas de records et ne remplacent pas une partie normale.

- Démarrer en solo puis à deux clients ; vérifier l’entrée en vague 1 et le passage en vague 2.
- Simuler un chargement de personnage lent et vérifier que le compte à rebours ne démarre pas à zéro.
- Confirmer dégâts contre les infectés, absence de dégâts alliés, réapparition entre vagues et reprise après défaite.
- Vérifier le nombre d’ennemis actifs, la navigation autour des obstacles, le soin et le HUD mobile.
- Importer les six fichiers et vérifier le rendu des surfaces depuis les deux clients. Pas de publication à ce stade.

Aucun modèle, son, nom de carte ou visuel n’est repris de Call of Duty.
