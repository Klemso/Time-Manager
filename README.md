# ⏰ Time Manager

Application web de gestion du temps avec backend Django et frontend Flutter, entièrement containerisée avec Docker.

**Stack :** Django 5.2.7 • Flutter 3.35.5 • PostgreSQL 16 • Nginx • Docker

---

## 🚀 Démarrage Rapide - Développement

### Prérequis

- Docker et Docker Compose installés
- Git

### Installation

```bash
# 1. Cloner le projet
git clone https://github.com/EpitechMscProPromo2027/T-DEV-700-project-NCE_15.git
cd T-DEV-700-project-NCE_15

# 2. Créer le fichier d'environnement
cp .env.example .env

# 3. Lancer les conteneurs
docker-compose up -d

# 4. Appliquer les migrations
docker-compose exec backend python manage.py migrate

# 5. Peupler la base de données (optionnel)
bash scripts/seed/seed-database.sh dev
```

### Accéder à l'Application

| Service | URL | Identifiants |
|---------|-----|--------------|
| **Application** | http://localhost:8080 | Voir [DEV_DATA_CREDENTIALS.md](docs/seeding/DEV_DATA_CREDENTIALS.md) |
| **API REST** | http://localhost:8080/api/ | - |
| **Swagger** | http://localhost:8080/api/schema/swagger-ui/ | - |
| **Admin Django** | http://localhost:8080/admin/ | Admin : `dev-admin` / `dev123` |

### Identifiants de Développement

Après seeding dev :
- **Admin** : `dev-admin` / `dev123`
- **Managers** : `[username]` / `manager123`
- **Employés** : `[username]` / `user123`

📖 **Liste complète** : [docs/seeding/DEV_DATA_CREDENTIALS.md](docs/seeding/DEV_DATA_CREDENTIALS.md)

### Commandes Utiles

```bash
# Voir les logs
docker-compose logs -f backend

# Accéder au shell Django
docker-compose exec backend python manage.py shell

# Créer un superuser manuel
docker-compose exec backend python manage.py createsuperuser

# État de la base de données
bash scripts/seed/seed-database.sh status

# Arrêter les conteneurs
docker-compose down
```

---

## 🏭 Démarrage - Production

### Installation Production

```bash
# 1. Cloner le projet
git clone https://github.com/EpitechMscProPromo2027/T-DEV-700-project-NCE_15.git
cd T-DEV-700-project-NCE_15

# 2. Configurer les variables d'environnement
cp .env.prod.example .env.prod
# ⚠️ IMPORTANT : Modifier .env.prod avec vos valeurs sécurisées

# 3. Lancer les conteneurs en production
docker-compose -f docker-compose.prod.yml up -d

# 4. Appliquer les migrations
docker-compose -f docker-compose.prod.yml exec backend python manage.py migrate

# 5. Collecter les fichiers statiques
docker-compose -f docker-compose.prod.yml exec backend python manage.py collectstatic --noinput

# 6. Peupler avec des données professionnelles (optionnel)
bash scripts/seed/seed-database.sh prod
```

### Configuration Production Obligatoire

Dans `.env.prod`, **modifier impérativement** :

```env
# Sécurité
SECRET_KEY=votre-clé-secrète-très-longue-et-aléatoire
DEBUG=False
ALLOWED_HOSTS=votre-domaine.com,www.votre-domaine.com

# Base de données
DB_PASSWORD=mot-de-passe-très-sécurisé

# Après premier déploiement, changer TOUS les mots de passe
```

### Accès Production

- **Application** : http://[domaine].com (ou http://localhost)
- **Admin Django** : http://[domaine].com/admin/

⚠️ **Changer immédiatement les mots de passe par défaut après le premier déploiement !**

### Backup & Maintenance

```bash
# Créer un backup de la base
bash scripts/backup/backup.sh

# Restaurer depuis un backup
bash scripts/backup/restore.sh backups/prod_db_backup_2026-01-09_14-30-00.sql

# Voir les logs
docker-compose -f docker-compose.prod.yml logs -f
```

📖 **Documentation complète** : [docs/backup_restore/BACKUP.md](docs/backup_restore/BACKUP.md)

---

## 📚 Documentation

### 🏗️ Architecture & Design

| Document | Description |
|----------|-------------|
| [**ARCHITECTURE.md**](docs/architecture/ARCHITECTURE.md) | Architecture globale avec schémas (Docker, backend, frontend, CI/CD) |
| [**TECHSTACK.md**](docs/architecture/TECHSTACK.md) | Technologies utilisées et justifications des choix |
| [**ROLES-ET-PERMISSIONS.md**](docs/architecture/ROLES-ET-PERMISSIONS.md) | Système de rôles et permissions (Admin, Manager, Employee) |

### 🔧 Scripts & Outils

| Document | Description |
|----------|-------------|
| [**GUIDE-SCRIPTS.md**](docs/scripts/GUIDE-SCRIPTS.md) | Guide complet des scripts (backup, seed, tests) |
| [**TESTS-RESILIENCE.md**](docs/scripts/TESTS-RESILIENCE.md) | Tests de résilience Docker et persistance des logs |

### 🗃️ Base de Données

| Document | Description |
|----------|-------------|
| [**GUIDE-SEEDING.md**](docs/seeding/GUIDE-SEEDING.md) | Guide complet du seeding (dev et prod) |
| [**DATABASE-SEEDING-DEV.md**](docs/seeding/DATABASE-SEEDING-DEV.md) | Guide détaillé du seeding développement |
| [**DATABASE-SEEDING-PROD.md**](docs/seeding/DATABASE-SEEDING-PROD.md) | Guide détaillé du seeding production |
| [**DEV_DATA_CREDENTIALS.md**](docs/seeding/DEV_DATA_CREDENTIALS.md) | Identifiants de connexion pour le développement |
| [**DATABASE-MODELS-DJANGO.md**](docs/database_models/DATABASE-MODELS-DJANGO.md) | Modèles Django et relations |
| [**POSTGRES-TABLES.md**](docs/database_models/POSTGRES-TABLES.md) | Schéma des tables PostgreSQL |
| [**BACKUP.md**](docs/backup_restore/BACKUP.md) | Guide backup/restore de la base de données |
| [**TEST-BACKUP-RESTORE-REPORT.md**](docs/backup_restore/TEST-BACKUP-RESTORE-REPORT.md) | Rapports de tests backup/restore |

### 🐳 Docker & Déploiement

| Document | Description |
|----------|-------------|
| [**DOCKER-GUIDE.md**](docs/docker_doc/DOCKER-GUIDE.md) | Guide complet Docker (architecture, volumes, logs) |
| [**DOCKER-COMMANDS.md**](docs/docker_doc/DOCKER-COMMANDS.md) | Aide-mémoire des commandes Docker essentielles |

### 🌐 API

| Document | Description |
|----------|-------------|
| [**API.md**](docs/api/API.md) | Documentation des endpoints API REST |
| [**ROUTING-AND-URL-ARCHITECTURE.md**](docs/api/ROUTING-AND-URL-ARCHITECTURE.md) | Architecture du routage URL |

### 🧪 Tests & CI/CD

| Document | Description |
|----------|-------------|
| [**CICD-PIPELINE.md**](docs/test_ci/CICD-PIPELINE.md) | Pipeline GitHub Actions (tests, build, deploy) |
| [**TESTS-BACKEND.md**](docs/test_ci/TESTS-BACKEND.md) | Tests backend Django (pytest, couverture) |

---

## 🤝 Rejoindre le Projet

### Pour les Développeurs

1. **Fork le projet** sur GitHub
2. **Cloner votre fork** :
   ```bash
   git clone https://github.com/VOTRE-USERNAME/T-DEV-700-project-NCE_15.git
   ```
3. **Créer une branche** pour votre fonctionnalité :
   ```bash
   git checkout -b feat/ma-nouvelle-fonctionnalite
   ```
4. **Développer** en suivant nos conventions (voir ci-dessous)
5. **Tester** vos modifications :
   ```bash
   docker-compose exec backend pytest
   docker-compose exec frontend flutter test
   ```
6. **Commit** avec des messages clairs (Conventional Commits) :
   ```bash
   git commit -m "feat: ajout de la fonctionnalité X"
   ```
7. **Push** et créer une **Pull Request**

### Conventions de Code

**Branches :**
- `main` → Version stable de production
- `develop` → Développement en cours
- `feat/nom-feature` → Nouvelles fonctionnalités
- `fix/nom-bug` → Corrections de bugs
- `docs/nom-doc` → Documentation
- `test/nom-test` → Ajout de tests

**Commits :**
- Messages en anglais
- Format : [Conventional Commits](https://www.conventionalcommits.org/)
  - `feat:` Nouvelle fonctionnalité
  - `fix:` Correction de bug
  - `docs:` Documentation
  - `style:` Formatage
  - `refactor:` Refactoring
  - `test:` Ajout de tests
  - `chore:` Tâches maintenance

**Code :**
- **Backend** : PEP 8 (Python), formaté avec Black
- **Frontend** : Dart style guide, formaté avec `flutter format`
- **Tests** : Obligatoires pour toute nouvelle fonctionnalité

### Workflow Développement

1. Installer les hooks pre-commit :
   ```bash
   pip install pre-commit
   pre-commit install
   ```

2. Lancer les tests avant commit :
   ```bash
   # Backend
   docker-compose exec backend pytest --cov

   # Frontend
   docker-compose exec frontend flutter test --coverage
   ```

3. Vérifier le linting :
   ```bash
   # Backend
   docker-compose exec backend black . --check
   docker-compose exec backend flake8

   # Frontend
   docker-compose exec frontend flutter analyze
   ```

---

## 🛠️ Technologies

- **Backend** : Django 5.2.7, Django REST Framework, PostgreSQL 16
- **Frontend** : Flutter 3.35.5, Dart 3.x
- **Proxy** : Nginx 1.25
- **Containerisation** : Docker, Docker Compose
- **CI/CD** : GitHub Actions
- **Tests** : pytest (backend), flutter test (frontend)

📖 **Détails complets** : [docs/architecture/TECHSTACK.md](docs/architecture/TECHSTACK.md)

---

## 📊 Structure du Projet

```
T-DEV-700-project-NCE_15/
├── backend/              # Django API
├── frontend/             # Flutter Web
├── proxy/                # Nginx Config
├── scripts/              # Scripts utilitaires (backup, seed, tests)
├── docs/                 # Documentation complète
├── docker-compose.yml    # Config Docker Dev
└── docker-compose.prod.yml # Config Docker Prod
```

📖 **Structure détaillée** : [docs/architecture/ARCHITECTURE.md](docs/architecture/ARCHITECTURE.md)

---

## 🔒 Sécurité

- ⚠️ Ne **jamais** committer `.env` ou `.env.prod`
- 🔑 Utiliser des mots de passe forts en production
- 🔐 Changer la `SECRET_KEY` Django en production
- 🚫 Désactiver `DEBUG=False` en production
- 🌐 Configurer `ALLOWED_HOSTS` correctement
- 🔒 Utiliser HTTPS en production (certificats SSL)

---

## 📝 Licence

Ce projet est développé dans le cadre du cursus Epitech MSc Pro.

---

## 👥 Équipe

Projet réalisé par les étudiants de la promotion MSc Pro 2027 - Epitech Nice.

---

## 🆘 Support

- **Documentation** : Consultez le dossier [docs/](docs/)
- **Issues** : Ouvrez une issue sur GitHub
- **Questions** : Contactez l'équipe de développement

---
