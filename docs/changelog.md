# Versions de l'app

Ce que chaque version a apporté, et ce qu'il faut savoir à son sujet. Les
notes pour les stores s'écrivent à partir d'ici (Play : 500 caractères par
langue).

## 1.1.33 (70) — à publier

- **Espace chargé public refait** (il faut le serveur à jour : fait,
  backend #597) :
  - Nouvel onglet **Classement** : podium et liste des chargés publics par
    personnes venues (ce mois, 7 jours, 30 jours, depuis le début, ou par
    émission), carte « Ma place », bandeau « À gagner » quand une
    récompense est écrite dans les réglages. Jamais l'argent des autres,
    jamais Public Media.
  - **Historique de l'argent** : toutes les lignes, avec recherche et
    filtres ; quand un soir est repris pour un autre chargé public, le gain
    reste et la retenue apparaît en rouge avec sa raison (« Pourquoi ? »,
    « Écris-nous »). Une notification FR/AR pour chaque retenue ou argent
    rendu, qui ouvre l'onglet Gains.
  - Accueil de l'espace plus vivant : solde animé, « Ma place ce mois-ci »,
    les 3 derniers mouvements.
  - Public Media : ses chiffres ne sont visibles que des 4 super admins
    (Finances aussi) ; le compte lui-même voit « Cet espace est privé ».
- **Accueil plus vivant** : « Prochaines émissions » devient un carrousel
  d'affiches qu'on fait défiler (date en page de calendrier, « Dans 2 h »
  le jour même, places restantes, jauge de remplissage, bouton pour
  réserver ou « M'alerter » quand c'est complet).
- **« Ma fidélité » sur l'accueil** refaite : carte noire et or, la médaille
  dans un anneau qui se remplit vers le niveau suivant, les points qui
  comptent jusqu'à leur valeur.
- **Écran Fidélité** : un seul bloc en tête (le solde en grand + le niveau
  de présence et ce qu'il reste), « Gagne plus de points » au-dessus de la
  roue et de la vidéo, historique avec une icône par type de mouvement et le
  montant en pastille verte / rouge, dates en arabe en arabe.
- **Corrigé en arabe** : un solde négatif s'affichait « 140- », et la
  flèche de la carte fidélité pointait à l'envers.

## 1.1.32 (69) — construite le 5 décembre 2026 (TestFlight)

- **Casting refait** : l'écran des castings et la fiche d'un casting sont
  plus vivants et plus clairs (grandes affiches, date limite bien visible,
  animations).
- **Vidéos et reels** sur un casting et sur une émission : l'équipe ajoute
  depuis le panneau des vidéos (MP4, lues dans l'app en plein écran
  vertical) ou des liens Instagram / TikTok / YouTube / Facebook (ouverts
  dans leur app). Section « Vidéos » sur la page de l'émission, seulement
  quand il y en a.
- **Formulaire externe** sur un casting : un bouton mène au formulaire de
  la production ; en mode « formulaire seul », on ne candidate pas dans
  l'app. **Il faut le serveur à jour** (fait : backend #596).
- **Règles du tournage** : 6ᵉ règle « Objets personnels » — la production
  n'est pas responsable de la perte ou du vol des affaires (FR / AR).
- **Google Analytics** : le rôle de l'utilisateur part en propriété
  `user_role` (client, staff, admin, scanner, charge_public).
- **« Je viens / Je ne viens plus » la veille** : à partir de la veille du
  tournage, une carte sur le billet, sur « Ma réservation » et dans la liste
  demande « Demain à 20:00 : vous venez toujours ? ». « Je viens » confirme
  (un appel de moins pour l'équipe) ; « Je ne viens plus » libère la place,
  proposée aussitôt à la personne suivante de la liste d'attente.
- **Place proposée de la liste d'attente** : « Une place s'est libérée ! »
  avec « Je viens » ; l'équipe confirme la place et le billet arrive comme
  d'habitude.
- **Rappels push** la veille au soir et 3 h avant, avec l'heure et la
  navette ; un toucher ouvre « Ma réservation ».
- **Navette** : départ de l'aller (lieu, heure) et arrêt du retour, sur le
  billet et sur « Ma réservation ».
- **Bonus présence** : « +10 points bonus à chaque présence » sur l'écran
  Fidélité, et une ligne « Bonus présence » dans l'historique.
- **Priorité réduite** après deux absences sans prévenir : un bandeau rouge
  dans « Mes réservations » et sur Fidélité explique pourquoi et comment la
  retrouver (venir au prochain tournage).
- Il faut le serveur à jour (`docs/attendance.md` côté serveur) ; sur un
  ancien serveur, rien de tout ça ne s'affiche et l'app reste comme avant.
- **Prochaines émissions** sur l'accueil (les 4 prochains tournages, toutes
  émissions confondues) et un agenda complet groupé par jour.
- **« M'alerter »** sur un tournage complet : une notification quand une
  place se libère. **Il faut le serveur à jour** (3 routes, voir
  `upcoming-and-seat-alerts.md`) ; sans lui, l'app répond « L'alerte arrive
  bientôt ».
- **Ma fidélité** sur l'accueil : points, niveau et progression ; le niveau
  aussi sur l'écran Fidélité.
- **Acquisition** : la provenance de chaque installation (referrer Play,
  liens marqués) part à Firebase et au serveur (`POST /api/me/attribution`,
  à créer) ; les liens de parrainage partagés partent marqués. Voir
  `acquisition.md`.
- Les notifications Wafacash, dépenses et paie ouvrent enfin leur écran au
  toucher (elles menaient à l'accueil).
- Fiche Google Play FR / AR / EN dans le dépôt (`play-store-listing.md`).
- **Taux d'ouverture des notifications** : quand on ouvre une notification
  envoyée depuis le panneau (toucher la notification, ou « Ouvrir » sur le
  bandeau app ouverte), l'app le dit au serveur (`POST /api/push/opened`,
  avec le jeton FCM du téléphone, sans connexion requise) et à Google
  Analytics (`notification_open`). Le panneau affiche alors, pour chaque
  envoi, combien de personnes l'ont ouvert. Les téléphones pas encore à jour
  ne comptent pas : les premiers taux seront sous-estimés. Voir
  `push-notifications.md`.
- **Une réservation qui ne passera pas se voit avant d'appuyer** : déjà
  réservé, refusé, complet, moins de 18 ans, déjà confirmé(e) le même jour
  sur une autre émission, profil incomplet (avec les champs qui manquent).
  La barre « Réserver » de l'émission, les cartes des épisodes et l'écran de
  réservation le disent à la place du bouton, et le bouton mène à la sortie
  (« Voir ma réservation », « Compléter mon profil ») quand il y en a une.
  La fenêtre « Profil incomplet » après l'appui disparaît.
- **Événement `reserve_error`** (raison, `precheck` ou `server`) pour
  mesurer ces blocages : voir `docs/reserve-errors.md`.
- « Complet » renvoyé par le serveur s'affichait en anglais (« Not enough
  seats available ») : il est maintenant reconnu et traduit.

## 1.1.31 (68) — construite le 3 décembre 2026

- **« Je ne peux plus venir »** : une réservation confirmée peut être
  annulée par le public lui-même, jusqu'au début du tournage (depuis le
  billet ou depuis « Ma réservation »). La place revient au plateau, le
  billet n'ouvre plus la porte et disparaît de l'app, et l'équipe reçoit
  « Place confirmée libérée » : on compte juste au lieu d'attendre
  quelqu'un qui ne viendra pas. **Il faut le serveur à jour** : un ancien
  serveur refuse (422) et l'app affiche « Cette réservation ne peut plus
  être annulée. »
- **Billet plus court** : le QR code est plus petit (un toucher l'agrandit
  toujours), à côté du titulaire et du code, façon carte d'embarquement.
  Tout le billet tient au-dessus des onglets.
- **« Ma réservation » refaite** : affiche de l'émission avec le statut et
  « Dans 6 jours », un encadré de statut avec les trois étapes (Demande,
  Confirmée, Billet), date / heure / lieu (avec l'itinéraire) / chaîne en
  tuiles, et le numéro à copier d'un toucher. Le statut s'affiche
  maintenant en arabe dans l'app en arabe.

## 1.1.30 (67) — construite le 29 novembre 2026

- **« Ma caisse » : « Enregistrer » ne se cache plus sous le clavier.** Le
  pavé numérique de l'iPhone n'a pas de touche pour se fermer : après avoir
  tapé un montant (ex. le montant par personne du public payé), le bouton
  restait inaccessible. Le total et le bouton remontent maintenant au-dessus
  du clavier, et un appui hors d'un champ ou un défilement le ferme.
- **Clavier, sur tous les écrans** : un appui dans le vide ferme le clavier
  (le pavé numérique et le pavé téléphone de l'iPhone n'ont pas de touche
  pour ça). Un défilement le ferme aussi dans les formulaires à chiffres :
  inscription sur place, profil, retrait Wafacash, book casting.

## 1.1.29 (66) — à publier (stores le 28/11 au plus tard)

- **Campagnes dans l'app** : une fenêtre à l'ouverture et des bannières sur
  l'accueil, décidées par le serveur et créées dans le panneau sans nouvelle
  version. Première : le casting Tri9 Attahadi (1er–15 décembre). Voir
  `campaigns.md`.
- **Roue de la chance sur l'accueil** : la carte devient une demi-roue qui
  dépasse du bord de l'écran, en bas, au-dessus des onglets (à gauche en
  arabe) — elle tourne, une pastille dit les essais du jour, un toucher ouvre
  la roue. Elle rentre dans le bord pendant qu'on fait défiler. Fidélité et
  Récompenses gardent la carte.
- **Heures des épisodes** : début et fin (« 20:00 – 23:00 ») sur chaque
  épisode de la fiche d'une émission, l'heure de fin dans « Heure » et au
  moment de réserver.
- **« Ma caisse »** pour Hamza (rôle « Saisie des dépenses ») : le solde de
  la caisse, une tuile par type de dépense, le total calculé en direct, les
  reçus en photo, les dépenses refusées à corriger. Voir `expenses.md`.
- **« Ma paie »** : la ligne « Staff du jour » (Jemaatna Zina) et les
  épisodes d'une émission sans paie du staff.

## 1.1.21 (58) — à publier

- **Glisser pour revenir** (iOS) partout : la réservation depuis une émission,
  une réservation depuis Mes réservations. Voir `navigation.md`.
- **Face ID sans écran « verrouillé »** : le logo de la vidéo de lancement,
  Face ID par-dessus, un bouton discret seulement après une annulation. Voir
  `app-lock.md`.
- **Chargés publics** : le taux de présence de leurs invités sur l'accueil.
- **Images dans les notifications iOS** (Notification Service Extension). Voir
  `push-notifications.md`. Premier build signé : l'identifiant de l'extension
  est créé chez Apple.

## 1.1.20 (57) — publiée le 12/10/2026 (correctif)

- **La photo de profil s'envoie de nouveau** (cassée par la 1.1.19). Même
  défaut corrigé sur le filtre par chaîne de l'onglet Émissions.
- **Sentry** n'enregistre plus les coupures réseau. Voir `sentry.md`.
- **« Ma paie »** pour le staff payé (superviseur, chauffeur de salle,
  technique). Voir `staff-pay.md`.

## 1.1.19 (56) — App Store le 07/10/2026

Le chat avec l'équipe (support), les feuilles au-dessus de la barre d'onglets,
les retraits Wafacash sans tarif chiffré (« frais à ta charge »), l'animation
de lancement en vidéo (3 s, muette). Comprend la 1.1.18, jamais envoyée
(retraits Wafacash, changement du point de retour après l'entrée).

⚠️ A introduit le bug de la photo de profil : voir `navigation.md`.
