# Fiche Google Play

C'est aujourd'hui la seule source d'acquisition mesurée : elle doit
convertir. Les textes sont dans le dépôt, au format fastlane :

```
flutter_app/android/fastlane/metadata/android/
  fr-FR/  title.txt  short_description.txt  full_description.txt
  ar/     …
  en-US/  …
```

Limites Play : titre 30 caractères, description courte 80, longue 4 000.
Elles sont respectées (vérifié au caractère près).

## Les publier

- **À la main** : console Play › *Développer la présence sur le Play Store*
  › *Fiche principale* : copier chaque fichier dans sa langue (ajouter
  l'arabe et l'anglais dans *Gérer les traductions* s'ils n'y sont pas).
- **Ou avec fastlane** : dans `android/fastlane/Fastfile`, une lane qui
  appelle `upload_to_play_store(skip_upload_aab: true, skip_upload_metadata:
  false, skip_upload_images: true, skip_upload_screenshots: true,
  skip_upload_changelogs: true)`. La lane `beta` actuelle n'envoie pas les
  textes (`skip_upload_metadata: true`) : rien ne change tant qu'on ne le
  décide pas.

## Ce que la fiche met en avant

Dans l'ordre où un visiteur décide : **gratuit**, **le public des
émissions TV marocaines** (2M, Al Aoula), **réserver en quelques secondes**,
**le billet QR**, puis ce qui fait revenir — « Prochaines émissions »,
« M'alerter » sur un plateau complet, les points et les niveaux — et
l'invitation des proches. Le titre porte le nom et la promesse (« public TV
gratuit ») : ce sont les mots cherchés.

Les noms des boutons cités (« M'alerter », « Je ne peux plus venir »,
« نبّهني », « لن أتمكن من الحضور ») sont ceux de l'app.

## À faire dans la console (pas dans le code)

1. **Captures d'écran** (2 seulement dans le dépôt, `flutter_app/screenshots/`).
   Viser 6 par langue, chacune avec une phrase au-dessus :
   accueil avec « Prochaines émissions » · fiche d'une émission · réserver ·
   billet QR · « M'alerter » sur un plateau complet · « Ma fidélité ».
   `integration_test/screenshot_test.dart` les génère.
2. **Image de présentation** : `play-store/feature-graphic.html` (FR). En
   faire une version arabe pour la fiche arabe.
3. **Fiches personnalisées par canal** (*Fiches Play Store
   personnalisées*) : une fiche pour le trafic Instagram / TikTok, ciblée
   par le lien marqué (`utm_campaign`), avec des captures et un texte qui
   reprennent la publication. Mesurer la conversion de chacune.
4. **Tests de fiche** (*Tests de la fiche Play Store*) : tester une icône
   ou une première capture à la fois, 50/50, au moins 7 jours.
5. **Suivre** *Statistiques › Acquisition des utilisateurs* : visiteurs de
   la fiche → installations (taux de conversion), par source, et les canaux
   suivis (UTM, voir `acquisition.md`).
6. **Répondre aux avis**, surtout les 1–2 étoiles : la note pèse sur la
   conversion et le classement.
