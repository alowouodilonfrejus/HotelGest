# HotelGest

Application de bureau Windows hors ligne pour la gestion d'un hôtel de 25 chambres.

## Commandes

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter run -d windows
flutter build windows --release
```

La base SQLite est créée automatiquement dans le dossier de données applicatives.
