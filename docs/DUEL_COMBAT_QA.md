# Comparaison du combat en duel

La référence publique est IRON YARD v126. Comparer cette version et le candidat
dans les mêmes conditions. Pour un test local à deux clients dans Studio,
ouvrir le build de référence ou le candidat et lancer **Server & Clients**
avec deux joueurs. Un JobId vide sélectionne Sorting Bay en premier.
En ligne, relever l’arène affichée et prendre la revanche pour alterner entre
Sorting Bay et Freight Yard.

## Tir et commandes

- Au stand, tirer cinq premières balles d’AR-24 séparées par une pause d’au moins
  une demi-seconde, puis cinq rafales à la même distance. Comparer le départ,
  la visibilité de la cible et le retour du réticule.
- Avec le B‑8, viser le butoir, puis le bord d’une cible avec le butoir derrière.
  Attendre le retour du mécanisme entre deux tirs. Vérifier qu’une cartouche
  qui atteint la cible affiche une seule confirmation avec les plombs et les
  dégâts. Vider le chargeur et vérifier que le signal de disponibilité attend
  la fin du rechargement confirmé.
- Avec pistolet, sniper et couteau, comparer un tir suivi d’un second tir à la
  première occasion, puis un tir suivi d’un changement d’arme. Avec le sniper,
  répéter en visée. Refaire une séquence en ouvrant le menu Roblox et une autre
  en terminant ou en quittant la manche. Les anciens sons et effets ne doivent
  pas réapparaître à la reprise.
- En duel, tirer immobile à 5, 15 et 50 studs, puis en déplacement. Tester la
  sortie de couverture et l’enchaînement glissade puis visée. Vérifier qu’un
  tir sur un couvert solide ne donne aucun dégât et qu’une touche validée
  correspond à la cible exposée.
- À la souris puis à la manette, garder la commande de visée enfoncée pendant
  un sprint, une glissade ou un rechargement. La visée doit revenir dès que
  l’action se termine. Après le menu Roblox ou une réapparition, la visée
  demande un nouvel appui. Sur Android, comparer un même glissement du bouton
  de tir sans visée, en ADS et dans la lunette, sur petit et grand écran.
- Au stand libre, suivre **TRACKING TARGET** en déplacement latéral. Vérifier
  que la tête et le corps se déplacent ensemble, puis abattre la cible et
  vérifier sa réapparition. Lancer un défi de 30 secondes pendant cette
  réapparition. Les cinq cibles fixes doivent être les seules présentes
  jusqu’à la fin du défi.
- Lancer le couteau rapide puis sélectionner le couteau ou une autre arme
  avant le retour automatique. La sélection manuelle doit rester active.
  Refaire le geste à l’ouverture du menu et en fin de manche. Avec l’AR‑24,
  maintenir le tir jusqu’au rechargement automatique et vérifier la reprise
  dès que le serveur confirme le nouveau chargeur.

Filmer l’entrée et l’écran ensemble à 120 i/s ou plus si possible. Pour chaque
tir, compter séparément les images entre l’appui et le premier effet local,
puis les images entre l’appui et la confirmation de touche. Le premier effet
doit être visible à l’image de jeu suivante. Noter la cadence du jeu et la
latence réseau, puis répéter à 30 et 60 i/s et avec latence simulée sur PC.

Dans le build candidat, **PERF → RÉPONSE DU TIR** résume les 48 dernières
mesures par arme avec le nombre d’échantillons, le P50 et le P95.
**Pose locale** mesure du traitement de l’entrée au calcul de la première
pose visible. La lunette du sniper masque cette pose. **Touche serveur**
mesure du même point de départ à la réception d’une touche validée, temps
de vol du couteau compris. Le profil utilise l’horloge du client. La vidéo
reste la mesure de l’entrée physique et de l’affichage à l’écran. Une
nouvelle capture PERF démarre une série de mesures vide.

## Lisibilité et performance

- Sur Sorting Bay, prendre des captures depuis chaque couple de départs,
  à l’entrée des deux allées et derrière le convoyeur. Comparer la silhouette
  de l’adversaire sur fonds clair et sombre, les bords de couverts et la
  signalétique. Refaire en ECO sur petit écran puis en BALANCED et QUALITY.
  Contrôler en particulier les repères de départ au sol, les deux plaques
  du convoyeur et les bords visibles des piles, palettes et armoires.
- Pour chaque build et profil, utiliser **PERF → MESURER 240 IMAGES** trois
  fois par scène. Scènes retenues : rafale au stand, 1v1 en sortie de couvert,
  traversée des deux allées et FFA avec quatre bots. Sur le téléphone de
  référence en BALANCED, viser un P95 d’au plus 33,3 ms et un P99 d’au plus 50 ms.
- Associer à chaque capture le build, l’appareil, le profil, la scène, le
  nombre de combattants, le ping, le P95/P99 et le résultat visuel.

## Rythme et transitions

Jouer cinq séries sur Sorting Bay en utilisant les départs alternés existants.
Ouvrir **PERF** avant la première manche, avec un seul observateur par serveur.
**TEMPS DES DUELS** garde jusqu’à 24 manches terminées dans cette session.
Relever le temps jusqu’à la première touche serveur, la durée de la manche,
le verdict, le départ du vainqueur et l’arme de la dernière élimination
lorsqu’elle conclut la manche. Faire une capture après chaque série.
Si un problème se répète, comparer une seule variante au candidat de référence
sur la même série de scénarios. Tester ensuite Freight Yard, le parcours
1v1 à deux comptes et le parcours 2v2 à quatre comptes, de l’invitation au
retour FFA, avec une revanche et un forfait dans chaque format.
Vérifier le verdict d’intermanche après une élimination, un double KO,
une égalité de santé au chrono et, en 2v2, un avantage de survivants.
Chaque nouvelle préparation doit effacer le verdict précédent.

Tester un saut pendant la glissade, puis sauter une seconde fois pendant la
même glissade. La seconde demande ne doit donner aucune impulsion de glissade.
Tester aussi un franchissement suivi d’une élimination ou d’une fin de manche
avant l’arrivée sur le rebord. Une réapparition doit conserver son point de départ.

Les temps d’image, le toucher Android, la lecture du rendu dans Roblox et
les transferts entre serveurs sont des résultats à relever en jeu.
Les simulations Luau confirment les règles et les transitions exercées en CI.
