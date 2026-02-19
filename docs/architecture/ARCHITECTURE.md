# 🏗️ Architecture de l'Application Time Manager

## 📋 Vue d'Ensemble

Time Manager est une application de gestion du temps containerisée avec une architecture client-serveur moderne. L'application est déployable en deux environnements distincts : **développement** et **production**.

## 📂 Structure du Projet

```
T-DEV-700-project-NCE_15/
├── .github/
│   └── workflows/
│       └── ci.yml                      # Pipeline CI/CD GitHub Actions
│
├── backend/                             # 🐍 Application Django (API REST)
│   ├── config/                         # Configuration du projet Django
│   │   ├── __init__.py
│   │   ├── settings.py                 # Configuration globale
│   │   ├── urls.py                     # Routage principal
│   │   ├── wsgi.py                     # Point d'entrée WSGI (prod)
│   │   └── asgi.py                     # Point d'entrée ASGI (async)
│   │
│   ├── user/                           # 👤 App gestion des utilisateurs
│   │   ├── migrations/                 # Migrations de base de données
│   │   ├── models.py                   # Modèle User (AUTH_USER_MODEL)
│   │   ├── serializers.py              # Sérialisation DRF
│   │   ├── views.py                    # ViewSets API
│   │   ├── permissions.py              # Permissions personnalisées
│   │   ├── urls.py                     # Routes API
│   │   ├── admin.py                    # Interface admin Django
│   │   └── tests.py                    # Tests unitaires
│   │
│   ├── team_manager/                   # 👥 App gestion des équipes
│   │   ├── migrations/
│   │   ├── models.py                   # Modèles Team, TeamMembership
│   │   ├── serializers.py
│   │   ├── views.py
│   │   ├── permissions.py
│   │   ├── urls.py
│   │   ├── admin.py
│   │   └── tests.py
│   │
│   ├── time_clock/                     # ⏰ App gestion des pointages
│   │   ├── migrations/
│   │   ├── models.py                   # Modèle ClockEntry
│   │   ├── serializers.py
│   │   ├── views.py
│   │   ├── permissions.py
│   │   ├── urls.py
│   │   ├── admin.py
│   │   └── tests.py
│   │
│   ├── reports/                        # 📊 App génération de rapports
│   │   ├── views.py                    # Endpoints de rapports
│   │   ├── utils.py                    # Utilitaires de calcul
│   │   └── urls.py
│   │
│   ├── logs/                           # 📝 Logs applicatifs (volume Docker)
│   │   ├── django.log
│   │   └── errors.log
│   │
│   ├── staticfiles/                    # 📦 Fichiers statiques (collectstatic)
│   │   ├── admin/                      # Admin Django
│   │   └── rest_framework/             # DRF
│   │
│   ├── Dockerfile.dev                  # 🐳 Image Docker développement
│   ├── Dockerfile.prod                 # 🐳 Image Docker production
│   ├── entrypoint.sh                   # Script d'initialisation
│   ├── manage.py                       # CLI Django
│   ├── requirements.txt                # Dépendances Python (prod)
│   ├── requirements-dev.txt            # Dépendances Python (dev)
│   ├── pytest.ini                      # Configuration pytest
│   ├── pytest.env                      # Variables env pour tests
│   ├── seed_database.py                # Script de seeding
│   └── seed_dev.py                     # Données de développement
│
├── frontend/                            # 📱 Application Flutter (Web/Mobile)
│   ├── lib/                            # Code source Dart
│   │   ├── main.dart                   # Point d'entrée
│   │   ├── config/                     # Configuration app
│   │   │   ├── app_config.dart
│   │   │   └── environment.dart
│   │   ├── core/                       # Fonctionnalités communes
│   │   │   ├── api/                    # Client HTTP
│   │   │   ├── auth/                   # Authentification
│   │   │   ├── models/                 # Modèles de données
│   │   │   ├── utils/                  # Utilitaires
│   │   │   └── widgets/                # Widgets réutilisables
│   │   └── features/                   # Fonctionnalités métier
│   │       ├── auth/                   # Login, Register
│   │       ├── dashboard/              # Tableau de bord
│   │       ├── clock/                  # Pointage
│   │       ├── team/                   # Équipes
│   │       └── profile/                # Profil utilisateur
│   │
│   ├── test/                           # 🧪 Tests Flutter
│   │   ├── features/                   # Tests par feature
│   │   ├── widget_test.mocks.dart
│   │   └── flutter_test_config.dart
│   │
│   ├── web/                            # Assets Web
│   │   ├── index.html
│   │   ├── manifest.json
│   │   ├── favicon.png
│   │   └── icons/
│   │
│   ├── android/                        # Configuration Android
│   ├── ios/                            # Configuration iOS
│   ├── linux/                          # Configuration Linux
│   ├── macos/                          # Configuration macOS
│   ├── windows/                        # Configuration Windows
│   │
│   ├── config/                         # Fichiers de configuration
│   │   ├── dev_config.json             # Config développement
│   │   └── prod_config.json            # Config production
│   │
│   ├── coverage/                       # Rapports de couverture
│   ├── logs/                           # Logs (volume Docker)
│   │
│   ├── Dockerfile.dev                  # 🐳 Image Docker développement
│   ├── Dockerfile.prod                 # 🐳 Image Docker production
│   ├── Dockerfile.build                # 🐳 Image pour build
│   ├── docker-compose.build.yml        # Build config
│   ├── pubspec.yaml                    # Dépendances Dart/Flutter
│   ├── pubspec.lock                    # Lock file dépendances
│   ├── analysis_options.yaml           # Options linter Dart
│   └── README.md
│
├── proxy/                               # 🔀 Configuration Nginx
│   ├── nginx.dev.conf                  # Config développement
│   └── nginx.prod.conf                 # Config production
│
├── scripts/                             # 🔧 Scripts utilitaires
│   ├── backup/                         # Scripts backup/restore
│   │   ├── backup.sh                   # Créer backup PostgreSQL
│   │   └── restore.sh                  # Restaurer backup
│   ├── seed/                           # Scripts de seeding
│   │   └── seed-database.sh            # Peupler la base
│   └── tests/                          # Scripts de tests
│       ├── test-resilience.sh          # Tests résilience (Linux/Mac)
│       └── test-resilience.ps1         # Tests résilience (Windows)
│
├── docs/                                # 📚 Documentation complète
│   ├── architecture/                   # Architecture & design
│   │   ├── ARCHITECTURE.md             # Ce fichier
│   │   ├── TECHSTACK.md                # Stack technique
│   │   └── ROLES-ET-PERMISSIONS.md     # Système de permissions
│   ├── api/                            # Documentation API
│   │   ├── API.md                      # Endpoints API
│   │   └── ROUTING-AND-URL-ARCHITECTURE.md
│   ├── scripts/                        # Documentation scripts
│   │   ├── GUIDE-SCRIPTS.md            # Guide complet
│   │   └── TESTS-RESILIENCE.md         # Tests de résilience
│   ├── seeding/                        # Documentation seeding
│   │   ├── GUIDE-SEEDING.md            # Guide seeding
│   │   └── DEV-DATA-CREDENTIALS.md     # Identifiants dev
│   ├── backup_restore/                 # Documentation backup
│   │   ├── BACKUP.md                   # Guide backup/restore
│   │   └── TEST-BACKUP-RESTORE-REPORT.md
│   ├── database_models/                # Modèles de données
│   │   ├── DATABASE-MODELS-DJANGO.md
│   │   └── POSTGRES-TABLES.md
│   ├── docker_doc/                     # Documentation Docker
│   │   ├── DOCKER-GUIDE.md             # Guide complet Docker
│   │   └── DOCKER-COMMANDS.md          # Commandes essentielles
│   └── test_ci/                        # Documentation CI/CD
│       ├── CICD-PIPELINE.md            # Pipeline CI/CD
│       └── TESTS-BACKEND.md            # Tests backend
│
├── docker-compose.yml                   # 🐳 Config Docker Compose (DEV)
├── docker-compose.prod.yml              # 🐳 Config Docker Compose (PROD)
│
├── .env.example                         # Exemple variables env (DEV)
├── .env.prod.example                    # Exemple variables env (PROD)
├── .env.dev                            # Variables env dev (non versionné)
├── .env.prod                           # Variables env prod (non versionné)
│
├── .gitignore                          # Fichiers ignorés par Git
└── README.md                           # Documentation principale
```

### 🗂️ Organisation des Fichiers Clés

| Fichier | Description |
|---------|-------------|
| `docker-compose.yml` | Configuration Docker pour développement (hot reload, bind mounts) |
| `docker-compose.prod.yml` | Configuration Docker pour production (optimisé, sécurisé) |
| `backend/config/settings.py` | Configuration globale Django (database, apps, middleware) |
| `backend/requirements.txt` | Dépendances Python production |
| `backend/manage.py` | CLI Django (migrations, shell, runserver) |
| `frontend/lib/main.dart` | Point d'entrée Flutter |
| `frontend/pubspec.yaml` | Dépendances Flutter et métadonnées |
| `proxy/nginx.*.conf` | Configuration du reverse proxy |
| `.github/workflows/ci.yml` | Pipeline CI/CD automatisé |

### 📦 Volumes Docker Persistants

Ces volumes sont créés automatiquement par Docker Compose et persistent entre redémarrages :

**Développement :**
- `postgres_data` → `/var/lib/postgresql/data` (Base de données)
- `postgres_logs` → `/var/log/postgresql` (Logs PostgreSQL)
- `backend_logs` → `/app/logs` (Logs Django)
- `nginx_logs` → `/var/log/nginx` (Logs Nginx)
- `frontend_logs` → `/app/logs` (Logs Flutter)

**Production :**
- `postgres_data_prod` → `/var/lib/postgresql/data`
- `postgres_logs_prod` → `/var/log/postgresql`
- `backend_logs_prod` → `/app/logs`
- `nginx_logs_prod` → `/var/log/nginx`
- `frontend_logs_prod` → `/var/log/nginx`

## 🌐 Architecture Globale

```
┌─────────────────────────────────────────────────────────────────┐
│                         UTILISATEUR                             │
│                      (Navigateur Web)                           │
└────────────────────────────┬────────────────────────────────────┘
                             │
                             │ HTTP/HTTPS
                             │ Port 8080 (Dev) / 80 (Prod)
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                     NGINX REVERSE PROXY                         │
│                    (Routage & Load Balancing)                   │
│  • /api/*  → Backend Django                                     │
│  • /*      → Frontend Flutter                                   │
└────────────┬───────────────────────────────┬────────────────────┘
             │                               │
             │                               │
    ┌────────▼────────┐           ┌─────────▼──────────┐
    │     BACKEND     │           │     FRONTEND       │
    │  Django + DRF   │           │   Flutter Web      │
    │  (API REST)     │           │   (Application)    │
    └────────┬────────┘           └────────────────────┘
             │
             │ SQL
             ▼
    ┌────────────────┐
    │   PostgreSQL   │
    │  (Base données)│
    └────────────────┘
```

## 🐳 Architecture Docker

### Environnement de Développement

```
┌─────────────────────────────────────────────────────────────────────┐
│                    Docker Compose (Dev)                             │
│                    timemanager_dev                                  │
├─────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │  Container: timemanager_proxy                                 │  │
│  │  Image: nginx:1.25-alpine                                     │  │
│  │  Ports: 8080:80                                               │  │
│  │  Volume: nginx_logs:/var/log/nginx                            │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                            ↓ Reverse Proxy                          │
│  ┌────────────────────────────────┬──────────────────────────────┐  │
│  │                                │                              │  │
│  │  Container: backend            │  Container: frontend         │  │
│  │  Build: Dockerfile.dev         │  Build: Dockerfile.dev       │  │
│  │  Command: runserver 0.0.0.0    │  Target: web-dev             │  │
│  │  Volume: ./backend:/app (bind) │  Volume: ./frontend:/app     │  │
│  │  Volume: backend_logs:/app/logs│  Volume: frontend_logs       │  │
│  │  Port: 8000 (internal)         │  Port: 8001 (internal)       │  │
│  │  Hot Reload: yes               │  Hot Reload: yes             │  │
│  └────────────────┬───────────────┴──────────────────────────────┘  │
│                   │                                                 │
│                   │ PostgreSQL Connection                           │
│                   ▼                                                 │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │  Container: timemanager_db                                    │  │
│  │  Image: postgres:16-alpine                                    │  │
│  │  Port: 5432:5432 (exposed)                                    │  │
│  │  Volume: postgres_data:/var/lib/postgresql/data               │  │
│  │  Volume: postgres_logs:/var/log/postgresql                    │  │
│  │  Healthcheck: pg_isready                                      │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                                                                     │
│  Network: timemanager_network                                       │
└─────────────────────────────────────────────────────────────────────┘
```

**Caractéristiques Dev :**
- 🔄 Hot reload activé (backend et frontend)
- 🗂️ Volumes bind pour le code source
- 🔍 Logs verbeux pour le debugging
- 🔌 Port PostgreSQL exposé (5432) pour accès direct
- 📝 Variables d'environnement : `.env.dev`

### Environnement de Production

```
┌─────────────────────────────────────────────────────────────────────┐
│                    Docker Compose (Prod)                            │
│                    timemanager_prod                                 │
├─────────────────────────────────────────────────────────────────────┤
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │  Container: timemanager_proxy_prod                            │  │
│  │  Image: nginx:1.25-alpine                                     │  │
│  │  Ports: 80:80                                                 │  │
│  │  Volume: nginx_logs_prod:/var/log/nginx                       │  │
│  │  Restart: unless-stopped                                      │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                            ↓ Reverse Proxy                          │
│  ┌────────────────────────────────┬──────────────────────────────┐  │
│  │                                │                              │  │
│  │  Container: backend_prod       │  Container: frontend_prod    │  │
│  │  Build: Dockerfile.prod        │  Build: Dockerfile.prod      │  │
│  │  Command: gunicorn + nginx     │  Static Build (Nginx)        │  │
│  │  Volume: backend_logs_prod     │  Volume: frontend_logs       │  │
│  │  Port: 8000 (internal)         │  Port: 80 (internal)         │  │
│  │  Restart: unless-stopped       │  Restart: unless-stopped     │  │
│  │  No bind mounts (security)     │  No bind mounts              │  │
│  └────────────────┬───────────────┴──────────────────────────────┘  │
│                   │                                                 │
│                   │ PostgreSQL Connection                           │
│                   ▼                                                 │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │  Container: timemanager_db_prod                               │  │
│  │  Image: postgres:16-alpine                                    │  │
│  │  Port: 5433:5432 (external port différent)                    │  │
│  │  Volume: postgres_data_prod:/var/lib/postgresql/data          │  │
│  │  Volume: postgres_logs_prod:/var/log/postgresql               │  │
│  │  Healthcheck: pg_isready                                      │  │
│  │  Restart: unless-stopped                                      │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                                                                     │
│  Network: timemanager_network_prod                                  │
└─────────────────────────────────────────────────────────────────────┘
```

**Caractéristiques Prod :**
- 🚀 Code compilé et optimisé
- 🔒 Aucun bind mount (sécurité)
- 🔄 Auto-restart sur crash (`unless-stopped`)
- 📦 Images pré-construites (option via GitHub Container Registry)
- 📝 Variables d'environnement : `.env.prod`
- 💪 Gunicorn pour servir Django (performance)
- 🗜️ Frontend compilé en static HTML/JS

## 🗂️ Volumes Docker Persistants

### Développement

```
┌─────────────────────────────────────────────────────┐
│            VOLUMES DOCKER (Dev)                     │
├─────────────────────────────────────────────────────┤
│  postgres_data         → Base de données            │
│  postgres_logs         → Logs PostgreSQL            │
│  backend_logs          → Logs Django                │
│  nginx_logs            → Logs Nginx                 │
│  frontend_logs         → Logs Flutter               │
└─────────────────────────────────────────────────────┘
```

### Production

```
┌─────────────────────────────────────────────────────┐
│            VOLUMES DOCKER (Prod)                    │
├─────────────────────────────────────────────────────┤
│  postgres_data_prod    → Base de données            │
│  postgres_logs_prod    → Logs PostgreSQL            │
│  backend_logs_prod     → Logs Django                │
│  nginx_logs_prod       → Logs Nginx                 │
│  frontend_logs_prod    → Logs Flutter/Nginx         │
└─────────────────────────────────────────────────────┘
```

**Persistance garantie :**
- ✅ Les données survivent à `docker-compose down`
- ✅ Les logs sont conservés entre redémarrages
- ✅ Backup possible via scripts dédiés

## 🔄 CI/CD - GitHub Actions

```
┌─────────────────────────────────────────────────────────────────┐
│                    GitHub Actions Workflow                      │
│                    (.github/workflows/ci.yml)                   │
└─────────────────────────────────────────────────────────────────┘
                               │
                               │ Git Push/PR
                               ▼
┌─────────────────────────────────────────────────────────────────┐
│  1. CODE QUALITY                                                │
│     • Linting Backend (flake8, black)                           │
│     • Linting Frontend (dart analyze, flutter format)           │
│     • Code Security Scan                                        │
└──────────────────────────┬──────────────────────────────────────┘
                           │ Pass ✅
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│  2. TESTS UNITAIRES                                             │
│     • Backend: pytest (Django tests)                            │
│     • Frontend: flutter test                                    │
│     • Coverage Report                                           │
└──────────────────────────┬──────────────────────────────────────┘
                           │ Pass ✅
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│  3. BUILD & PUSH IMAGES                                         │
│     • Build Backend Docker Image                                │
│     • Build Frontend Docker Image                               │
│     • Tag: latest, commit SHA                                   │
│     • Push to GitHub Container Registry                         │
│       ghcr.io/epitechmscpropromo2027/t-dev-700-project-nce_15/  │
└──────────────────────────┬──────────────────────────────────────┘
                           │ Success ✅
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│  4. DEPLOY (si branche main/production)                         │
│     • Pull images from GHCR                                     │
│     • Update docker-compose on server                           │
│     • Restart containers with new images                        │
└─────────────────────────────────────────────────────────────────┘
```

**Déclencheurs CI/CD :**
- 🔀 Push sur branches `main`, `develop`, `staging`
- 📬 Pull Requests
- 🏷️ Tags de version

**Environnements déployés :**
- `develop` → Environnement de staging
- `main` → Environnement de production

## 🖥️ Backend - Django

### Architecture Django

```
┌─────────────────────────────────────────────────────────────┐
│                    BACKEND (Django)                         │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌────────────────────────────────────────────────────┐     │
│  │              Django Project: config/               │     │
│  │  • settings.py    - Configuration globale          │     │
│  │  • urls.py        - Routage principal              │     │
│  │  • wsgi.py/asgi.py - Points d'entrée               │     │
│  └────────────────────────────────────────────────────┘     │
│                          │                                  │
│                          │ Inclut                           │
│                          ▼                                  │
│  ┌──────────────────────────────────────────────────┐       │
│  │           Django REST Framework (DRF)            │       │
│  │  • Sérialisation JSON                            │       │
│  │  • ViewSets & Routers                            │       │
│  │  • Permissions & Authentication                  │       │
│  │  • API Documentation (Swagger/OpenAPI)           │       │
│  └──────────────────────────────────────────────────┘       │
│                         │                                   │
│  ┌──────────────────────┴────────────────────────┐          │
│  │                                               │          │
│  │  ┌─────────────────┐   ┌──────────────────┐   │          │
│  │  │   user/         │   │  team_manager/   │   │          │
│  │  │  • Models       │   │  • Models        │   │          │
│  │  │  • Serializers  │   │  • Serializers   │   │          │
│  │  │  • Views        │   │  • Views         │   │          │
│  │  │  • Permissions  │   │  • Views         │   │          │
│  │  │  • URLs         │   │  • URLs          │   │          │
│  │  └─────────────────┘   └──────────────────┘   │          │
│  │                                               │          │
│  │           ┌──────────────────┐                │          │
│  │           │  time_clock/     │                │          │
│  │           │  • Models        │                │          │
│  │           │  • Serializers   │                │          │
│  │           │  • Views         │                │          │
│  │           │  • URLs          │                │          │
│  │           └──────────────────┘                │          │
│  └───────────────────────────────────────────────┘          │
│                          │                                  │
│                          │ ORM (Django)                     │
│                          ▼                                  │
│              ┌────────────────────┐                         │
│              │    PostgreSQL 16   │                         │
│              └────────────────────┘                         │
└─────────────────────────────────────────────────────────────┘
```

**Applications Django :**
1. **user/** - Gestion des utilisateurs et authentification
2. **team_manager/** - Gestion des équipes
3. **time_clock/** - Gestion des pointages

**Technologies Backend :**
- Django 5.2.7
- Django REST Framework
- PostgreSQL (psycopg2)
- Gunicorn (production)
- JWT Authentication

## 📱 Frontend - Flutter

### Architecture Flutter

```
┌─────────────────────────────────────────────────────────────┐
│                   FRONTEND (Flutter Web)                    │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌────────────────────────────────────────────────────┐     │
│  │                   Presentation Layer               │     │
│  │  lib/screens/                                      │     │
│  │    • LoginScreen                                   │     │
│  │    • DashboardScreen                               │     │
│  │    • ClockScreen                                   │     │
│  │    • TeamScreen                                    │     │
│  │    • ProfileScreen                                 │     │
│  └────────────────────┬───────────────────────────────┘     │
│                       │                                     │
│                       │ Utilise                             │
│                       ▼                                     │
│  ┌────────────────────────────────────────────────────┐     │
│  │                   Business Logic                   │     │
│  │  lib/providers/ ou lib/blocs/                      │     │
│  │    • AuthProvider                                  │     │
│  │    • UserProvider                                  │     │
│  │    • TeamProvider                                  │     │
│  │    • ClockProvider                                 │     │
│  └────────────────────┬───────────────────────────────┘     │
│                       │                                     │
│                       │ Appelle                             │
│                       ▼                                     │
│  ┌────────────────────────────────────────────────────┐     │
│  │                   Data Layer                       │     │
│  │  lib/services/                                     │     │
│  │    • ApiService (HTTP Client)                      │     │
│  │    • AuthService                                   │     │
│  │    • StorageService (LocalStorage)                 │     │
│  └────────────────────┬───────────────────────────────┘     │
│                       │                                     │
│                       │ HTTP Requests                       │
│                       ▼                                     │
│              ┌────────────────┐                             │
│              │  Backend API   │                             │
│              │  (Django DRF)  │                             │
│              └────────────────┘                             │
└─────────────────────────────────────────────────────────────┘
```

**Composants Flutter :**
- **Screens** : Pages de l'application
- **Widgets** : Composants réutilisables
- **Providers/BLoC** : Gestion d'état
- **Services** : Communication API
- **Models** : Classes de données

**Technologies Frontend :**
- Flutter 3.35.5
- Dart
- HTTP package pour API calls
- Provider ou BLoC pour state management
- Material Design components

## 🔐 Sécurité & Authentification

```
┌─────────────────────────────────────────────────────────────┐
│                    Flux d'Authentification                  │
└─────────────────────────────────────────────────────────────┘

Frontend (Flutter)              Backend (Django)
      │                                │
      │  POST /api/auth/login          │
      │  {username, password}          │
      ├───────────────────────────────>│
      │                                │  Vérification
      │                                │  credentials
      │                                │
      │     JWT Token + Refresh        │
      │<───────────────────────────────┤
      │                                │
      │  Store in LocalStorage         │
      │                                │
      │  GET /api/users/me             │
      │  Header: Authorization Bearer  │
      ├───────────────────────────────>│
      │                                │  Validation JWT
      │                                │  + Permissions
      │     User Data                  │
      │<───────────────────────────────┤
      │                                │
```

**Mécanismes de sécurité :**
- 🔑 JWT (JSON Web Tokens) pour l'authentification
- 🔒 Tokens refresh pour session longue durée
- 🛡️ CORS configuré (Cross-Origin Resource Sharing)
- 👤 Système de rôles et permissions (voir [ROLES-ET-PERMISSIONS.md](ROLES-ET-PERMISSIONS.md))
- 🔐 HTTPS en production (recommandé)

## 📊 Flux de Données

### Exemple : Pointage d'un utilisateur

```
┌──────────────┐     1. Click "Clock In"      ┌──────────────┐
│   Flutter    │─────────────────────────────>│  ApiService  │
│   ClockScreen│                              │   (HTTP)     │
└──────────────┘                              └───────┬──────┘
                                                      │
                                          2. POST /api/clock/
                                          Authorization: Bearer <token>
                                          Body: {action: "IN"}
                                                       │
                                                       ▼
                                               ┌──────────────┐
                                               │    Nginx     │
                                               │ Reverse Proxy│
                                               └───────┬──────┘
                                                       │
                                          3. Route to Backend
                                                       │
                                                       ▼
                                               ┌──────────────┐
                                               │   Django     │
                                               │   Backend    │
                                               └───────┬──────┘
                                                       │
                                          4. Validate JWT + Permissions
                                                       │
                                                       ▼
                                               ┌──────────────┐
                                               │  time_clock  │
                                               │   ViewSet    │
                                               └───────┬──────┘
                                                       │
                                          5. Create ClockEntry
                                                       │
                                                       ▼
                                               ┌──────────────┐
                                               │  PostgreSQL  │
                                               │   Database   │
                                               └───────┬──────┘
                                                       │
                                          6. Return ClockEntry data
                                                       │
┌──────────────┐     7. Update UI             ┌───────▼──────┐
│   Flutter    │<─────────────────────────────│  ApiService  │
│   ClockScreen│                              │   Response   │
└──────────────┘                              └──────────────┘
```

## 🗄️ Base de Données

### Modèle de Données Simplifié

```
┌─────────────────────┐
│       User          │
│  • id (PK)          │
│  • username         │
│  • email            │
│  • role             │──────┐
│  • password_hash    │      │
└─────────────────────┘      │
          │                  │
          │ 1                │ N
          │                  │
          │                  │
          │ N         ┌──────▼──────────┐
          └──────────>│ TeamMembership  │
                      │  • user_id (FK) │
                      │  • team_id (FK) │
                      └───────┬─────────┘
                              │
                              │ N
                              │
                      ┌───────▼─────────┐
                      │      Team       │
                      │  • id (PK)      │
                      │  • name         │
                      │  • manager_id   │
                      └─────────────────┘

┌─────────────────────┐
│    ClockEntry       │
│  • id (PK)          │
│  • user_id (FK)     │───> User
│  • clock_time       │
│  • status (IN/OUT)  │
└─────────────────────┘
```

**Documentation complète :** [docs/database_models/](../database_models/)

## 🚀 Déploiement

### Flux de Déploiement

```
Developer                  GitHub              CI/CD              Production
    │                        │                  │                     │
    │  git push              │                  │                     │
    ├───────────────────────>│                  │                     │
    │                        │  Trigger CI      │                     │
    │                        ├─────────────────>│                     │
    │                        │                  │  Run Tests          │
    │                        │                  │  Build Images       │
    │                        │                  │  Push to GHCR       │
    │                        │                  │                     │
    │                        │                  │  Deploy             │
    │                        │                  ├────────────────────>│
    │                        │                  │                     │
    │                        │                  │  Pull Images        │
    │                        │                  │  docker-compose up  │
    │                        │                  │                     │
    │                  Deployment Success       │                     │
    │<──────────────────────────────────────────┤                     │
```

## 📚 Documentation Complémentaire

| Sujet | Fichier |
|-------|---------|
| Rôles et Permissions | [ROLES-ET-PERMISSIONS.md](ROLES-ET-PERMISSIONS.md) |
| Technologies utilisées | [TECHSTACK.md](TECHSTACK.md) |
| Scripts utilitaires | [docs/scripts/GUIDE-SCRIPTS.md](../scripts/GUIDE-SCRIPTS.md) |
| Docker détaillé | [docs/docker_doc/](../docker_doc/) |
| Modèles de données | [docs/database_models/](../database_models/) |
| API Documentation | [docs/api/](../api/) |

---
