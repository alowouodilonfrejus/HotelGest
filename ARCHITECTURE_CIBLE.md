# Architecture cible HotelGest

## 1. Principes

HotelGest évolue vers une architecture client-serveur modulaire :

```text
Flutter Desktop
  ├─ présentation et navigation
  ├─ Riverpod (état applicatif)
  ├─ Dio (API REST)
  └─ cache local des préférences et données de lecture
          │ HTTPS/JSON
          ▼
FastAPI
  ├─ authentification et autorisation
  ├─ modules métier
  ├─ transactions et règles métier
  ├─ journalisation
  └─ OpenAPI
          │ SQLAlchemy / asyncpg
          ▼
PostgreSQL
  ├─ contraintes d'intégrité
  ├─ isolation par hotel_id
  ├─ contraintes d'exclusion des réservations
  └─ migrations Alembic
```

Le client Flutter ne connaît jamais les identifiants PostgreSQL et ne se connecte jamais directement à la base. Toute lecture ou écriture métier passe par l'API.

## 2. Structure cible du dépôt

La migration conservera `lib/logic` comme référence comportementale temporaire. La structure cible sera introduite par étapes :

```text
HotelGest/
├─ frontend/                       # Flutter Desktop
│  ├─ lib/
│  │  ├─ app/                      # bootstrap, router, session
│  │  ├─ core/                     # erreurs, formats, constantes
│  │  ├─ design_system/            # thème et composants HotelGest
│  │  ├─ features/
│  │  │  ├─ auth/
│  │  │  ├─ dashboard/
│  │  │  ├─ reservations/
│  │  │  ├─ rooms/
│  │  │  ├─ clients/
│  │  │  ├─ stays/
│  │  │  ├─ restaurant/
│  │  │  ├─ billing/
│  │  │  ├─ reports/
│  │  │  └─ administration/
│  │  ├─ infrastructure/
│  │  │  ├─ api/                   # Dio, interceptors, DTO
│  │  │  ├─ cache/                 # préférences et cache limité
│  │  │  └─ documents/
│  │  └─ main.dart
│  └─ test/
├─ backend/
│  ├─ app/
│  │  ├─ main.py
│  │  ├─ core/                     # configuration, sécurité, erreurs
│  │  ├─ db/                       # session, modèles, migrations
│  │  ├─ api/                      # dépendances, routes, schémas
│  │  ├─ modules/
│  │  │  ├─ auth/
│  │  │  ├─ hotels/
│  │  │  ├─ users/
│  │  │  ├─ rooms/
│  │  │  ├─ clients/
│  │  │  ├─ reservations/
│  │  │  ├─ stays/
│  │  │  ├─ restaurant/
│  │  │  ├─ billing/
│  │  │  ├─ housekeeping/
│  │  │  ├─ reports/
│  │  │  └─ administration/
│  │  └─ audit/
│  ├─ alembic/
│  ├─ tests/
│  ├─ pyproject.toml
│  └─ Dockerfile
├─ infra/
│  ├─ docker-compose.yml
│  └─ postgres/
├─ docs/
└─ scripts/
```

Pendant la transition, le projet actuel reste à la racine. Le déplacement physique vers `frontend/` sera effectué seulement après une étape de build validée afin de ne pas casser l'historique ni Windows.

## 3. Découpage des responsabilités

### Flutter

- présenter les écrans et les états de chargement/erreur ;
- valider les formats de saisie pour une bonne expérience utilisateur ;
- appeler les endpoints REST avec un client Dio unique ;
- conserver localement uniquement les préférences, le dernier hôtel choisi et un cache court explicitement invalidable ;
- ne jamais décider seul d'une autorisation ou d'une disponibilité de chambre.

### FastAPI

- authentifier l'utilisateur et émettre une session courte renouvelable ;
- injecter l'identité et le `hotel_id` dans chaque requête ;
- vérifier les permissions côté serveur ;
- exécuter les règles métier dans des services transactionnels ;
- renvoyer des DTO Pydantic stables au frontend ;
- produire la documentation OpenAPI ;
- journaliser les actions sensibles.

### PostgreSQL

- imposer les clés étrangères, unicités, contrôles et index ;
- fournir l'isolation d'établissement ;
- garantir la non-superposition des réservations confirmées ;
- stocker les montants dans `NUMERIC(14, 2)` ;
- appliquer les transactions et verrous nécessaires.

## 4. Authentification et isolation d'établissement

Chaque table métier porte `hotel_id` lorsqu'elle est rattachée à un établissement. L'API ne prend pas `hotel_id` depuis une valeur libre envoyée par Flutter : elle le déduit de la session et vérifie que l'utilisateur appartient à l'hôtel.

Mécanismes prévus :

1. mot de passe haché avec Argon2id côté backend ;
2. session d'accès courte et renouvellement contrôlé ;
3. `UserHotel` pour préparer les utilisateurs multi-établissements ;
4. permissions relationnelles `roles`, `permissions`, `role_permissions` ;
5. filtre `hotel_id` obligatoire dans les repositories ;
6. Row-Level Security PostgreSQL activable en complément pour les tables métier ;
7. journal `audit_logs` avec hôtel, utilisateur, action, entité, avant/après et horodatage.

## 5. Réservation et concurrence

Une disponibilité est d'abord contrôlée pour fournir un message utile à l'utilisateur. La garantie finale est en base : une réservation confirmée utilise une plage PostgreSQL `[arrival_date, departure_date)` et une contrainte d'exclusion empêche deux plages de la même chambre et du même hôtel de se recouvrir.

La création et la confirmation d'une réservation se font dans une transaction. Une violation de la contrainte est convertie par l'API en erreur métier `ROOM_NOT_AVAILABLE` (HTTP 409). Le frontend ne tente pas de résoudre le conflit par un simple rafraîchissement optimiste.

## 6. Transactions financières

Les opérations suivantes sont transactionnelles :

- création de facture et de ses lignes ;
- enregistrement d'un paiement et recalcul du montant payé ;
- clôture de facture ;
- avoir ou annulation financière ;
- départ avec contrôle du solde et libération de la chambre.

Les lignes de facture contiennent toujours le libellé, la quantité, le prix unitaire et le total appliqués au moment de la facturation. Une facture clôturée est immuable ; toute correction crée un événement compensatoire tracé.

## 7. API REST initiale

Préfixe : `/api/v1`

Endpoints prioritaires :

| Module | Endpoints initiaux |
|---|---|
| Auth | `POST /auth/login`, `POST /auth/refresh`, `POST /auth/logout`, `GET /auth/me` |
| Hôtels | `GET /hotels/current`, `PATCH /hotels/current` |
| Dashboard | `GET /dashboard/summary`, `GET /dashboard/revenue-series` |
| Chambres | `GET/POST /rooms`, `PATCH /rooms/{id}`, `POST /rooms/{id}/status` |
| Clients | `GET/POST /clients`, `GET/PATCH /clients/{id}` |
| Réservations | `GET/POST /reservations`, `GET/PATCH /reservations/{id}`, `POST /reservations/{id}/cancel` |
| Séjours | `POST /stays/{reservation_id}/check-in`, `POST /stays/{id}/extend`, `POST /stays/{id}/check-out` |
| Restaurant | `GET/POST /products`, `GET/POST /consumptions`, `POST /consumptions/{id}/cancel` |
| Facturation | `GET/POST /invoices`, `POST /invoices/{id}/payments`, `POST /invoices/{id}/close` |
| Documents | `GET /reservations/{id}/confirmation.pdf`, `GET /stays/{id}/police-form.pdf`, `GET /invoices/{id}/pdf` |
| Rapports | `GET /reports/occupancy`, `GET /reports/revenue`, exports CSV/XLSX/PDF |
| Administration | utilisateurs, rôles, permissions, référentiels et audit |

Les schémas Pydantic d'entrée et de sortie seront séparés. Les modèles SQLAlchemy ne seront jamais exposés directement par l'API.

## 8. Stratégie de migration technique

La migration se fera par tranche verticale :

1. backend minimal, healthcheck, configuration et PostgreSQL ;
2. modèle `Hotel`, utilisateurs, rôles, permissions et auth ;
3. chambres, clients et réservations avec RG01/RG02/RG03/RG16 ;
4. séjours, consommations et facturation ;
5. documents, rapports et administration ;
6. Flutter connecté à l'API par feature ;
7. désactivation de l'accès Drift en production après validation ;
8. migration des données SQLite ;
9. tests d'intégration, concurrence et build Windows connecté.

Chaque tranche doit garder une application compilable. Les services Dart existants servent de référence pour les cas RG déjà couverts ; les tests backend deviennent la source de vérité une fois l'API active.
