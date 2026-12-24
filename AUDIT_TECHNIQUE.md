# Audit technique HotelGest

Date de l'audit : 24 décembre 2026
Dépôt audité : `alowouodilonfrejus/HotelGest`
Commit audité : `103b497` (`main`, synchronisé avec `origin/main`)

## 1. Périmètre et méthode

L'audit a porté sur :

- la structure Git et les fichiers Flutter/Dart suivis ;
- `pubspec.yaml`, les dépendances et la configuration Windows ;
- les couches `lib/data`, `lib/logic`, `lib/ui` et la navigation ;
- le schéma Drift/SQLite et les transactions existantes ;
- les services métiers et les règles RG01 à RG16 ;
- les documents PDF, exports, sauvegardes et authentification ;
- les tests existants et la pipeline GitHub Actions ;
- le cahier des charges `HotelGest_Cahier_des_charges_Flutter_Dart.pdf` (12 pages).

Le dépôt local est propre : aucune modification utilisateur n'était présente avant l'ajout de ce rapport. Le cahier des charges confirme le périmètre d'un hôtel d'environ 25 chambres, avec réception, ménage, restaurant, bar, facturation et rapports.

## 2. Synthèse exécutive

HotelGest possède une fondation fonctionnelle crédible pour un prototype Flutter Windows mono-poste : Riverpod et GoRouter sont déjà utilisés, le code est séparé en services/repositories, SQLite est géré avec Drift, les montants sont actuellement stockés en entiers de francs CFA, et les règles métier principales ont des tests unitaires.

Le produit n'est toutefois pas encore une solution professionnelle commercialisable ni une architecture client-serveur. Le point de départ réel est :

- frontend Flutter Windows local ;
- base SQLite locale directement accessible par l'application ;
- aucune API FastAPI, aucun PostgreSQL, aucune migration Alembic ;
- multi-établissement absent (`hotel_id` inexistant) ;
- plusieurs écrans sont des écrans de phase ou des formulaires techniques par identifiant ;
- les contrôles de concurrence, d'intégrité relationnelle et de traçabilité financière doivent être renforcés au niveau de la base et du backend.

Conclusion : il faut conserver la logique métier et les tests existants comme socle, puis introduire progressivement un backend et un modèle PostgreSQL. Une réécriture totale ferait perdre une partie utile du travail déjà réalisé.

## 3. Inventaire de l'existant

### 3.1 Organisation du code

Le projet contient environ 20 000 lignes suivies, dont environ 5 000 lignes de code applicatif et de tests hors code généré. L'organisation actuelle est la suivante :

```text
lib/
  core/              exceptions et formatage
  data/              Drift, repositories, PDF, démo
  logic/             modèles applicatifs et services métier
  ui/                pages Flutter et thème
  main.dart
test/                tests unitaires et tests de base locale
windows/             runner Windows et icône ICO
.github/workflows/   build/analyse Flutter Windows
```

La séparation `UI -> service -> repository -> base` est une bonne base de migration. Elle devra être complétée par `UI -> client API -> backend -> repository SQLAlchemy` ; le frontend ne devra plus connaître Drift dans le mode serveur.

### 3.2 Dépendances et plateforme

`pubspec.yaml` contient notamment :

- Flutter/Dart ;
- `flutter_riverpod` ;
- `go_router` ;
- `drift` et `sqlite3_flutter_libs` ;
- `bcrypt` ;
- `pdf` et `printing` ;
- `csv` et `excel` ;
- `intl`, `path`, `path_provider`.

Il manque les dépendances cibles `dio`, stockage sécurisé du jeton/session et une stratégie de cache locale. Côté dépôt, il n'existe aucun backend Python, fichier Docker, configuration PostgreSQL, migration Alembic ou spécification OpenAPI versionnée.

### 3.3 Navigation et état

Riverpod est présent mais l'état des pages est majoritairement géré par `FutureBuilder` et des `setState` locaux. GoRouter est présent avec une `ShellRoute` et les routes : accueil, planning, séjours, clients, chambres, restauration, facturation, rapports et paramétrage.

La session est conservée en mémoire dans `sessionProvider`. Le délai d'inactivité de 15 minutes est contrôlé par un timer et l'activité pointeur, mais il n'y a pas de mémorisation de session persistante, de renouvellement de jeton ni de garde backend.

### 3.4 Base locale et données

Le schéma Drift (`lib/data/database/tables.dart`) contient :

`Users`, `Roles`, `RoomCategories`, `Rooms`, `Seasons`, `SeasonRates`, `Services`, `PaymentMethods`, `Clients`, `Reservations`, `Stays`, `Articles`, `Consumptions`, `Invoices`, `InvoiceLines`, `Payments`, `RoomStatusHistory`, `AuditLog`, `Documents` et `Settings`.

Les points positifs sont l'existence d'un `isDeleted`, des dates de création/modification, des auteurs de modification, d'un historique d'état de chambre et d'un journal d'audit minimal.

Les limites sont importantes pour la cible :

- tous les identifiants sont des entiers locaux ;
- aucune clé étrangère ou contrainte relationnelle explicite n'est définie dans les tables ;
- aucun `hotel_id` n'existe ;
- `Role` contient les permissions dans un JSON, sans entité `Permission` ;
- les articles remplacent provisoirement `Product`/`ProductCategory` ;
- `RestaurantTable`, `ReservationGuest`, `CheckIn`, `CheckOut`, `Receipt`, `HousekeepingTask`, `Maintenance` et `Expense` n'existent pas ;
- il n'y a pas d'entité `Hotel` ni de configuration d'établissement structurée ;
- les montants sont des `integer`, ce qui convient aux francs CFA sans décimales aujourd'hui mais ne répond pas au modèle décimal générique demandé pour le backend ;
- le schéma est en `schemaVersion = 1` et ne possède pas encore de trajectoire de migration métier.

## 4. Fonctionnalités constatées

### 4.1 Déjà réalisées ou utilisables au niveau service

- création initiale de l'administrateur ;
- hachage bcrypt et validation minimale des mots de passe ;
- blocage temporaire après cinq échecs de connexion ;
- rôles applicatifs et contrôle de permissions dans les services ;
- expiration de session inactive ;
- création/recherche/suppression logique de clients ;
- états de chambre et machine de transitions ;
- création et annulation de réservations ;
- calcul du nombre de nuits, tarifs saisonniers et taux d'occupation ;
- enregistrement d'une arrivée dans une transaction SQLite ;
- prolongation/réduction de séjour avec contrôle d'intersection ;
- articles et consommations avec prix figé à la saisie ;
- création de factures, lignes, paiements et clôture ;
- exports CSV/XLSX ;
- rapports locaux d'occupation, recettes par service, recettes par moyen de paiement et états de chambres ;
- sauvegarde/restauration de la base SQLite ;
- services PDF pour facture, confirmation, fiche de police et reçu ;
- seeder idempotent de catalogue de démonstration : 25 chambres, catégories, saisons, articles, services, moyens de paiement et comptes initiaux.

### 4.2 Partiellement réalisées

- **Accueil/dashboard** : seulement trois cartes, dont la valeur chambres est codée à `25`; arrivées et départs affichent `—`; pas de données dynamiques, graphiques, activités récentes ou taux de recettes.
- **Planning** : jour/semaine/période et liste colorée fonctionnent au niveau de la page, mais il n'y a pas de grille par chambre, pas de vue mensuelle réelle, pas de disponibilité visuelle complète, recherche, édition ou déplacement par glisser-déposer.
- **Chambres** : cartes de chambres et changement d'état existent, mais numéro, catégorie, capacité, tarif, client occupant, recherche, filtres et actions de gestion ne sont pas affichés ou administrables depuis l'interface.
- **Clients** : recherche et création existent ; fiche détaillée, édition, historique des séjours/paiements et pièces jointes ne sont pas livrés dans l'UI.
- **Séjours** : arrivée et liste des séjours actifs existent ; fiche de police, occupants, consommations liées, prolongation depuis l'écran et départ avec règlement ne sont pas intégrés dans un flux complet.
- **Restaurant/bar** : saisie de consommation et prix figé existent ; administration des articles/catégories, tables, commandes, disponibilité, historique riche et intégration automatique à la facture restent à faire.
- **Facturation** : factures et paiements sont présents ; la saisie est manuelle par identifiants et montants, le moyen de paiement est codé à `1` dans l'écran, la facture imprimée de l'UI contient une ligne synthétique et non les lignes métier réelles.
- **Documents** : les services PDF existent, mais le logo, les informations d'établissement, l'archivage robuste et les déclenchements confirmation/fiche de police/reçu ne sont pas intégrés dans les flux UI.
- **Paramétrage** : la page présente cinq cartes informatives ; les CRUD de catégories, chambres, saisons, tarifs, services, moyens de paiement, utilisateurs et rôles ne sont pas exposés.
- **Rapports** : exports CSV/XLSX et sauvegarde existent ; les graphiques, nuitées vendues, recettes mensuelles détaillées, PDF et performances par période ne sont pas présents.

### 4.3 Non développées par rapport à la cible

- backend FastAPI REST et documentation OpenAPI ;
- PostgreSQL, SQLAlchemy et Alembic ;
- isolation stricte par établissement et préparation multi-tenant ;
- authentification API avec sessions/tokens sécurisés ;
- permissions en base avec vérification backend ;
- verrouillage et exclusion PostgreSQL pour empêcher les doubles réservations concurrentes ;
- ménage structuré (`HousekeepingTask`) et maintenance structurée ;
- dépenses, stocks, fournisseurs et employés ;
- Docker et environnement de déploiement serveur ;
- procédure de migration SQLite vers PostgreSQL ;
- installation Windows connectée à un serveur ;
- tests d'intégration PostgreSQL, tests de concurrence et tests end-to-end Windows.

## 5. Vérification RG01–RG16

| Règle | État observé | Évaluation |
|---|---|---|
| RG01 | Test et contrôle de chevauchement avant création | Partielle : vérification non atomique avec l'insertion ; insuffisant en concurrence multi-utilisateur |
| RG02 | Service d'arrivée et machine d'états refusent sale/maintenance | Présente au niveau service |
| RG03 | Différence départ-arrivée | Présente et testée |
| RG04 | Tarif saisonnier nuit par nuit | Présente au niveau calculateur |
| RG05 | Somme des tarifs par nuit | Présente et testée |
| RG06 | Nuitées / chambres / jours | Présente au niveau calculateur et rapport |
| RG07 | Clôture bloquée si solde, exception permission administrateur | Présente au niveau service ; le départ physique complet n'est pas livré |
| RG08 | Acompte déduit du solde | Présente dans le calcul de facture |
| RG09 | Article, quantité, prix figé, date, cible | Présente au niveau service ; catalogue et cible UI restent techniques |
| RG10 | Facture clôturée immuable | Partielle : service refuse paiement après clôture, mais modèle d'avoir/annulation financière n'existe pas |
| RG11 | Prix de consommation conservé | Présente et testée |
| RG12 | Motif/date/utilisateur d'annulation | Présente dans le schéma et le service |
| RG13 | Chambre occupée -> sale après départ | Machine d'états présente ; workflow de départ non finalisé |
| RG14 | Accès selon le rôle | Présente dans les services ; la protection backend n'existe pas |
| RG15 | Numéros uniques | Contrainte unique SQLite présente ; génération et contrôle serveur absents |
| RG16 | Dates obligatoires et départ postérieur | Présente et testée |

Le besoin le plus critique est RG01 : le pattern actuel `hasConfirmedOverlap()` puis `create()` est vulnérable à une course entre deux opérations concurrentes. PostgreSQL devra porter la garantie finale, par exemple avec une contrainte d'exclusion sur une plage de dates et `hotel_id + room_id`, dans une transaction.

## 6. Sécurité, intégrité et fiabilité

### Points positifs

- aucun mot de passe en clair dans le modèle ;
- bcrypt côté application ;
- permissions vérifiées dans plusieurs services ;
- journal d'audit minimal ;
- soft delete pour plusieurs entités ;
- transactions déjà utilisées pour création de facture, paiement, arrivée et changement d'état.

### Risques à traiter

- la base SQLite est directement manipulée par le client ;
- les relations ne sont pas protégées par des contraintes de clés étrangères ;
- les écritures financières ne sont pas toutes accompagnées d'un audit métier immuable ;
- la restauration remplace le fichier SQLite et demande un redémarrage, sans procédure d'arrêt/validation automatisée ;
- l'audit de connexion existe mais le journal ne capture pas encore le détail métier nécessaire aux corrections financières ;
- les permissions JSON dans un rôle sont difficiles à administrer et à faire évoluer ;
- aucune gestion de secrets, de certificats, de rotation de token ou de configuration serveur n'existe ;
- aucun cloisonnement par hôtel n'est possible dans le schéma actuel.

## 7. Expérience utilisateur et identité visuelle

Le thème actuel utilise une palette « ink/lagoon/sand/coral » (`lib/ui/theme/app_theme.dart`), différente de la palette officielle demandée : bleu nuit `#0B1F45`, bleu secondaire `#163A70`, or `#D9A520`, or clair `#F4C95D`, fond `#F5F7FA`, etc.

Aucun logo HotelGest n'est suivi comme asset dans le dépôt. Le menu latéral affiche seulement le texte `HG`, et `windows/runner/resources/app_icon.ico` est le seul asset graphique identifié. Il faudra intégrer le logo fourni sans le redessiner ni le déformer, avec des variantes adaptées aux usages : connexion, navigation, accueil, documents PDF et icône Windows.

L'interface est compilable et cohérente dans sa première phase, mais reste très proche d'un prototype : formulaires par identifiant numérique, cartes informatives, absence de tableaux métier riches, peu d'états vides/erreur réutilisables, pas de design system centralisé ni de composants partagés documentés.

## 8. Tests et validation technique

Le dépôt contient 10 fichiers de tests : base Drift, authentification, états de chambre, réservations, séjours, restaurant, facturation, rapports/exports/sauvegarde et seeder. Les tests couvrent explicitement les règles RG01 à RG16, mais principalement avec des repositories fictifs et des calculs unitaires.

Résultats observés pendant l'audit :

- `dart analyze` : **réussi, aucune erreur** ;
- `flutter analyze` : **non exécuté jusqu'au bout**, l'installation Flutter locale a tenté un accès réseau vers `github.com` et s'est arrêtée ;
- `flutter test` : **bloqué par l'environnement d'exécution**, le Flutter test runner n'a pas pu ouvrir son socket local (`Operation not permitted`) ;
- aucune preuve de tests PostgreSQL, de migration, de concurrence, d'API, d'interface utilisateur ou de build Windows dans cet audit local.

La pipeline GitHub Actions installe Flutter, lance `flutter pub get`, `flutter analyze` et `flutter build windows`. Elle ne lance pas `flutter test` et ne vérifie aucun backend.

## 9. Risques prioritaires avant refonte

1. **Concurrence de réservation** : garantie uniquement applicative et non atomique.
2. **Absence de backend** : impossible d'assurer correctement multi-utilisateur, authentification serveur et isolation des hôtels.
3. **Modèle incomplet** : entités métier attendues et contraintes d'intégrité manquantes.
4. **Fonctions UI incomplètes** : plusieurs écrans ne permettent pas encore un parcours opérationnel complet.
5. **Facturation** : flux réel, documents détaillés, avoirs/annulations et audit financier à renforcer.
6. **Identité visuelle** : logo officiel non intégré et palette non conforme au cahier des charges.
7. **Tests de production absents** : pas de PostgreSQL, de migration, de concurrence, de sécurité API ou de test Windows complet.

## 10. Recommandation de conservation

À conserver et réutiliser :

- l'historique Git et la structure générale par domaine ;
- les calculateurs métier et les services de validation comme référence de comportement ;
- la machine d'états des chambres ;
- les modèles de documents PDF à enrichir ;
- les tests RG existants, à déplacer/compléter côté backend ;
- le seeder comme source de données de démonstration clairement isolée ;
- le runner Windows et la pipeline de build comme base de livraison.

À remplacer progressivement, avec compatibilité transitoire :

- repositories Drift par repositories API ;
- SQLite de production par PostgreSQL ;
- identifiants entiers par UUID côté serveur ;
- permissions JSON par rôles/permissions relationnels ;
- navigation et pages techniques par workflows métier et composants du design system ;
- sauvegarde de fichier par sauvegarde PostgreSQL contrôlée.

## 11. État de sortie de la phase 1

La phase d'audit est terminée. Aucun module fonctionnel n'a été supprimé ni réécrit. Le prochain livrable doit être la proposition d'architecture cible, le schéma PostgreSQL et la stratégie de coexistence/migration SQLite vers backend, soumis à validation avant les modifications structurelles.
