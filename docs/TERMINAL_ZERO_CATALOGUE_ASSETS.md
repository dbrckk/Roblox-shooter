# TERMINAL ZÉRO : catalogue de production Blender

[Suivi des livraisons et jalons de fin](TERMINAL_ZERO_SUIVI_ASSETS.md).

Objectif : un terminal reconnaissable en miniature, des infectés identifiables avant de lire leur nom et un couloir de combat qui reste clair sur téléphone. Référence produit : [cahier des charges](CAHIER_DES_CHARGES_TERMINAL_ZERO.md). Priorités **P0** pour la première extraction, **P1** pour enrichir la rejouabilité, **P2** après mesures. Tout doit être original ; ne pas reproduire de personnage, carte, arme identifiable, logo, animation ni bannière des jeux de référence.

| Lot | Priorité | À créer ou refaire | Livraison et garde-fou |
|---|---|---|---|
| Infectés | P0 | **Brise-quai** : épaules blindées asymétriques, casque à visière fendue, signal ambre ; **Marcheur** : veste de manutention et démarche lourde ; **Sprinteur** : silhouette inclinée, protections légères ; **Cogneur** : masse du torse, épaules larges, palette ardoise. | 4 silhouettes. Meshes segmentés alignés sur le rig R6 existant, visuels séparés du volume de dégâts. Les télégraphes restent lisibles sans couleur. Pas de gore graphique. |
| Survivants | P0 | Opérateur de fret de base avec gants et bottes ; bras FPS compatibles avec les mains et animations existantes ; casque, sac compact, finitions Récupérateur, Technicien, Secouriste. | 1 base et variantes cosmétiques sur le même rig ; proportions et champ de vision constants. Ne pas refaire les quatre anciens modèles VANGUARD avant de valider la silhouette et la perf. |
| Arsenal fictif | P0 | Uniformiser les enveloppes visuelles de la carabine de départ et du pistolet, de l’arme de mêlée de service, puis des casiers : revolver, compact, pompe, précision, longue portée. | 8 familles en style industriel original. Modèles de jeu non fonctionnels ; versions proche/lointaine, mêmes points d’attache et animations existantes. Pas de reproduction de matériel réel, aucun réglage de gameplay dans Blender. |
| Structures majeures | P0 | Hangar principal : façades, toit, entrée, porte nord rétractable, gros encadrements, passerelles, rampes, escaliers, rails ; cour de fret ; zone de départ/extraction. | Rhabiller les volumes autoritaires sans changer les collisions. Porte : séparer châssis, battant et signaux. Tester les perspectives et l’ouverture depuis les deux côtés. |
| Interactions | P0 | Relais A/B, postes soins/armure, cinq casiers, balise d’extraction et quatre bornes, supports de plaques, modules Bobine/Cryogivre/Secouriste. | Familles visuelles par forme et couleur. Points d’interaction, états allumé/éteint, textes et prix dynamiques restent pilotés par Roblox. |
| Fret et décor | P0/P1 | Intégrer d’abord les **six GLB v3 existants** : conteneurs court/moyen/haut, caisse basse, palette filmée, cage acier. Ensuite : chariot, grue, palettes endommagées, bobines, tuyauterie, clôtures, grilles et câbles. | Ne pas refaire les six modèles avant contrôle Studio. Utiliser des variantes et des instances ; petits détails sans collision ni impact sur la navigation. |
| Signalétique et identité | P0 | Plaques TERMINAL ZÉRO, A/B, Nord, soins/armure, marquage danger au sol, numéros de quais, éclairage de chantier. | Signalétique en géométrie ou atlas léger ; textes traduisibles laissés au moteur. L’ambre signale l’urgence, le turquoise l’activité ; un symbole accompagne la couleur. |
| Animations et effets | P1 | Boucles marche/course, anticipation des attaques, bras du Brise-quai, chute/relevage, gestes relais, ouverture de porte et démarrage balise. | Conserver les fenêtres serveur. Les poses et repères ne modifient pas les hitboxes. Effets de givre, onde et extraction légers, sans clignotement obligatoire. |
| Extensions | P1/P2 | Spécial distinct de vague 10, variantes de poste, tenues et finitions débloquables, extension du terminal puis deuxième carte seulement si la première retient les joueurs. | Recycler d’abord atlas, matériaux et rig. Aucune variante payante n’améliore les dégâts ni la lisibilité de l’adversaire. |

## Ordre et critères de réception

1. **Brise-quai + kit infectés**, pour photographier le jeu et distinguer les cibles au premier regard.
2. **Intégrer les six GLB du fret**, puis remplacer relais, postes et balise : plus de valeur que des accessoires isolés.
3. **Remplacer les façades du hangar et la porte nord**, valider itinéraires et collision, puis les bras FPS et l’arsenal principal.
4. **Rendu et performance** : capturer une vraie vague sur une petite fenêtre, vérifier la silhouette en mouvement et dans les deux ambiances. Mesurer sur le Redmi avant de multiplier les objets.

| Type | Budgets de départ, à mesurer |
|---|---|
| Infecté courant | ≤ 2 000 triangles en jeu ; ≤ 650 à distance ; atlas partagé cible 512 px. |
| Spécial proche | ≤ 3 600 triangles ; ≤ 1 800 à distance ; six groupes anatomiques, montage visuel sans collision. |
| Accessoire interactif | ≤ 1 200 triangles ; panneaux et états activés identifiables sans textures lourdes. |
| Objet tenu près de la caméra | ≤ 5 000 triangles pour le modèle visible ; ≤ 1 500 en vue distante ; mipmaps/atlas partagés. |
| Structure | Panneaux réutilisables, matériau commun, collisions simples conservées ; préférer formes et contraste aux textures 4K. |

Chaque livraison garde le générateur ou fichier Blender source, le GLB, les unités et pivots, la provenance, un aperçu, les vérifications et l’état réel : **produit → vérifié hors moteur → importé → validé en jeu**. Aucun ID Roblox n’est inventé. Aucune publication requise pendant cette phase.

**Premier exemplaire :** Brise-quai v1, [GLB, générateur et rapports dans le dépôt](../assets/blender/terminal-zero/README.md). Six pivots et 3 468 triangles vérifiés hors moteur. Le GLB doit être testé dans Studio avant de remplacer le rig visuel actuel.

**Lot suivant produit :** [Marcheur, Sprinteur et Cogneur](../assets/blender/terminal-zero/README.md#infectés-courants-v1). Trois GLB sous 2 000 triangles, six primitives et un atlas embarqué commun de 128 px par personnage, validés hors moteur. Le [montage étalonné pour Studio](TERMINAL_ZERO_IMPORT_INFECTES.md) est prêt ; l’import et le rendu actifs des quatre infectés restent à vérifier.

**Repères produits :** [relais A/B, balise d’extraction et borne de périmètre](../assets/blender/terminal-zero/README.md#repères-dobjectif-v1), 872 / 596 / 232 triangles. Corps et lentille séparés ; le [montage lié aux états de jeu](TERMINAL_ZERO_IMPORT_OBJECTIFS.md) reste à vérifier dans Studio.

**Postes produits :** [soins, armure, casier générique](../assets/blender/terminal-zero/README.md#postes-de-service-v1), 572 / 660 / 792 triangles, vérifiés hors moteur. Le casier sert à cinq offres sans dupliquer le modèle.

**Modules produits :** [Bobine, Cryogivre et Secouriste](../assets/blender/terminal-zero/README.md#modules-de-manche-v1), 896 / 276 / 396 triangles. Les choix sont déjà jouables via les cartes ; le montage des visuels en Studio reste à faire.
