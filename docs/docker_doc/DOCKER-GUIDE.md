# 🐳 Guide Docker - Time Manager Application

## Table des matières
1. [Architecture Docker](#architecture-docker)
2. [Configuration des Logs Persistants](#configuration-des-logs-persistants)
3. [Bonnes Pratiques Implémentées](#bonnes-pratiques-implémentées)
4. [Tests de Résilience](#tests-de-résilience)
5. [Commandes Essentielles](#commandes-essentielles)

---

## Architecture Docker

### Structure des Conteneurs

L'application est divisée en **4 conteneurs isolés** :

```
┌─────────────────────────────────────────────────────────────┐
│                      NGINX (Reverse Proxy)                   │
│                    Port: 80 (dev), 80/443 (prod)            │
└──────────────┬──────────────────────────────┬───────────────┘
               │                              │
       ┌───────▼────────┐            ┌───────▼────────┐
       │ Backend        │            │ Frontend       │
       │ Django         │            │ Flutter Web    │
       │ Port: 8000     │            │ Port: 3000/80  │
       └───────┬────────┘            └────────────────┘
               │
       ┌───────▼────────┐
       │ PostgreSQL     │
       │ Database       │
       │ Port: 5432     │
       └────────────────┘
```

### Fichiers Docker

#### Environnement de Développement
- `docker-compose.yml` : Orchestration dev
- `backend/Dockerfile.dev` : Image backend dev avec hot reload
- `frontend/Dockerfile.dev` : Image frontend dev avec hot reload
- `proxy/nginx.dev.conf` : Configuration nginx dev avec logs détaillés

#### Environnement de Production
- `docker-compose.prod.yml` : Orchestration prod
- `backend/Dockerfile.prod` : Image backend prod optimisée (multi-stage build)
- `frontend/Dockerfile.prod` : Image frontend prod optimisée
- `proxy/nginx.prod.conf` : Configuration nginx prod avec sécurité et rate limiting

---

## Configuration des Logs Persistants

### ✅ Principe de Persistance

**Tous les logs sont stockés dans des volumes Docker nommés** qui survivent aux :
- Arrêts de conteneurs (`docker-compose down`)
- Redémarrages de conteneurs (`docker-compose restart`)
- Crashes de conteneurs
- Recréations de conteneurs

### Volumes de Logs

#### Développement
```yaml
volumes:
  postgres_data:      # Données PostgreSQL
  postgres_logs:      # Logs PostgreSQL
  backend_logs:       # Logs Django (django.log, errors.log)
  frontend_logs:      # Logs Flutter
  nginx_logs:         # Logs Nginx (access.log, error.log)
```

#### Production
```yaml
volumes:
  postgres_data_prod:
  postgres_logs_prod:
  backend_logs_prod:  # django.log, errors.log
  frontend_logs_prod:
  nginx_logs_prod:    # access.log, error.log
```

### Configuration des Logs par Service

#### 1. Backend Django

**Emplacement**: `/app/logs/`

Fichiers de logs :
- `django.log` - Logs généraux de Django (niveau INFO+)
- `errors.log` - Erreurs uniquement (niveau ERROR+)

Note: Pour faciliter l'évaluation et la maintenance, les logs backend sont consolidés en deux fichiers. En production, Gunicorn peut aussi écrire sur stdout/stderr (consultable avec `docker-compose logs`).

**Configuration**: Voir `backend/config/settings.py` section `LOGGING`

**Rotation des logs** : RotatingFileHandler
- Taille max : 10 MB par fichier
- Backup : 5 fichiers
- Total : ~50 MB de logs persistants

**Niveaux de logs** :
- Dev : `DEBUG` pour tout
- Prod : `INFO` pour l'application, `WARNING` pour Django

#### 2. Nginx Proxy

**Emplacement**: `/var/log/nginx/`

Fichiers de logs :
- `access.log` - Toutes les requêtes HTTP (format détaillé en dev)
- `error.log` - Erreurs Nginx

Note: Nous conservons deux fichiers Nginx (accès + erreurs) pour simplicité et preuve de persistance lors de la démonstration. Le format peut être structuré en prod si nécessaire.

**Format de logs** :
- Dev : Format détaillé avec temps de réponse
- Prod : Format JSON pour faciliter l'analyse

#### 3. PostgreSQL

**Emplacement**: `/var/log/postgresql/`

Logs gérés par PostgreSQL avec configuration par défaut.

#### 4. Frontend Flutter

**Emplacement**: `/app/logs/` (dev) ou `/var/log/nginx/` (prod)

En production, le frontend est servi par Nginx, donc les logs sont dans les logs Nginx.

### Configuration Docker Logging

Tous les conteneurs utilisent le driver `json-file` avec rotation :

**Développement** :
```yaml
logging:
  driver: "json-file"
  options:
    max-size: "10m"
    max-file: "3"
```

**Production** :
```yaml
logging:
  driver: "json-file"
  options:
    max-size: "20m"
    max-file: "5"
```

Cela limite les logs Docker à 30 MB (dev) ou 100 MB (prod) par conteneur.

---

## Bonnes Pratiques Implémentées

### ✅ 1. Dockerfiles Valides et Optimisés

#### Backend
- **Multi-stage build** en production pour réduire la taille de l'image
- **Utilisateur non-root** (`appuser`) en production pour la sécurité
- **Cache des dépendances** séparé du code pour accélérer les builds
- **Health checks** intégrés pour vérifier l'état de l'application

#### Frontend
- **Build optimisé** avec Flutter web en production
- **Nginx Alpine** léger pour servir les fichiers statiques
- **Compression gzip** activée

### ✅ 2. Isolation des Conteneurs

Chaque service est dans son propre conteneur :
- **Backend** : Django + Gunicorn
- **Frontend** : Flutter Web + Nginx
- **Database** : PostgreSQL
- **Proxy** : Nginx reverse proxy

Communication via un réseau Docker interne.

### ✅ 3. Persistance des Données

**Volumes persistants** pour :
- Base de données PostgreSQL
- Logs de tous les services
- Fichiers statiques (si nécessaire)

### ✅ 4. Orchestration avec docker-compose

- **Dépendances** clairement définies (`depends_on`)
- **Health checks** pour PostgreSQL
- **Réseaux** isolés par environnement
- **Variables d'environnement** sécurisées (fichier `.env`)

### ✅ 5. Séparation Dev/Prod

**Fichiers séparés** :
- `docker-compose.yml` ≠ `docker-compose.prod.yml`
- `Dockerfile.dev` ≠ `Dockerfile.prod`
- `nginx.dev.conf` ≠ `nginx.prod.conf`

**Différences dev/prod** :

| Aspect | Dev | Prod |
|--------|-----|------|
| **Fichier compose** | `docker-compose.yml` | `docker-compose.prod.yml` |
| **Debug Django** | `DEBUG=True` | `DEBUG=False` |
| **Serveur backend** | `runserver` | `gunicorn` |
| **Logs niveau** | `DEBUG` | `INFO/WARN` |
| **Hot reload** | ✅ Oui | ❌ Non |
| **Multi-stage build** | ❌ Non | ✅ Oui |
| **Utilisateur** | root | non-root |
| **Nginx logs** | Détaillé | JSON |
| **Rate limiting** | ❌ Non | ✅ Oui |
| **Security headers** | Basique | Renforcés |
| **Volumes logs** | `*_logs` | `*_logs_prod` |
| **Ports exposés** | 5432, 80 | 80, 443 |


### ✅ 6. Sécurité

- **Headers de sécurité** dans Nginx prod
- **Rate limiting** pour prévenir les abus
- **Utilisateur non-root** en production
- **Secrets** dans fichier `.env` (non versionné)
- **HTTPS ready** (port 443 exposé)

### ✅ 7. Monitoring et Health Checks

- **Endpoint health** : `/api/health/` (backend)
- **Endpoint health** : `/nginx-health` (nginx)
- **Docker health checks** dans les Dockerfiles
- **Logs structurés** (JSON en prod)

### ✅ 8. Restart Policies

Tous les conteneurs en production ont `restart: unless-stopped` pour :
- Auto-redémarrage en cas de crash
- Redémarrage après reboot du serveur
- Haute disponibilité

---

## Tests de Résilience

### Script de Test Automatisé

Un script est fourni pour tester la résilience :

```bash
bash scripts/tests/test-resilience.sh      # Dev
bash scripts/tests/test-resilience.sh prod # Production
```

Le script teste : état initial, génération de logs, crash des conteneurs, arrêt complet, et persistance.

### Tests Manuels

#### Test 1 : Persistance après arrêt

```bash
# Démarrer les conteneurs
docker-compose up -d

# Générer des logs
curl http://localhost/api/health/

# Voir les logs
docker-compose exec backend ls -lh /app/logs/

# Arrêter les conteneurs
docker-compose down

# Redémarrer
docker-compose up -d

# Vérifier que les logs existent toujours
docker-compose exec backend cat /app/logs/django.log
```

#### Test 2 : Persistance après crash

```bash
# Tuer un conteneur brutalement
docker-compose kill backend

# Redémarrer
docker-compose up -d backend

# Vérifier les logs
docker-compose exec backend cat /app/logs/django.log
```

#### Test 3 : Persistance après recreation

```bash
# Supprimer et recréer les conteneurs (SANS supprimer les volumes)
docker-compose up -d --force-recreate

# Les logs doivent toujours être présents
docker-compose exec backend ls -lh /app/logs/
```

#### Test 4 : Vérifier les volumes

```bash
# Lister les volumes de logs
docker volume ls | grep logs

# Inspecter un volume
docker volume inspect timemanager_backend_logs

# Voir le contenu d'un volume
docker run --rm -v timemanager_backend_logs:/logs alpine ls -lh /logs
```

---

## Commandes Essentielles

Pour les commandes détaillées, consultez [DOCKER-COMMANDS.md](./DOCKER-COMMANDS.md).