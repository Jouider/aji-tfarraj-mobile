# Google Analytics (app)

Envoyé via Firebase Analytics (`lib/app/analytics/`). Ces chiffres servent à
prouver l'audience de chaque émission (vendre du public à d'autres
productions et à des partenaires) : ils doivent être justes, émission par
émission.

## Qui

- **Identifiant** : l'id interne de l'utilisateur (`setUserId`), jamais son
  e-mail ou son téléphone. Envoyé à la connexion et quand l'app rouvre une
  session ; effacé à la déconnexion.
- **Rôle** : propriété utilisateur `user_role` = `client`, `charge_public`
  ou `staff`. Staff l'emporte : un membre du staff qui est aussi chargé
  public compte comme staff. Admin, scanner, « Ma paie » (`staff_pay`) et
  « Ma caisse » (`expenses`) comptent comme staff.
  Règle : `AnalyticsService.analyticsRole`.

## Événements

| Événement | Quand | Paramètres |
|---|---|---|
| `view_show` | ouverture d'une émission | `show_id`, `show_title` |
| `reserve_attempt` | appui sur « Confirmer la réservation » | `show_id`, `seats` |
| `reserve_success` | réservation créée par l'API | `show_id`, `reservation_id`, `seats` |
| `ticket_generated` | **une fois par billet**, la première fois qu'il s'affiche | `ticket_id`, `show_id`, `seats` |
| `checkin_success` | **une fois par billet**, quand l'app voit le scan à la porte | `ticket_id`, `show_id`, `seats` |

`ticket_generated` et `checkin_success` : les billets déjà envoyés sont
retenus sur le téléphone (`TicketAnalyticsTracker`), d'un lancement à
l'autre. Avant la version qui suit la 1.1.31, ils partaient à chaque
ouverture de l'écran billet, et seulement pour le premier billet : les
chiffres d'avant sont gonflés.
Après une réinstallation ou sur un nouveau téléphone, la mémoire est vide :
seuls les billets générés ou scannés il y a **moins de 7 jours** sont
envoyés, pour ne pas renvoyer tout l'historique.

**Jamais envoyé** : le code du billet, le QR, le nom, l'e-mail, le
téléphone. Le code du billet partait avant la même version : c'est une
donnée personnelle (il ouvre la porte).

## À faire une fois dans la console Google Analytics

Sans ça, `show_id` et `user_role` arrivent mais n'apparaissent pas dans les
rapports. Admin → Affichage des données → Définitions personnalisées →
Créer une dimension personnalisée :

| Nom | Champ d'application | Paramètre / propriété |
|---|---|---|
| Émission | Événement | `show_id` |
| Rôle | Utilisateur | `user_role` |

Optionnel, en métrique personnalisée (Événement) : `seats` → « Places ».

Une dimension ne s'applique qu'aux données reçues **après** sa création :
la créer avant la sortie de la version.

## Limite

`checkin_success` n'est envoyé que si la personne rouvre l'app après le
scan. Pour un chiffre de présence opposable à un partenaire, la référence
reste le serveur (les billets scannés de l'émission) ; Analytics sert à la
tendance et au parcours (vue → réservation → billet → présence).

Tests : `test/analytics_test.dart`.
