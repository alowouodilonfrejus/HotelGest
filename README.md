# HotelGest

HotelGest est une application Windows de gestion hôtelière pour la réception, les chambres, les réservations, les séjours, le restaurant/bar, la facturation et les rapports.

Le projet est en transition progressive d'une application locale Flutter/SQLite vers une architecture client-serveur Flutter + FastAPI + PostgreSQL. Le mode local reste disponible pendant la migration afin de préserver les fonctionnalités existantes.

## Fonctionnalités disponibles

- authentification locale avec hachage bcrypt ;
- rôles et permissions côté application ;
- gestion des clients, chambres et réservations ;
- calcul des nuits et tarifs saisonniers ;
- check-in et séjours actifs ;
- produits, consommations restaurant/bar ;
- factures, acomptes, paiements et clôture ;
- rapports, exports CSV/XLSX et sauvegarde SQLite ;
- dashboard dynamique ;
- design system HotelGest avec palette officielle ;
- API FastAPI initiale avec OpenAPI ;
- PostgreSQL, SQLAlchemy et migrations Alembic préparés ;
- prévention PostgreSQL des doubles réservations confirmées ;
- authentification API avec sessions et stockage sécurisé du jeton Windows ;
- audit des opérations sensibles côté backend.

## Structure du projet

```text
lib/                       Frontend Flutter Windows
  data/                    SQLite/Drift et repositories legacy
  logic/                   Services et règles métier existantes
  infrastructure/api/      Client Dio et session API
  ui/                      Écrans, dashboard et design system

backend/                   API FastAPI
  app/                     Routes, modèles SQLAlchemy et services
  alembic/                 Migrations PostgreSQL
  tests/                   Tests backend

infra/docker-compose.yml  PostgreSQL et API en développement
docs/                      Schéma PostgreSQL et plan de migration
```

## Prérequis

- Flutter stable avec support Windows ;
- Dart 3 ;
- Python 3.11 ou supérieur pour le backend ;
- Docker Desktop si PostgreSQL est lancé avec Docker ;
- Visual Studio avec les outils Desktop C++ pour compiler Windows.

## Frontend Flutter — mode local

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter run -d windows
```

La base SQLite est créée automatiquement dans le dossier de données applicatives Windows. Le premier lancement demande de créer le compte administrateur local `admin`.

Compiler une version Windows :

```bash
flutter build windows --release
```

## Backend FastAPI et PostgreSQL

Installer les dépendances Python :

```bash
cd backend
python -m venv .venv
```

Sous Windows :

```powershell
.venv\Scripts\Activate.ps1
python -m pip install -e ".[dev]"
```

Sous Linux/macOS :

```bash
source .venv/bin/activate
python -m pip install -e ".[dev]"
```

Lancer l'API :

```bash
uvicorn app.main:app --reload
```

Documentation OpenAPI : http://127.0.0.1:8000/docs
Healthcheck : `GET http://127.0.0.1:8000/api/v1/health`

## Démarrage avec Docker

Depuis le dossier `infra/` :

```bash
docker compose up --build
docker compose exec api alembic upgrade head
```

Le mot de passe PostgreSQL présent dans `docker-compose.yml` est réservé au développement local. Il doit être remplacé par des secrets d'environnement en production.

## Initialiser un établissement API

Créer d'abord un hôtel via l'API, puis utiliser son UUID pour créer le premier administrateur :

```bash
curl -X POST http://127.0.0.1:8000/api/v1/hotels \
  -H "Content-Type: application/json" \
  -d '{"legal_name":"Hotel Exemple SARL","trade_name":"Hotel Exemple","currency":"XOF"}'
```

```bash
curl -X POST http://127.0.0.1:8000/api/v1/auth/bootstrap \
  -H "Content-Type: application/json" \
  -d '{"hotel_id":"UUID_DE_L_HOTEL","username":"admin","display_name":"Administrateur","password":"HotelGest1"}'
```

La route `bootstrap` est destinée au provisioning initial. Elle refuse toute seconde initialisation du même établissement et devra être protégée par un secret d'installation ou désactivée en production.

## Lancer Flutter connecté à l'API

Le mode local Drift est utilisé par défaut. Pour activer le mode API :

```bash
flutter run -d windows \
  --dart-define=HOTELGEST_API_MODE=true \
  --dart-define=HOTELGEST_API_URL=http://127.0.0.1:8000/api/v1
```

Le jeton API est stocké avec `flutter_secure_storage` dans le coffre sécurisé Windows. Le bouton **Tester l'API** est disponible dans Paramétrage.

## Migrations PostgreSQL

Les migrations sont exécutées depuis `backend/` :

```bash
alembic upgrade head
alembic downgrade -1
```

Migrations actuelles :

1. établissement ;
2. utilisateurs, rôles, permissions et sessions ;
3. chambres, clients et réservations ;
4. séjours, factures et paiements ;
5. restaurant, bar et consommations ;
6. journal d'audit.

La migration des données SQLite n'est pas encore exécutée automatiquement. Elle doit suivre le [plan de migration SQLite vers PostgreSQL](docs/PLAN_MIGRATION_SQLITE_POSTGRES.md).

## Tests et validations

Frontend :

```bash
dart analyze
flutter analyze
flutter test
```

Backend :

```bash
cd backend
pytest
```

Les tests de production PostgreSQL, les tests de concurrence multi-utilisateur et les tests end-to-end Windows restent à compléter avant la mise en production.

## Documentation

- [Rapport d'audit technique](AUDIT_TECHNIQUE.md)
- [Architecture cible](ARCHITECTURE_CIBLE.md)
- [Schéma PostgreSQL](docs/SCHEMA_POSTGRESQL.md)
- [Plan de migration SQLite/PostgreSQL](docs/PLAN_MIGRATION_SQLITE_POSTGRES.md)
- [Design system HotelGest](DESIGN_SYSTEM_HOTELGEST.md)
- [Documentation backend](backend/README.md)

## État de la refonte

La refonte est volontairement progressive. Les services métier Flutter et SQLite sont conservés comme socle de transition. Le backend FastAPI et le frontend Dio sont introduits module par module ; aucune fonctionnalité opérationnelle ne doit être retirée sans remplacement validé et testé.
