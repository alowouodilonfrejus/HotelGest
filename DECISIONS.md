# Décisions HotelGest

## Phase 1

- Le dépôt existant `flutter_windows_app` est réutilisé pour conserver son historique Git.
- La base SQLite est stockée dans le répertoire de données applicatives sous `hotelgest.sqlite`.
- La phase 1 utilise une migration Drift (`schemaVersion = 1`) ; les évolutions futures augmenteront ce numéro et seront ajoutées dans `onUpgrade`.
- Les relations sont représentées par des identifiants entiers dans cette fondation ; les contraintes métier seront appliquées dans les services de `lib/logic`.
- La navigation initiale utilise une `NavigationRail`, adaptée à un poste de réception Windows et aux nombreux modules prévus.
- L’identité visuelle associe bleu encre, lagon, sable et corail pour évoquer un établissement chaleureux sans utiliser un kit SaaS générique.
- Les écrans des phases suivantes sont représentés par des pages temporaires afin de garder une application compilable à chaque phase.
