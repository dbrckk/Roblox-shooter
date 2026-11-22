# IRON YARD — Recette de publication

Le 1v1 sur Sorting Bay sert de référence pour le combat. Étendre la validation à Freight Yard, au 2v2, au FFA et au stand. Le candidat est accepté quand les seuils ci-dessous sont mesurés sur le build publié et que le parcours complet est vérifié sur les périphériques prévus.

## Identifier les builds

| Élément | État |
| --- | --- |
| Référence publique | Place **v126**, publiée le **20 novembre 2026**. SHA `1ce2ddf89b94d43d7018dbcb3e9384f8a0a16ce5`. [Publication Roblox](https://github.com/dbrckk/Roblox-shooter/actions/runs/44741072980) · [Build Rojo](https://github.com/dbrckk/Roblox-shooter/actions/runs/44740993263) |
| Copie locale de référence | Utiliser un fichier Rojo construit depuis le SHA officiel de la v126. Vérifier le champ **BUILD** de l’écran de résultats avant de filmer. |
| Candidat | Utiliser l’artefact Rojo du commit relu sur la branche de validation. Le compte rendu de recette associe le SHA, le fichier et le lien CI. Ajouter la Place Version après publication. |
| Essais moteur | **À mesurer** sur le candidat. Les simulations Luau et les contrôles Python documentent des comportements hors moteur. |

Construire avec les versions Luau et Rojo épinglées dans la CI. Consigner le SHA Git dans le build avec `scripts/stamp_build.py`, puis vérifier que l’identifiant **BUILD** de l’écran de résultats correspond au SHA joué. Recommencer les essais concernés après chaque correction du candidat.

## Matrice d’acceptation

| Essai | Procédure | Acceptation | État candidat |
| --- | --- | --- | --- |
| Première partie | Cinq personnes qui découvrent IRON YARD, dont trois sur Android et deux sur PC. Chronométrer depuis le premier contrôle du personnage. Donner l’objectif « tire, recharge, trouve les duels », puis laisser le briefing guider la personne. Inclure une arrivée en fin de FFA et une ouverture des réglages pendant un conseil. | Au moins **4 sur 5** terminent les trois actions en **90 s** sans aide. Deux actions depuis le HUD suffisent pour lancer la recherche 1v1. Les commandes restent accessibles pendant le briefing et le menu duel. | À mesurer |
| Commandes et combat | PC clavier/souris, manette et Android tactile en paysage. Suivre le protocole du duel pour les cinq armes, le couvert, les rechargements, la reprise de visée, la sortie du menu Roblox et le couteau rapide. Tester la manette après une transition de menu. | Effet local visible à l’image de jeu suivante sur les tirs essayés. Une touche confirmée par le serveur, aucun dégât à travers un couvert et aucun tir maintenu reporté après le menu ou la réapparition. Les boutons tactiles restent séparés du joystick et du saut Roblox. | À mesurer |
| Rendu et fluidité | Comparer le même Android, la même résolution et les mêmes profils avec la v126. Faire trois captures `PERF` de 240 images par scène en BALANCED, au stand pendant une rafale, en duel, dans les deux allées et en FFA avec quatre bots. Vérifier les silhouettes, l’ADS et les matériaux en ECO et QUALITY, sur Android puis PC. | En BALANCED, **P95 ≤ 33,3 ms** et **P99 ≤ 50 ms** sur le téléphone de référence pour chaque scène. Les silhouettes, les couverts, le réticule et l’état des armes restent lisibles. Les diagnostics indiquent les assets chargés et leurs éventuels remplacements. | À mesurer |
| Jeu en réseau | Jouer cinq séries sur Sorting Bay avec départs alternés et relever les temps de première touche, la durée et la raison de fin dans `PERF`. Tester ensuite trois parcours nominaux par format, avec deux comptes en 1v1 puis quatre en 2v2. Inclure invitation, transfert, revanche, forfait et retour FFA. Faire aussi un parcours de récupération par format avec un participant qui quitte pendant la transition. | Trois parcours nominaux achevés par format, dont un retour groupé 2v2 dans le même serveur FFA. Un transfert interrompu débouche sur un état de retour ou de réessai explicite dans la fenêtre prévue de 40 s. Aucun joueur bloqué en préparation ou réintégré à tort après un forfait. Noter séparément le temps de recherche et celui du transfert. | À mesurer |
| Progression réelle | Sur la place publiée, utiliser des comptes de recette. Gagner des XP, terminer un objectif quotidien, équiper une finition et établir un record pour chaque mode du stand. Noter les totaux et les états de sauvegarde, attendre leurs confirmations, puis quitter et rejoindre. Refaire un aller-retour rapide après un gain. | XP, compteurs, objectif, finition et records déjà confirmés sont conservés à la reconnexion. Le gain en attente est présenté comme tel et les réessais ne doublent aucun gain. | À mesurer |

Détails des gestes, scénarios et captures. [Protocole de comparaison en duel](DUEL_COMBAT_QA.md)

Utiliser **Studio → Server & Clients** pour les scénarios locaux à deux ou quatre clients. Réserver les tests de transfert Roblox et de persistance aux comptes de recette sur la place publiée. Le mode Studio laisse les sauvegardes en mode session. Exercer les pannes et les écritures répétées dans les simulations de progression. En production, passer par le parcours normal de jeu, de sauvegarde et de reconnexion. [Contrats de transitions](MATCH_TRANSITIONS.md) · [Contrats de progression](PROGRESSION_PERSISTENCE.md)

Pour chaque relevé, consigner l’horodatage UTC, le SHA, la Place Version ou le mode Studio, le scénario, l’appareil et son système, la résolution, le périphérique, le profil, le nombre de joueurs et le ping. Joindre les valeurs de référence et du candidat, le verdict **Réussi**, **Échoué** ou **À mesurer**, puis une capture, une vidéo ou un journal expurgé. Indiquer le défaut reproductible et le scénario à rejouer pour chaque échec. Conserver les preuves dans le compte rendu associé au SHA.

## Publication et surveillance pendant 48 heures

1. **Avant la mise à jour publique**, exécuter la CI du SHA exact, valider tous les scénarios réalisables dans Studio et relever la v126 sur Android. Lancer le contrôle à blanc du circuit public pour confirmer la destination et le propriétaire. Consigner le dernier build stable et la méthode de retour arrière avant l’autorisation de mise à jour.
2. **À la publication autorisée**, utiliser le circuit public existant. Consigner le run GitHub, le SHA, la Place Version retournée par Roblox et l’heure UTC. Rejoindre un nouveau serveur et vérifier le BUILD avant de recueillir les premières mesures live. Si le POST a confirmé une version mais que le contrôle suivant échoue, vérifier l’historique de la place avant tout nouvel envoi.
3. **Pendant les 48 heures suivantes**, vérifier le démarrage, un FFA, les duels et les sauvegardes sur des serveurs du nouveau build. Relever les incidents et signaux disponibles dans Creator Dashboard à **H+0**, **H+24** et **H+48**. Reporter les essais Roblox et Android qui restent à mesurer dans le compte rendu. Clôturer la validation après le passage de la matrice et 48 heures sans défaut critique.
4. **En cas de défaut critique confirmé**, suspendre les nouvelles mises à jour et consigner le BUILD, le scénario et l’impact. Une connexion bloquée, un combat inutilisable, une partie impossible à rejoindre ou quitter, ou un gain confirmé perdu ou dupliqué déclenche le retour à une version stable compatible avec les sauvegardes. Suivre la procédure de republication du propriétaire. Vérifier le BUILD restauré sur un nouveau serveur, rejouer le contrôle PC et Android et confirmer la reconnexion d’un compte de recette.

[Circuit public et procédure de retour arrière](PUBLIC_ROBLOX_PUBLISHING.md)
