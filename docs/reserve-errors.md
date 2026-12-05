# Réservations qui échouent : `reserve_error`

Une réservation qui ne passera pas doit se voir **avant** d'appuyer, pas
après. L'app connaît déjà presque toutes les raisons : le profil de la
personne et ses réservations (`GET /me/reservations`). Elle les affiche à la
place du bouton « Réserver », et l'événement `reserve_error` dit, pour chaque
blocage, pourquoi et à quel moment.

## Les raisons

| `reason` | Ce qui bloque | Vu avant l'appui ? | Sortie proposée |
|---|---|---|---|
| `already_reserved` | Une demande existe déjà pour cet épisode (tout statut sauf annulée/refusée — même règle que le serveur) | oui | « Voir ma réservation » |
| `rejected` | L'équipe a refusé une demande pour cet épisode : le serveur interdit d'en refaire une | oui | aucune (bouton grisé) |
| `unavailable` | Épisode désactivé, déjà commencé, ou introuvable | oui | aucune |
| `sold_out` | Plus une place | oui (comme avant) | aucune |
| `age` | Moins de 18 ans d'après la date de naissance du profil | oui | aucune |
| `same_day` | Déjà **confirmé(e)** (`approved` ou `checked_in`) sur une **autre émission** le même jour | oui | « Voir mon autre réservation » (pour la libérer) |
| `profile_incomplete` | Le profil liste des champs manquants (photo exclue, elle peut être en retard côté serveur) | oui, avec la liste des champs | « Compléter mon profil » |
| `network` | Le téléphone n'a pas joint le serveur | non | message habituel |
| `unknown` | Le reste : 401, 429, 5xx, réponse illisible, refus sans code connu | non | message habituel |

L'ordre compte quand plusieurs raisons s'appliquent : d'abord ce que la
personne a déjà (sa réservation), puis ce qui ne dépend pas d'elle (fermé,
complet, âge), enfin ce qu'elle peut régler (journée prise, profil). Inutile
de compléter son profil pour découvrir ensuite que c'est complet.

Un épisode sans date (« Bientôt ») n'est pas une erreur : seuls
`already_reserved`, `rejected`, `unavailable` et `sold_out` s'y affichent.

Sans la liste des réservations (pas encore chargée, hors ligne), l'app ne
bloque que sur ce qu'elle sait du profil : un faux blocage coûterait plus
qu'un refus du serveur.

## Où ça s'affiche

- **Écran émission, barre « Réserver »** (épisode suivant) : une ligne dit
  pourquoi, le bouton devient la sortie ou reste grisé.
- **Écran émission, cartes des épisodes** : « Réservé », « Même jour »,
  « Refusé », « 18 ans + » remplacent le bouton « Réserver » de la carte
  (les deux premiers mènent à la réservation). Le profil incomplet garde le
  bouton : l'écran de réservation l'explique et propose de le compléter.
- **Écran de réservation** : un encadré explique, les champs (parrainage,
  retour, conditions) disparaissent, le bouton du bas devient la sortie ou
  reste grisé.

L'ancienne fenêtre « Profil incomplet » qui s'ouvrait **après** l'appui sur
« Réserver » n'existe plus : la barre le dit avant.

## L'événement

`reserve_error` (Firebase Analytics), paramètres :

| Paramètre | Valeur |
|---|---|
| `reason` | une des raisons ci-dessus |
| `stage` | `precheck` : le blocage était affiché à la place du bouton ; `server` : la personne a appuyé sur « Confirmer » et le serveur a refusé |
| `show_id`, `episode_id` | l'émission et l'épisode |
| `status_code`, `error_code` | `server` seulement : le statut HTTP et le `code` du serveur (`PROFILE_INCOMPLETE`, `RESERVATION_REJECTED`, `EPISODE_UNAVAILABLE`…) |
| `missing_fields` | `profile_incomplete` seulement : les champs manquants, séparés par des virgules (`birthday,phone_number`) |

`precheck` est envoyé **une fois par écran et par (épisode, raison)**, après
l'affichage, et seulement si l'écran est celui qu'on voit (l'écran émission
resté en dessous de la réservation ne compte pas). Après un refus `server`,
le même blocage affiché d'avance (la liste rechargée) n'est pas recompté. Sur l'écran émission,
seule la barre « Réserver » envoie l'événement, pas les cartes : une même
visite ne compte pas deux fois le même épisode. Le même blocage vu sur
l'écran émission puis sur l'écran de réservation compte deux fois : compter
les utilisateurs, pas les événements.

Lecture : `view_show` → `reserve_error/precheck` (bloqués avant l'appui) →
`reserve_attempt` → `reserve_success` ou `reserve_error/server`. Le but est
que `server` tende vers `network`/`unknown` seulement : chaque autre raison
qui y reste est un blocage que l'app aurait pu montrer avant.

## Ce que le serveur fait (et ne fait pas)

Côté serveur (`ReservationController::store`) :

- `profile_incomplete` → `409`, `code: PROFILE_INCOMPLETE`, `missing_fields`.
- `rejected` → `422`, `code: RESERVATION_REJECTED`.
- `unavailable` → `422`, `code: EPISODE_UNAVAILABLE`, `EPISODE_NOT_SCHEDULED`,
  `SHOW_INACTIVE` ou `NO_UPCOMING_EPISODE`.
- `already_reserved` → `422` **sans code** ; l'app le reconnaît au champ
  `reserved_seats` du corps.
- `sold_out` → `422` **sans code**, message en anglais (« Not enough seats
  available ») ; l'app le reconnaît au champ `available_seats`.

Le texte des messages n'est jamais lu pour classer un refus.

Le serveur **n'applique pas** `same_day` ni `age` à la demande :

- **Même jour** : la demande est acceptée, mais le staff ne peut pas
  l'approuver tant que la personne est confirmée ailleurs ce jour-là
  (`SameDayApprovalRefused`, à l'approbation). Sans le blocage de l'app, la
  demande restait en attente sans explication. Le « jour » est la date UTC,
  comme `whereDate` côté serveur. Une autre demande seulement **en attente**
  le même jour ne bloque pas : le staff choisira.
- **Âge** : le serveur ne refuse pas les mineurs, il les signale au staff
  (« mineur » en rouge, à la porte aussi). L'app bloque sous 18 ans, comme
  le règlement et la case « Je confirme avoir plus de 18 ans ». La limite
  haute de 65 ans des conditions n'est pas appliquée.

Ces deux raisons n'apparaissent donc qu'en `precheck`.
