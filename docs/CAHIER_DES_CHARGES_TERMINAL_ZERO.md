# TERMINAL ZÉRO — Cahier des charges produit

**Statut :** référence de conception pour la branche survie. Les nombres sont des cibles à mesurer, pas des résultats acquis. Une compilation ou un test Luau ne vaut pas validation dans Roblox Studio ou sur téléphone.

> **Promesse :** survivez en escouade aux vagues d’un terminal condamné. Combinez vos modules, rallumez le quai, puis choisissez : extraire l’équipe ou risquer une vague de plus.

## 1. Identité et public

- **Nom du jeu : TERMINAL ZÉRO.** Même marque en français et en anglais, éventuellement écrite Terminal Zero dans une recherche. Le dépôt et les identifiants historiques restent inchangés. Le jeu public n’est pas renommé par une modification GitHub.
- **Format :** FPS PvE Roblox, jouable immédiatement en solo ou avec 2 à 8 joueurs, mobile et PC d’abord, manette ensuite. Le mode Zombies est le produit ; pas de PvP ni de bots déguisés en joueurs.
- **Ambiance :** fret industriel nocturne, silhouettes lisibles, sirène d’alerte, lampes ambre puis turquoise, horreur stylisée sans gore graphique. Tout le contenu doit être original, incluant la carte, les créatures, les noms, l’interface et les sons.
- **Références :** [Black Ops Zombies](https://www.callofduty.com/guides/blackops6/zombies/call-of-duty-guides-black-ops-6-round-based-zombies-terminus) pour les vagues, la pression, les achats de manche et le réseau à remettre en route ; [Zombie Waves sur Google Play](https://play.google.com/store/apps/details?id=com.ddup.zombiewaves.zw) pour les parties courtes et les améliorations qui se combinent. Les deux inspirations dictent des mécaniques, pas une direction à copier.

## 2. La boucle qui doit donner envie de rejouer

1. **Entrée directe.** Pas de boutique ni de tutoriel bloquant. Le premier objectif se lit en une phrase ; les commandes s’expliquent au moment où elles servent. Cible : premier engagement en moins de 45 secondes après l’arrivée en jeu, chargement de la place mesuré à part.
2. **Vagues et choix.** Tenir une vague rapporte de quoi investir. Le premier choix arrive à la fin de la vague 1 : trois modules originaux qui expliquent clairement leur effet. Le choix reste personnel ; si le joueur ne décide pas pendant la pause, il peut laisser passer sans retarder l’escouade.
3. **Synergies, pas inflation.** Trois styles de jeu complets dès la sortie : **Bobine** (chaînes sur les groupes), **Cryogivre** (ralentissement et contrôle de zone), **Secouriste** (protection temporaire et équipe). Cible : 12 modules, 3 synergies nommées, 2 solutions viables par style. Le choix d’un module transforme une décision de jeu, pas juste un pourcentage. Les modules s’effacent à la fin de la manche. Aucun module obligatoire, aucun achat Robux requis.
4. **Carte qui change la partie.** Les deux relais ouvrent un raccourci et une station à prix réduit ; la route de secours reste praticable hors courant. Chaque zone a une silhouette, un repère et un usage. Pas d’objectif obligatoire de résolution opaque ; l’équipe peut comprendre sans guide externe.
5. **Un point culminant.** Première tentative d’extraction après la vague 5, cible de 7 à 12 minutes pour un groupe découvrant le jeu et survivant. Un spécial à contre-jeu lisible précède ce premier départ. Refuser l’extraction lance la suite, avec un deuxième pic à la vague 10 puis un mode sans fin équilibré par densité, composition et rythme, pas uniquement par les PV.
6. **Fin mémorable.** Bilan immédiat : vagues tenues, motif de fin, équipe, module décisif, record. Rejouer en une action sans recharger inutilement. Cartouche de partage facultative pour une extraction serrée ou un record, sans récompense de parrainage obligatoire.

## 3. Périmètre et ordre de réalisation

| Jalon | Livrable exigé | Condition de passage |
|---|---|---|
| **J1 : boucle jouable** | Un terminal original, solo et escouade, vagues 1–5, kit de départ, au moins 3 familles d’infectés lisibles, secours, relais, extraction, bilan, FR/EN. Importer les 6 modèles Blender v3 dans une place locale et conserver les volumes de collision. | Validation Studio en solo et à deux clients, puis sur Android. Aucun blocage sur les cas de reconnexion, d’arrivée en cours de vague, de défaite, de relance ou de regroupement. Zéro publication automatique. |
| **J2 : profondeur de la partie** | Modules et trois styles, raccourci activé par le courant, spécial de vague 5 et menace de vague 10, deux parcours naturels autour du terminal, bilan qui explique le build. | Les choix apparaissent avant la vague 2, sont jouables au tactile, ne bloquent pas les autres et ne persistent pas hors de la manche. À puissance égale, au moins deux styles donnent régulièrement une extraction dans des essais comparables. |
| **J3 : jeu publiable** | Inviter un ami et rejoindre sans lobby imposé, défi hebdomadaire à règles communes, records séparés solo/escouade et défi, cosmétiques gagnables, retour fiable après interruption, fiche Roblox et visuels issus du vrai gameplay. | Critères ci-dessous satisfaits, vérification achats/records et rollback. Publication seulement à la demande du propriétaire. |
| **Après la sortie** | Variantes hebdomadaires et contenus réutilisant la carte ; deuxième carte seulement si la première retient les joueurs. | Prioriser ce que les données et les parties observées montrent ; pas de dépenses publicitaires pour masquer une mauvaise première session. |

**En place dans la branche, pas encore validé en jeu :** vagues et difficulté, trois types d’infectés, secours, économie de manche, deux relais avec remises, extraction, HUD, records, éclairage, signalétique. Les six GLB sont prêts ; leur intégration et leur rendu dans une vraie session Studio ne sont pas prouvés. Le premier choix entre trois modules a été intégré côté serveur et dans le HUD. Leur équilibrage et le parcours tactile restent à mesurer. La première synergie coopérative, Surtension froide, est intégrée. Le catalogue complet de 12 modules, les autres synergies, le raccourci, les défis et les mécaniques sociales restent **à faire**.

## 4. Critères d’acceptation concrets

- **Première partie :** observer au moins 12 nouveaux joueurs, dont 6 sur téléphone ; 10 doivent expliquer l’objectif et faire un choix de module sans aide orale. Consigner médiane et P90 du premier engagement, de la fin de vague 1 et de la première extraction réussie, séparément par appareil et taille d’équipe.
- **Contrôles et clarté :** sur petit écran, visée et déplacement simultanés, changement de kit, secours et sélection de module sans zone tactile qui recouvre une autre commande. Contrastes suffisants et symboles en plus de la couleur. Pas de clignotement obligatoire ; mouvement réduit et réglages audio indépendants.
- **Fair-play :** le serveur décide des dégâts, points, secours, achats et records ; pas de double récompense ou de débit fantôme. Les vagues sont terminables en solo, à deux, à quatre et à huit. Un joueur qui rejoint attend la prochaine fenêtre sûre sans faire redémarrer l’équipe. Une attaque importante se reconnaît et peut être évitée.
- **Performances :** cible physique **30 i/s stables sur Redmi 13C** au profil léger, avec un P95 de temps d’image d’au plus 40 ms après dix minutes ; mesurer une vague chargée et noter les chutes prolongées. Cible **60 i/s sur un PC de référence**, configuration consignée. Côté serveur, plafonds de zombies et de calcul d’itinéraires ; pas d’augmentation du budget visuel avant mesures.
- **Production :** un lot groupé de tests Luau/Rojo et de parties dans Studio avant un jalon, dont au moins une extraction, une déconnexion, une défaite et une relance. Aucun blocage critique de départ, contrôle, sauvegarde ou achat. Chaque résultat précise moteur, appareil, version et scénario.
- **Économie :** gratuit, aucune pub forcée, aucune mécanique pay-to-win ni loterie payante. Après validation du jeu seulement : finitions, badges, emotes ou pack de soutien avec prix visibles. Les achats ne donnent ni dégâts, ni avantages d’escouade, ni accès privilégié aux classements.

## 5. Popularité : mesurer une chaîne, pas promettre la viralité

- **Donner envie de cliquer.** Fiche FR/EN, miniatures originales en situation réelle. Première image : trois silhouettes de joueurs près des balises turquoise, horde en approche, lecture à taille mobile. Deuxième image : choix de modules. Tester une seule variable à la fois avec les outils disponibles dans [Roblox Creator Hub](https://create.roblox.com/docs/discovery) ; pas de visuels trompeurs.
- **Donner envie de rester.** Mesurer entrée → première action utile → vague 1 terminée → module choisi → extraction proposée → fin → relance. Premier objectif produit : 70 % des nouveaux entrants qui arrivent en jeu terminent la vague 1 ; 25 % des joueurs qui voient un bilan relancent lors de la même session. Comparer solo/coop et tactile/PC pour localiser les départs.
- **Donner envie de revenir et d’inviter.** Un défi hebdomadaire rejouable, des records distincts et une invitation en un geste depuis le bilan. Cibles internes d’apprentissage : rétention J1 ≥ 20 % et J7 ≥ 7 %, sur au moins 300 nouveaux joueurs avec cohortes arrivées à maturité. En dessous : corriger d’abord le plus gros abandon. Ne pas traiter des petits échantillons comme une preuve.
- **Mesurer sobrement.** Événements de partie et de performance agrégés, sans chat, coordonnées privées ni identifiants externes. Définir les dénominateurs avant chaque comparaison et séparer le trafic de test du trafic réel. Budget initial : **0 € de publicité**.
- **Règle de priorité :** stabiliser les premières minutes et obtenir des parties complètes, puis approfondir les builds, ensuite investir dans la découvrabilité et les cosmétiques. Refuser ce qui retarde un jalon sans améliorer la clarté, la rejouabilité, le jeu à plusieurs ou la fiabilité.

**Prochain lot recommandé :** vérifier le premier choix de modules après la vague 1 en solo et à deux, sur la même place de développement que les six GLB ; puis ajouter le raccourci alimenté et une deuxième synergie qui fonctionne aussi en solo. Cahier à mettre à jour quand une mesure réelle contredit une hypothèse.
