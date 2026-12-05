# Prochaines émissions et alerte « une place s'est libérée »

But : donner une raison d'ouvrir l'app **entre deux tournages**. On vient
voir ce qui se tourne cette semaine, et on est rappelé quand un plateau
complet se libère.

## Prochaines émissions (`features/upcoming/`)

- **Sur l'accueil**, juste sous les bannières des campagnes : les 4 prochains
  tournages, toutes émissions confondues, avec la date (« Demain · 20:00 –
  23:00 »), le lieu et les places. « Tout voir » ouvre l'agenda.
  Calculé depuis les émissions que l'accueil a déjà chargées : aucune requête
  de plus.
- **L'agenda** (`/upcoming`) : tous les tournages à venir, groupés par jour
  (« Aujourd'hui », « Demain », « samedi 12 décembre »). Il charge toutes les
  pages de `GET /api/shows` (50 par page, 4 pages au plus).
- **Qui y est** : un épisode daté, actif, d'une émission active, qui n'a pas
  commencé. Un épisode sans date n'y est pas (on ne peut pas le réserver).
  Une émission sans `episodes` (ancien serveur) compte pour son
  `next_episode`.
- **Les places** : « 12 places », « Plus que 4 places » (10 ou moins, en
  orange), et sur un plateau complet le bouton **« M'alerter »**.
- **Au toucher** : l'épisode prêt à réserver ; complet, la fiche de
  l'émission.

La fiche d'une émission montre aussi « M'alerter » sous « Complet », sur
chaque épisode daté.

## L'alerte — ce que le serveur doit faire

L'app est prête ; **il faut ces trois routes côté serveur**. Sans elles, un
toucher sur « M'alerter » répond « L'alerte arrive bientôt » (404 ou 405) et
rien ne reste allumé.

| Méthode | Route | Réponse |
|---|---|---|
| `GET` | `/api/me/seat-alerts` | `{"data": [{"episode_id": 12, "created_at": "…"}]}` |
| `POST` | `/api/episodes/{id}/seat-alert` | `201` (idempotent : `200` si déjà inscrit) |
| `DELETE` | `/api/episodes/{id}/seat-alert` | `204` (`404` accepté : l'app le prend pour « retiré ») |

Authentifiées (`auth:sanctum`). L'app accepte aussi une liste nue
d'identifiants pour le `GET`.

**Quand une place se libère** sur un épisode à venir — annulation (« Je ne
peux plus venir »), rejet, expiration, ou capacité augmentée dans le panneau :

1. Prendre les inscrits de l'épisode, **les plus anciens d'abord**.
2. Envoyer une notification à chacun (pas besoin d'attendre : la première
   personne qui réserve a la place, comme sur la fiche).
3. Ne pas renvoyer à la même personne pour le même épisode plus d'une fois
   toutes les 6 heures, et jamais après le début du tournage.
4. Supprimer l'inscription quand la personne réserve cet épisode, et toutes
   les inscriptions d'un épisode une fois le tournage commencé.

La notification :

```json
{
  "type": "seat_available",
  "show_id": "3",
  "episode_id": "17",
  "deep_link": "/show/3/episode/17/reserve",
  "title": "Une place s'est libérée",
  "body": "Lalla Laaroussa, samedi à 20:00 — réserve vite."
}
```

Arabe : « تحرّرات بلاصة » / « لالة العروسة، السبت مع 20:00 — حجز دغيا. »

Le toucher ouvre l'épisode prêt à réserver ; sans `deep_link`, l'app le
déduit de `show_id` / `episode_id` (puis la fiche, puis l'agenda).

**À mesurer** (panneau) : inscriptions par épisode, notifications envoyées,
réservations faites dans les 24 h qui suivent une notification.

## Notifications et campagnes : nouvelles destinations

- `deep_link` accepte maintenant `/upcoming`, `/browse`, `/loyalty`,
  `/rewards`, `/my-rewards`, `/wheel` (avant : l'accueil).
- Un `type` que l'app ne connaît pas comme catégorie (`wafacash`,
  `expenses`, `staff_pay`, `seat_available`) suit maintenant sa route au
  toucher. Avant, ces routes n'étaient lues que dans les tests et un toucher
  menait à l'accueil.
- Campagnes : `screen` accepte `upcoming` et `loyalty`.

## Mesure (Firebase Analytics)

`screen_view` (`upcoming`), `seat_alert_on`, `seat_alert_off` (avec
`episode_id`, `show_id`).

## Tests

`test/upcoming_test.dart`.
