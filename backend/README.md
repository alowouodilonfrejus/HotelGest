# HotelGest API

Socle FastAPI de la future architecture client-serveur.

## Démarrage local

Depuis `backend/`, après installation des dépendances :

```bash
python -m pip install -e '.[dev]'
uvicorn app.main:app --reload
```

Documentation OpenAPI : `http://127.0.0.1:8000/docs`
Contrôle de santé : `GET /api/v1/health`

## PostgreSQL avec Docker

Depuis `infra/` :

```bash
docker compose up --build
```

Les migrations seront exécutées avec :

```bash
alembic upgrade head
```

Le mot de passe présent dans `docker-compose.yml` est réservé au développement local. Il ne doit jamais être utilisé en production.
