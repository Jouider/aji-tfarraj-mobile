# Versions de l'app

Ce que chaque version a apporté, et ce qu'il faut savoir à son sujet. Les
notes pour les stores s'écrivent à partir d'ici (Play : 500 caractères par
langue).

## Prochaine version (après 1.1.31)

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

## 1.1.31 (68) — à publier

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
