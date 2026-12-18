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

Au premier lancement, HotelGest demande de créer le mot de passe du compte
administrateur `admin`. Les mots de passe sont hachés avec bcrypt.

Le premier lancement crée aussi les comptes temporaires `reception` et
`serveur` avec le mot de passe choisi pour `admin`. Ils doivent être changés
à leur première connexion.
