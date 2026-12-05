# Garder les gens entre deux tournages

Objectif : **faire baisser les désinstallations Android semaine après
semaine.** Entre deux tournages, l'app n'avait rien à montrer : on
réservait, on venait, on désinstallait.

## Ce que l'app donne pour revenir

| | Où | Doc |
|---|---|---|
| **Prochaines émissions** : les tournages à venir, toutes émissions confondues, avec les places | accueil (4) + agenda `/upcoming` | `upcoming-and-seat-alerts.md` |
| **M'alerter** sur un plateau complet : une notification quand une place se libère | agenda, fiche de l'émission | `upcoming-and-seat-alerts.md` |
| **Ma fidélité** : les points, le niveau, la barre vers le niveau suivant | accueil, écran Fidélité | — |
| **Campagnes dans l'app** : fenêtre et bannières, sans nouvelle version | accueil | `campaigns.md` |

Les campagnes et les notifications peuvent maintenant ouvrir l'agenda
(`screen: upcoming`, `deep_link: /upcoming`) et la fidélité (`loyalty`).
Exemples de campagnes de retour : « 3 tournages cette semaine » → agenda ;
« Plus que 2 présences pour Argent » → fidélité.

**Côté serveur, il manque** : les routes de l'alerte (voir
`upcoming-and-seat-alerts.md`). Le reste fonctionne avec le serveur actuel.

## Mesurer, chaque semaine

1. **Désinstallations Android** : console Play › *Statistiques* ›
   indicateur *Désinstallations d'utilisateurs* (et *Utilisateurs actifs*),
   par semaine. C'est le chiffre de l'objectif.
   Le rapporter aux installations de la même semaine
   (*désinstallations ÷ installations*) : une semaine de forte acquisition
   gonfle mécaniquement les désinstallations.
2. **Firebase** : l'événement automatique `app_remove` (Android seulement),
   par `acq_source` (voir `acquisition.md`) : quel canal amène des gens qui
   restent.
3. **Ce qui fait revenir** : `screen_view` de `upcoming`, `seat_alert_on`,
   et les clics des campagnes (panneau). Comparer la rétention à J+7 / J+30
   (Firebase › *Rétention*) des personnes qui ont activé une alerte ou ouvert
   l'agenda à celle des autres.

Un tableau simple suffit : une ligne par semaine — installations,
désinstallations, ratio, actifs, alertes activées, notifications « place
libérée » envoyées et réservations qui suivent.
