# Mesurer l'acquisition : d'où vient chaque spectateur

But : savoir **combien coûte un spectateur selon le canal** (chargés publics,
Instagram, TikTok, fiche Google Play…). Aujourd'hui, seule la fiche Google
Play est mesurée (par la console Play). Ce document dit ce que l'app fait
déjà, ce qu'il faut côté serveur, et quels liens publier.

## Ce que l'app fait (depuis la 1.1.32)

`features/attribution/`.

| Moment | Ce qui est lu | Où ça va |
|---|---|---|
| **1er lancement, Android** | le *referrer* d'installation de Google Play : les UTM du lien qui a mené au store | premier contact |
| **1er lancement, iOS** | rien (l'App Store ne transmet rien) : `(direct) / (none)`, sauf si un lien ouvre l'app dans l'heure | premier contact |
| **Un lien ouvert dans l'app** (`/r/{token}`, et tout App Link marqué) | ses UTM ; un lien de chargé public sans UTM compte pour `cp / referral` | dernier contact (et premier s'il n'y en avait pas) |
| **Une session Branch** (quand Branch sera activé, voir plus bas) | `~channel`, `~feature`, `~campaign` + UTM | idem |

Ensuite :

- **Firebase Analytics** : propriétés utilisateur `acq_source`, `acq_medium`,
  `acq_campaign` (premier contact) et un événement `acquisition` par contact
  (`source`, `medium`, `campaign`, `content`, `via`, `first_touch`).
  Plus `sign_up` / `login` (`method` : email, google, apple) et `share`
  (`content_type` : `cp_link` ou `member_link`, `item_id` : `show-12` ou
  `ep-34`, `method` : l'app choisie quand Android le dit).
  ⚠️ **À faire une fois dans GA4** : *Admin › Définitions personnalisées*,
  créer les dimensions « utilisateur » `acq_source`, `acq_medium`,
  `acq_campaign`. Sans ça, elles ne s'affichent pas dans les rapports.
- **Le serveur** : `POST /api/me/attribution` dès que la personne est
  connectée, puis seulement quand ça change (et de nouveau pour un autre
  compte sur le même téléphone).
- **Les liens partagés** depuis l'app (chargé public : onglet Partager,
  « Mes liens » ; membre : partager une émission ou un épisode) partent
  **marqués** : `utm_source=cp|member`, `utm_medium=referral|share`,
  `utm_campaign=show-12`, `utm_content=ep-34`. Ce que le serveur a déjà mis
  dans le lien est gardé.

Les valeurs sont mises en minuscules (`Instagram` = `instagram`). Le jeton
`referral_token` garde sa casse.

## Ce que le serveur doit faire

### 1. Recevoir la provenance — `POST /api/me/attribution` (authentifiée)

```json
{
  "first_touch": {
    "source": "instagram", "medium": "bio", "campaign": "evergreen",
    "content": null, "term": null, "referral_token": null,
    "via": "play_referrer", "captured_at": "2026-12-05T10:00:00Z"
  },
  "last_touch": { "source": "cp", "medium": "referral", "referral_token": "AbC123",
                  "via": "deep_link", "captured_at": "2026-12-08T19:12:00Z" },
  "install_id": "0b1c…",
  "platform": "android",
  "app_version": "1.1.32"
}
```

- Table `user_attributions` (une ligne par utilisateur) : colonnes
  `first_*` et `last_*`, `install_id`, `platform`, horodatages.
- **Le premier contact ne s'écrase jamais** : on ne le remplit que s'il est
  vide. Le dernier contact est remplacé à chaque envoi.
- Répondre `204`. Tant que la route n'existe pas (404), l'app réessaie à
  chaque lancement, sans rien afficher.

### 2. Recopier les UTM dans le lien vers Google Play — page `/r/{token}`

La page web d'un lien de parrainage redirige déjà vers le Play Store avec
`&referrer=referral_token%3D{token}`. **Y ajouter les UTM reçus** :

```
https://play.google.com/store/apps/details?id=com.ajitfarraj.aji_tfarraj
  &referrer=referral_token%3DAbC123%26utm_source%3Dcp%26utm_medium%3Dreferral%26utm_campaign%3Dshow-12
```

(le contenu de `referrer` est encodé une fois : `=` → `%3D`, `&` → `%26`).

### 3. Une redirection par canal — `GET /go/{slug}` (recommandé)

Un seul lien par publication, qui marche sur Android **et** iPhone :

- Android → Play Store avec `referrer=utm_source%3D…%26utm_medium%3D…%26utm_campaign%3D…`
- iPhone → App Store avec `ct={slug}&pt={provider token}` (campagnes
  App Store Connect, voir plus bas)
- Ordinateur → le site.
- Compter le clic (`slug`, plateforme, date) : c'est le haut de l'entonnoir.

Table `acquisition_links` : `slug`, `utm_source`, `utm_medium`,
`utm_campaign`, `utm_content`, `cost_mad` (le budget dépensé, saisi dans le
panneau), dates. Exemple : `/go/ig-bio` → `instagram / bio / evergreen`.

En attendant `/go/`, utiliser directement les liens Play ci-dessous (Android
seulement).

### 4. Le rapport « coût par spectateur »

Pour chaque canal (`first_source / first_medium`, et `campaign`), sur une
période :

| | Source |
|---|---|
| Clics | `/go/` (ou la console de la plateforme publicitaire) |
| Installations | console Play › *Acquisition des utilisateurs* (Android) ; Firebase `first_open` par `acq_source` |
| Inscriptions | `user_attributions` × `users.created_at` |
| Réservations confirmées | × `reservations` (approuvées) |
| **Spectateurs** (présents à un tournage) | × check-ins |
| Coût | `acquisition_links.cost_mad` ; pour les chargés publics, les gains versés pour ces invités (déjà calculés, tableau de bord CP) |
| **Coût par spectateur** | coût ÷ spectateurs |

Les chargés publics sont déjà attribués par `referrer_user_id` : leur coût
par spectateur est le total de leurs gains ÷ leurs invités présents.

## Les liens à publier

Identifiant Android : `com.ajitfarraj.aji_tfarraj` — App Store : `id6760630862`.

**Règles** : `utm_source` = la plateforme (`instagram`, `tiktok`,
`facebook`, `whatsapp`, `snapchat`, `youtube`) ; `utm_medium` = l'endroit
(`bio`, `story`, `post`, `video`, `live`, `paid`) ; `utm_campaign` = l'opération
(`evergreen` pour les liens permanents, sinon le nom court de l'opération :
`casting-tri9`, `ramadan-2027`…) ; `utm_content` pour distinguer deux
créations de la même campagne (`video-a`, `video-b`). Minuscules, tirets, pas
d'espaces ni d'accents.

### Android — liens Play prêts à l'emploi

| Où | Lien |
|---|---|
| Instagram, bio | `https://play.google.com/store/apps/details?id=com.ajitfarraj.aji_tfarraj&referrer=utm_source%3Dinstagram%26utm_medium%3Dbio%26utm_campaign%3Devergreen` |
| Instagram, story | `https://play.google.com/store/apps/details?id=com.ajitfarraj.aji_tfarraj&referrer=utm_source%3Dinstagram%26utm_medium%3Dstory%26utm_campaign%3Devergreen` |
| Instagram, pub | `https://play.google.com/store/apps/details?id=com.ajitfarraj.aji_tfarraj&referrer=utm_source%3Dinstagram%26utm_medium%3Dpaid%26utm_campaign%3D{campagne}` |
| TikTok, bio | `https://play.google.com/store/apps/details?id=com.ajitfarraj.aji_tfarraj&referrer=utm_source%3Dtiktok%26utm_medium%3Dbio%26utm_campaign%3Devergreen` |
| TikTok, vidéo | `https://play.google.com/store/apps/details?id=com.ajitfarraj.aji_tfarraj&referrer=utm_source%3Dtiktok%26utm_medium%3Dvideo%26utm_campaign%3D{campagne}` |
| TikTok, pub | `https://play.google.com/store/apps/details?id=com.ajitfarraj.aji_tfarraj&referrer=utm_source%3Dtiktok%26utm_medium%3Dpaid%26utm_campaign%3D{campagne}` |
| Facebook, page | `https://play.google.com/store/apps/details?id=com.ajitfarraj.aji_tfarraj&referrer=utm_source%3Dfacebook%26utm_medium%3Dpost%26utm_campaign%3Devergreen` |

Vérifier un lien : l'ouvrir sur un Android où l'app n'est pas installée,
installer, ouvrir l'app, puis Firebase › *DebugView* (événement
`acquisition`, `via = play_referrer`). La console Play affiche ces UTM dans
*Statistiques › Acquisition des utilisateurs › Canaux suivis (UTM)*, avec
2 à 3 jours de décalage.

### iPhone — campagnes App Store Connect

L'App Store ne transmet rien à l'app : on mesure au niveau du store.
App Store Connect › *Analytics* › *Sources* › *Liens de campagne* : créer un
lien par canal, il a la forme
`https://apps.apple.com/app/apple-store/id6760630862?pt={provider token}&ct=ig-bio&mt=8`.
Les installations et les ventes y sont comptées par `ct`. Utiliser les mêmes
noms que les `slug` de `/go/`.

## Branch — à activer

Les liens Branch ajoutent ce qu'Android et iOS ne font pas seuls :
**l'attribution différée sur iPhone** (le lien survit à l'installation sans
passer par le presse-papiers et sa fenêtre « Coller ») et un tableau de bord
des clics par canal.

L'app est prête à recevoir Branch : `Attribution.fromBranch` lit une session
Branch, et le reste (Firebase, serveur, parrainage) suit sans changement.
**Il manque, côté compte Branch :**

1. la **clé live** (`key_live_…`) et la clé de test ;
2. le **domaine** des liens (`ajitfarraj.app.link` et
   `ajitfarraj-alternate.app.link`, ou un domaine personnalisé
   `go.ajitfarraj.ma`) ;
3. dans le tableau de bord Branch, *Configuration* : l'identifiant Android
   `com.ajitfarraj.aji_tfarraj` avec l'empreinte SHA-256 de la clé de
   signature, l'Apple Team ID et le bundle id, et la redirection vers les
   stores.

Avec ça, l'activation dans l'app tient en une PR :

- `flutter_branch_sdk` dans `pubspec.yaml` (9.x, compatible avec notre
  Flutter) ;
- `assets/branch-config.json` (clés), Android : `intent-filter`
  `autoVerify` pour les deux domaines `app.link` ; iOS : `applinks:` pour
  les deux domaines dans `Runner.entitlements`, `branch_universal_link_domains`
  dans `Info.plist` ;
- au démarrage, `FlutterBranchSdk.init()` puis écouter `listSession()` :
  `attributionService.recordTouch(Attribution.fromBranch(data))`, et un
  `referral_token` dans la session suit le même chemin qu'un lien `/r/` ;
- le serveur crée les liens de parrainage en Branch (API Branch) ou l'app
  les crée (`FlutterBranchSdk.getShortUrl` avec `channel` = l'app choisie).

**Pourquoi pas tout de suite** : sans clé ni domaine, le SDK Android ouvre
quand même une session à chaque lancement (sans résultat), et la
configuration iOS (domaines associés) ne peut pas être vérifiée. On l'active
avec les vraies valeurs, testé sur un vrai téléphone.

## Tests

`test/attribution_test.dart`.
