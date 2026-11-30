# flower-garden

Application Flutter (package `flower_garden`) de rappel d'arrosage. Interface en français.

## Vue d'ensemble

App de rappel d'arrosage pour les plantes, avec notification sur le téléphone.

- L'utilisateur ajoute ses plantes.
- Fréquence d'arrosage : idéalement récupérée automatiquement via une API de base de données de plantes (à évaluer : simplicité d'intégration), sinon saisie à la main.
- L'utilisateur note la date du dernier arrosage de chaque plante.
- Le jour où la plante doit être arrosée à nouveau (dernier arrosage + fréquence), une notification de rappel est envoyée.
- Les rappels sont automatiques : une fois les plantes configurées, l'utilisateur n'a plus rien à faire (notifications planifiées, reprogrammées à chaque arrosage noté).

### État d'avancement

- Fait : ajout / modification / suppression (glisser vers la gauche) des plantes, saisie manuelle de la fréquence, bouton « Arrosée aujourd'hui », historique des arrosages, sauvegarde locale, liste avec J-x, page perso, calendrier, rappels par notification (Android, iOS, macOS), photo carrée de la plante (appareil photo intégré ou galerie + recadrage).
- À faire : API de plantes (piste : Perenual, gratuit 100 requêtes/jour, espèces 1–3000, champ `watering_general_benchmark`).

### UI

- **Liste des plantes** : chaque plante affiche ses infos et le nombre de jours restants avant le prochain arrosage (J-x, `J+x` si en retard), triée par prochain arrosage. Le bouton goutte (« Arrosée aujourd'hui ») se vide au fil des jours (pleine = vient d'être arrosée, vide = à arroser). Toucher une plante ouvre sa page perso.
- **Page perso** : photo (sinon pastille de couleur), infos, prochain arrosage, historique des arrosages (lignes supprimables, sauf la dernière restante) ; bouton crayon → formulaire d'édition.
- **Formulaire** : cadre photo carré en haut (toucher → Prendre une photo : appareil photo carré / Choisir dans la galerie : puis recadrage carré avec zoom / Retirer la photo), nom, espèce, fréquence, dernier arrosage, couleur.
- **Calendrier** : vue mensuelle avec une pastille de couleur par plante sur les jours où il faut arroser (max 4 par case), glisser gauche/droite pour changer de mois ; toucher un jour liste les plantes à arroser, toucher une plante ouvre sa page perso.

## Logique d'arrosage (`Plant`)

- Dates stockées sans heure ; écarts calculés en UTC (`daysBetween`) pour ignorer les changements d'heure.
- `wateringHistory` : dates d'arrosage triées (plus récente en premier), jamais vide ; `lastWatered` = la plus récente. Le formulaire d'édition remplace la plus récente. JSON : l'ancien champ `lastWatered` est encore lu.
- Prochain arrosage = `lastWatered + wateringIntervalDays`.
- Calendrier : jours `nextWatering + k × intervalle` (k ≥ 0), en supposant les arrosages faits à l'heure.

## Rappels (`WateringNotifications`)

- Une notification par jour à 9 h listant les plantes à arroser ce jour-là (mêmes jours que le calendrier), canal Android `watering`.
- Relance « N'oublie pas tes plantes » 30 jours après la dernière ouverture (même heure), seulement si une plante est à arroser ce jour-là ou en retard.
- Toucher une notification ouvre l'app (comportement par défaut du plugin).
- `MainShell` replanifie tout (annulation puis recréation) au lancement, au retour au premier plan (`AppLifecycleListener`) et à chaque modification de la liste ; 30 notifications max (iOS en garde 64), sur 365 jours au plus.
- Android, iOS, macOS uniquement (sans effet sur web, Windows, Linux) : tester sur un appareil ou émulateur Android.
- Android : desugaring dans `android/app/build.gradle.kts`, receivers + `RECEIVE_BOOT_COMPLETED` dans le manifeste, icône `res/drawable/ic_notification.xml` (gardée en release par `res/raw/keep.xml`), mode inexact (pas de permission d'alarme exacte) ; permission de notification demandée au premier lancement (Android 13+).
- iOS : délégué `UNUserNotificationCenter` dans `AppDelegate.swift`.

## Photos (`PlantPhotos`)

- JPEG carrés de 1080 px max (qualité 85) : `PlantPhotos.cropSquare` découpe avec `dart:ui` puis encode avec le package `image` dans un isolate (`compute`).
- Appareil photo (`CameraPage`, plugin `camera`, Android et iOS seulement) : caméra arrière 1080p, page bloquée en portrait (écran + `lockCaptureOrientation`), l'aperçu montre le carré central et la photo est recadrée sur ce carré.
- Galerie (`image_picker`, 2160 px max pour garder de la marge au zoom ; partout sauf web, cadre masqué sur web) → `CropPage` : image entière visible (contenue à l'écran au zoom 1), voilée hors du carré gardé (net au centre) ; gestes maison (pincer jusqu'à ×5, glisser) qui gardent le carré dans l'image ; cadrage stocké en pixels de l'image (zoom + centre), indépendant de l'écran.
- Gardées en mémoire par le formulaire et écrites dans `<dossier support de l'app>/photos` seulement à l'enregistrement (annuler ne laisse pas de fichier) ; seul le nom du fichier est sauvé (`Plant.photo`, champ JSON `photo` absent si pas de photo) car le chemin du dossier change sur iOS.
- `PlantPhotos.init()` dans `main()` avant `runApp`. `MainShell` supprime le fichier quand la photo est remplacée/retirée ou la plante supprimée.
- iOS : `NSCameraUsageDescription` et `NSPhotoLibraryUsageDescription` dans `Info.plist`. macOS : droit `files.user-selected.read-only`. Android : permission `CAMERA` déclarée par le plugin `camera` et demandée à la première ouverture de l'appareil photo.

## Stack technique

- Flutter (Dart SDK ^3.11.5, Material 3), locale `fr` via `flutter_localizations` (dates, calendrier, sélecteur de date)
- Packages : `shared_preferences` (liste des plantes en JSON sous la clé `plants`), `flutter_local_notifications` (22.x : la 23 demande Flutter 3.44), `timezone` + `flutter_timezone` (fuseau local pour la planification), `image_picker` (galerie), `camera` (appareil photo carré), `image` (encodage JPEG), `path_provider` (dossier des photos)
- Plateformes : Android, iOS, Web, Windows, Linux, macOS

## Architecture des fichiers

```
lib/
├── main.dart                      # Point d'entrée (init des photos), MaterialApp (thème vert, locale fr)
├── data/
│   ├── plant_photos.dart          # Photos des plantes : recadrage carré en JPEG, fichiers (chemin, écriture, suppression)
│   └── plant_repository.dart      # Charge/sauve les plantes (SharedPreferences)
├── models/
│   └── plant.dart                 # Modèle Plant, couleurs par défaut plantColors, daysBetween
├── screens/
│   ├── main_shell.dart            # Racine : NavigationBar + IndexedStack, détient la liste des plantes
│   ├── plants/
│   │   ├── plant_list_page.dart   # Liste, ajout (FAB), suppression par glissement
│   │   ├── plant_detail_page.dart # Page perso (infos + historique), garde une copie locale et appelle onSave
│   │   └── plant_form_page.dart   # Formulaire ajout/modif (cadre photo, couleur : aperçu + roue en dialogue + aléatoire), renvoie la Plant via Navigator.pop
│   ├── photo/
│   │   ├── camera_page.dart       # Appareil photo carré (plugin camera), renvoie le JPEG via Navigator.pop
│   │   └── crop_page.dart         # Recadrage carré d'une photo de la galerie (image entière voilée hors du carré, zoom, glisser), renvoie le JPEG
│   └── calendar/
│       └── calendar_page.dart     # Calendrier mensuel avec pastilles, swipe pour changer de mois
├── services/
│   └── watering_notifications.dart # Planifie les rappels d'arrosage (notifications locales)
└── widgets/
    ├── color_wheel.dart           # Roue chromatique HSV (teinte = angle, saturation = rayon), sans package
    ├── plant_tile.dart            # Ligne de la liste avec badge J-x et bouton arroser
    ├── watering_badge.dart        # Badge J-x / Aujourd'hui / J+x
    └── watering_drop.dart         # Goutte bleu pluie (rainBlue) remplie selon Plant.waterLevel
```

Organiser les écrans par module dans `screens/<module>/`.

## Conventions de code

- Dart idiomatique, classes immutables avec constructeurs `const`
- `StatelessWidget` quand possible, `StatefulWidget` sinon
- Pas de state management externe (`setState` uniquement) ; données partagées remontées dans un widget parent et passées en paramètres + callbacks
- Commentaires en français si nécessaire

## Commandes utiles

- Lancer : `flutter run` (ou `flutter run -d windows` / `-d chrome`, plus rapide qu'un émulateur Android)
- Formater : `dart format lib`
- Analyser : `flutter analyze`
- Tests : `flutter test`
- Build Android : `flutter build apk`

## Règles

- Après chaque modification, lancer `dart format lib` puis `flutter analyze` et corriger les erreurs.
- Ne pas lancer l'app : l'utilisateur la lance depuis VS Code.
- Mettre à jour ce fichier quand l'architecture ou les conventions évoluent.
