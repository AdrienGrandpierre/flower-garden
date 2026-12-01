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

- Fait : ajout / modification / suppression des plantes, saisie manuelle de la fréquence, arrosage en un geste (liste et page perso), historique des arrosages, sauvegarde locale, accueil avec résumé, page perso, calendrier, rappels par notification (Android, iOS, macOS), photo carrée de la plante (appareil photo intégré ou galerie + recadrage), nouvelle UI (vert forêt / crème).
- À faire : API de plantes (piste : Perenual, gratuit 100 requêtes/jour, espèces 1–3000, champ `watering_general_benchmark`) ; la maquette prévoit une carte « Fréquence suggérée » (bouton « Utiliser ») dans le formulaire.

### UI

Style commun (`lib/theme.dart`, `AppColors`) : fond crème, vert forêt, cartes claires arrondies à ombre douce (`SoftCard`), pastilles d'état (`StatusPill` : saumon = à arroser / en retard, vert sinon), boutons en pilule, branche feuillue dessinée en haut à droite (`LeafBackground`, pages avec `Scaffold` transparent). Plante sans photo : illustration `assets/images/placeholder_plant.png` (`PlantImage`). Textes au vouvoiement.

- **Accueil (liste)** : « Bonjour », carte résumé (nombre de plantes / à arroser aujourd'hui, retards compris), « Mes plantes » avec tri (prochain arrosage / nom). Chaque carte : photo, nom, espèce, pastille (« À arroser aujourd'hui », « En retard de x jours », « Demain », « Dans x jours »), fréquence, bouton « Arroser » (plein si à arroser, contour sinon) dont la goutte se vide au fil des jours, menu ⋮ (Modifier / Supprimer). Glisser vers la gauche supprime aussi. Toucher une plante ouvre sa page perso.
- **Page perso** : photo, nom, espèce, pastille, bouton « J'ai arrosé ma plante » (désactivé si déjà arrosée aujourd'hui), carte Fréquence / Dernier / Prochain arrosage, historique en frise (lignes supprimables, sauf la dernière restante) ; crayon → formulaire, ⋮ → Supprimer.
- **Formulaire** : cadre photo carré avec bouton appareil (Prendre une photo : appareil photo carré / Choisir dans la galerie : puis recadrage carré avec zoom / Retirer la photo), nom, espèce, fréquence par « Tous les [−] n [+] jours » (7 par défaut, saisie possible), dernier arrosage, aperçu du prochain arrosage, couleur du calendrier (roue en dialogue + aléatoire). Bouton « Ajouter ma plante » / « Enregistrer les modifications ».
- **Calendrier** : carte mensuelle (flèches rondes, toucher le mois revient à aujourd'hui, glisser gauche/droite pour changer de mois) ; par case : coche si un arrosage a été fait ce jour-là, pastilles de couleur des plantes à arroser (orange si en retard, aujourd'hui seulement ; 4 marques max) ; jour sélectionné en vert forêt ; légende. Sous la carte : date du jour sélectionné, nombre de plantes à arroser (ou arrosées pour un jour passé), puis toutes les plantes (celles à arroser ce jour en premier) avec leur état pour ce jour ; toucher une plante ouvre sa page perso.

## Logique d'arrosage (`Plant`)

- Dates stockées sans heure ; écarts calculés en UTC (`daysBetween`) pour ignorer les changements d'heure.
- `wateringHistory` : dates d'arrosage triées (plus récente en premier), jamais vide ; `lastWatered` = la plus récente. Le formulaire d'édition remplace la plus récente. JSON : l'ancien champ `lastWatered` est encore lu.
- Prochain arrosage = `lastWatered + wateringIntervalDays`.
- Calendrier : jours `nextWatering + k × intervalle` (k ≥ 0), en supposant les arrosages faits à l'heure ; `nextWateringFrom(jour)` donne le premier de ces jours à partir d'une date, `wasWateredOn(jour)` lit l'historique.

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
- Appareil photo (`CameraPage`, plugin `camera`, Android et iOS seulement) : caméra arrière 1080p, page bloquée en portrait (écran + `lockCaptureOrientation`), l'aperçu montre le carré central et la photo est recadrée sur ce carré ; déclencheur rond vert forêt dans un anneau, pousses pâles dans les coins du bas (`LeafBackground(corners: true)`, aussi pour `CropPage`).
- Galerie (`image_picker`, 2160 px max pour garder de la marge au zoom ; partout sauf web, cadre masqué sur web) → `CropPage` : image entière visible (contenue à l'écran au zoom 1, coins arrondis), voilée en sombre hors du carré gardé (net au centre, contour vert clair) ; gestes maison (pincer jusqu'à ×5, glisser) qui gardent le carré dans l'image ; cadrage stocké en pixels de l'image (zoom + centre), indépendant de l'écran.
- Gardées en mémoire par le formulaire et écrites dans `<dossier support de l'app>/photos` seulement à l'enregistrement (annuler ne laisse pas de fichier) ; seul le nom du fichier est sauvé (`Plant.photo`, champ JSON `photo` absent si pas de photo) car le chemin du dossier change sur iOS.
- `PlantPhotos.init()` dans `main()` avant `runApp`. `MainShell` supprime le fichier quand la photo est remplacée/retirée ou la plante supprimée.
- iOS : `NSCameraUsageDescription` et `NSPhotoLibraryUsageDescription` dans `Info.plist`. macOS : droit `files.user-selected.read-only`. Android : permission `CAMERA` déclarée par le plugin `camera` et demandée à la première ouverture de l'appareil photo.

## Stack technique

- Flutter (Dart SDK ^3.11.5, Material 3), locale `fr` via `flutter_localizations` (dates, calendrier, sélecteur de date)
- Packages : `shared_preferences` (liste des plantes en JSON sous la clé `plants`), `flutter_local_notifications` (22.x : la 23 demande Flutter 3.44), `timezone` + `flutter_timezone` (fuseau local pour la planification), `image_picker` (galerie), `camera` (appareil photo carré), `image` (encodage JPEG), `path_provider` (dossier des photos)
- Plateformes : Android, iOS, Web, Windows, Linux, macOS

## Architecture des fichiers

```
assets/images/placeholder_plant.png # Illustration des plantes sans photo
lib/
├── main.dart                      # Point d'entrée (init des photos), MaterialApp (thème, locale fr)
├── theme.dart                     # Couleurs AppColors et thème Material 3 de l'app
├── data/
│   ├── plant_photos.dart          # Photos des plantes : recadrage carré en JPEG, fichiers (chemin, écriture, suppression)
│   └── plant_repository.dart      # Charge/sauve les plantes (SharedPreferences)
├── models/
│   └── plant.dart                 # Modèle Plant, couleurs par défaut plantColors, daysBetween
├── screens/
│   ├── main_shell.dart            # Racine : NavigationBar + IndexedStack, détient la liste des plantes
│   ├── plants/
│   │   ├── plant_list_page.dart   # Accueil : résumé, tri, cartes, ajout (FAB), suppression (menu ou glissement)
│   │   ├── plant_detail_page.dart # Page perso (infos + arroser + historique), garde une copie locale et appelle onSave / onDelete
│   │   └── plant_form_page.dart   # Formulaire ajout/modif (cadre photo, fréquence −/+, couleur : roue en dialogue + aléatoire), renvoie la Plant via Navigator.pop
│   ├── photo/
│   │   ├── camera_page.dart       # Appareil photo carré (plugin camera), renvoie le JPEG via Navigator.pop
│   │   └── crop_page.dart         # Recadrage carré d'une photo de la galerie (image entière voilée hors du carré, zoom, glisser), renvoie le JPEG
│   └── calendar/
│       └── calendar_page.dart     # Calendrier mensuel (coches, pastilles, légende), swipe pour changer de mois, plantes du jour choisi
├── services/
│   └── watering_notifications.dart # Planifie les rappels d'arrosage (notifications locales)
├── utils/
│   └── labels.dart                # Textes : fréquence, pluriel, majuscule, date courte avec année
└── widgets/
    ├── color_wheel.dart           # Roue chromatique HSV (teinte = angle, saturation = rayon), sans package
    ├── confirm_delete_dialog.dart # Dialogue de confirmation de suppression d'une plante
    ├── leaf_background.dart       # Fond crème + branche feuillue dessinée (CustomPainter)
    ├── plant_image.dart           # Photo carrée arrondie ou illustration par défaut
    ├── plant_tile.dart            # Carte de la liste : photo, pastille, fréquence, bouton Arroser, menu ⋮
    ├── soft_card.dart             # Carte claire arrondie à ombre douce
    ├── watering_badge.dart        # StatusPill + WateringBadge (À arroser aujourd'hui / En retard / Dans x jours)
    └── watering_drop.dart         # Goutte remplie selon Plant.waterLevel (couleur paramétrable)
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
