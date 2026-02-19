# 📋 Commandes Docker Essentielles - Aide-mémoire

## 🚀 Démarrage Rapide

### Développement
```bash
# Démarrer tous les services
docker-compose up -d

# Voir les logs en temps réel
docker-compose logs -f

# Arrêter les services (logs préservés)
docker-compose down
```

### Production
```bash
# Démarrer en production
docker-compose -f docker-compose.prod.yml up -d

# Voir les logs
docker-compose -f docker-compose.prod.yml logs -f

# Arrêter
docker-compose -f docker-compose.prod.yml down
```

---

## 🔍 Vérification et Debug

### État des Conteneurs
```bash
# Lister tous les conteneurs
docker-compose ps

# État détaillé d'un conteneur
docker inspect timemanager_backend

# Ressources utilisées
docker stats
```

### Logs

#### Logs Docker (stdout/stderr)
```bash
# Tous les services
docker-compose logs

# Un service spécifique
docker-compose logs backend
docker-compose logs -f backend          # Mode suivi
docker-compose logs --tail=100 backend  # 100 dernières lignes

# Chercher dans les logs
docker-compose logs backend | grep ERROR
```

#### Logs Persistants

**Backend** :
```bash
# Lister les fichiers de logs
docker compose exec backend sh -c "ls -lh /app/logs/"

# Voir un fichier de log
docker compose exec backend sh -c "cat /app/logs/django.log"
docker compose exec backend sh -c "tail -f /app/logs/django.log"      # Mode suivi

# Voir uniquement les erreurs
docker compose exec backend sh -c "cat /app/logs/errors.log"

# Si vous utilisez Git Bash (MSYS) et que les chemins sont transformés en chemins Windows,
# utilisez MSYS_NO_PATHCONV=1 pour désactiver la conversion ou exécutez les commandes via PowerShell/WSL
# Exemple (Git Bash) :
# MSYS_NO_PATHCONV=1 docker compose exec backend ls -lh /app/logs/
```

**Nginx** :
```bash
# Lister les logs nginx
docker compose exec proxy sh -c "ls -lh /var/log/nginx/"

# Voir les logs
docker compose exec proxy sh -c "cat /var/log/nginx/access.log"
docker compose exec proxy sh -c "tail -f /var/log/nginx/access.log"

# Voir les erreurs
docker-compose exec proxy cat /var/log/nginx/error.log
```

### Volumes

```bash
# Lister tous les volumes
docker volume ls

# Lister les volumes de logs
docker volume ls | grep logs

# Inspecter un volume (listez d'abord les volumes pour connaître le nom exact)
docker volume ls | grep logs

# Exemple d'inspection : remplacez <VOLUME_NAME> par le nom exact renvoyé ci-dessus
docker volume inspect <VOLUME_NAME>

# Voir le contenu d'un volume (monter temporairement dans un conteneur alpine)
docker run --rm -v <VOLUME_NAME>:/data alpine ls -lh /data
docker run --rm -v <VOLUME_NAME>:/data alpine cat /data/django.log
```

---

## 🧪 Tests de Persistance

### Test 1 : Persistance après arrêt
```bash
# 1. Démarrer et générer des logs
docker-compose up -d
curl http://localhost/api/health/

# 2. Voir les logs
docker-compose exec backend ls -lh /app/logs/

# 3. Arrêter complètement
docker-compose down

# 4. Redémarrer
docker-compose up -d
sleep 10

# 5. Vérifier que les logs existent toujours
docker-compose exec backend cat /app/logs/django.log
```

### Test 2 : Persistance après crash
```bash
# 1. Tuer brutalement un conteneur
docker-compose kill backend

# 2. Redémarrer
docker-compose up -d backend
sleep 5

# 3. Vérifier les logs
docker-compose exec backend ls -lh /app/logs/
docker-compose exec backend cat /app/logs/django.log
```

### Test 3 : Test automatisé complet
```bash
# Linux/Mac/Git Bash
bash test-resilience.sh

# Windows PowerShell
.\test-resilience.ps1
```

---

## 🔧 Build et Rebuild

### Build Initial
```bash
# Build toutes les images (dev)
docker-compose build

# Build une image spécifique
docker-compose build backend

# Build sans cache (pour forcer un rebuild complet)
docker-compose build --no-cache
```

### Rebuild après Modifications

**Après modification d'un Dockerfile** :
```bash
# Rebuild et redémarrer
docker-compose build backend
docker-compose up -d --no-deps backend
```

**Après modification du code** :
```bash
# En dev, le code est monté en volume, pas besoin de rebuild
# Juste redémarrer
docker-compose restart backend

# En prod, il faut rebuild
docker-compose -f docker-compose.prod.yml build backend
docker-compose -f docker-compose.prod.yml up -d --no-deps backend
```

---

## 🛠️ Accès aux Conteneurs

### Shell Interactif
```bash
# Backend (bash)
docker-compose exec backend bash

# Frontend (sh)
docker-compose exec frontend sh

# Proxy (sh - Alpine)
docker-compose exec proxy sh

# PostgreSQL (sh)
docker-compose exec db sh
```

### Commandes Ponctuelles
```bash
# Exécuter une commande Python
docker-compose exec backend python manage.py migrate
docker-compose exec backend python manage.py createsuperuser
docker-compose exec backend python manage.py shell

# Exécuter une commande dans la DB
docker-compose exec db psql -U postgres -d timemanager_db -c "SELECT * FROM user_user;"
```

---

## 🧹 Nettoyage

### Nettoyage Standard
```bash
# Arrêter les conteneurs (volumes préservés)
docker-compose down

# Supprimer les images non utilisées
docker image prune

# Supprimer les conteneurs arrêtés
docker container prune
```

### Nettoyage Complet (ATTENTION : perte de données)
```bash
# Arrêter et SUPPRIMER les volumes
docker-compose down -v

# ⚠️ ATTENTION : Cela supprime TOUS les logs et données !
```

### Nettoyage Sélectif des Logs

**Pour réinitialiser les logs sans perdre les données** :
```bash
# 1. Arrêter les services
docker-compose down

# 2. Supprimer uniquement les volumes de logs
# LISTEZ d'abord les volumes et adaptez les commandes avec les noms exacts
docker volume ls | grep logs
# puis (exemples) :
docker volume rm t-dev-700-project-nce_15_backend_logs
docker volume rm t-dev-700-project-nce_15_nginx_logs
docker volume rm t-dev-700-project-nce_15_postgres_logs
docker volume rm t-dev-700-project-nce_15_frontend_logs

# 3. Redémarrer (les volumes seront recréés vides)
docker compose up -d
```

---

## 📊 Monitoring

### Ressources en Temps Réel
```bash
# CPU, Mémoire, Réseau, I/O
docker stats

# Pour un conteneur spécifique
docker stats timemanager_backend
```

### Health Checks
```bash
# Health check via API
curl http://localhost/api/health/
curl http://localhost/nginx-health

# Health check via Docker
docker inspect timemanager_backend | grep -A 10 Health
docker inspect timemanager_db | grep -A 10 Health
```

### Taille des Volumes
```bash
# Voir la taille d'un volume
docker system df -v | grep timemanager

# Ou avec PowerShell (Windows)
docker volume inspect timemanager_backend_logs | Select-String "Mountpoint"
```

---

## 🔄 Redémarrage

### Redémarrage Normal
```bash
# Redémarrer tous les services
docker-compose restart

# Redémarrer un service spécifique
docker-compose restart backend
```

### Redémarrage avec Rebuild
```bash
# Recréer les conteneurs (volumes préservés)
docker-compose up -d --force-recreate

# Rebuild + recréer
docker-compose up -d --build --force-recreate
```

---

## 🌐 Réseau

### Inspection du Réseau
```bash
# Lister les réseaux
docker network ls

# Inspecter le réseau
docker network inspect timemanager_network
docker network inspect timemanager_network_prod

# Voir les conteneurs sur un réseau
docker network inspect timemanager_network | grep Name
```

---

## 📦 Migration Dev → Prod

```bash
# 1. Arrêter l'environnement de dev
docker-compose down

# 2. Créer un fichier .env pour la prod avec des valeurs sécurisées
cp .env.example .env
# Éditer .env avec des valeurs de production

# 3. Builder les images de prod
docker-compose -f docker-compose.prod.yml build

# 4. Démarrer la prod
docker-compose -f docker-compose.prod.yml up -d

# 5. Vérifier
docker-compose -f docker-compose.prod.yml ps
docker-compose -f docker-compose.prod.yml logs
```

---

## 🆘 Troubleshooting

### Problème : Conteneur ne démarre pas
```bash
# Voir les logs d'erreur
docker-compose logs backend

# Vérifier la configuration
docker-compose config

# Tester le Dockerfile manuellement
docker build -t test-backend -f backend/Dockerfile.dev backend
```

### Problème : Logs ne persistent pas
```bash
# Vérifier que les volumes existent
docker volume ls | grep logs

# Vérifier que les volumes sont montés
docker-compose exec backend mount | grep logs
docker inspect timemanager_backend | grep -A 20 Mounts

# Vérifier les permissions
docker-compose exec backend ls -la /app/logs/
```

### Problème : Base de données inaccessible
```bash
# Vérifier que la DB est prête
docker-compose exec db pg_isready -U postgres

# Vérifier la connexion depuis le backend
docker-compose exec backend python manage.py dbshell

# Voir les logs de la DB
docker-compose logs db
```

### Problème : Port déjà utilisé
```bash
# Voir quel processus utilise le port 80
# Linux/Mac
sudo lsof -i :80

# Windows
netstat -ano | findstr :80

# Changer le port dans docker-compose.yml
# Remplacer "80:80" par "8080:80"
```

---

## 📝 Commandes Utiles Supplémentaires

### Copier des Fichiers
```bash
# Du conteneur vers l'hôte
docker cp timemanager_backend:/app/logs/django.log ./django.log

# De l'hôte vers le conteneur
docker cp ./config.txt timemanager_backend:/app/config.txt
```

### Exporter/Importer des Volumes
```bash
# Exporter un volume
docker run --rm -v timemanager_backend_logs:/data -v $(pwd):/backup alpine tar czf /backup/logs-backup.tar.gz -C /data .

# Importer dans un nouveau volume
docker volume create timemanager_backend_logs_restore
docker run --rm -v timemanager_backend_logs_restore:/data -v $(pwd):/backup alpine tar xzf /backup/logs-backup.tar.gz -C /data
```

---

## 🎯 Aide-mémoire Rapide

**Les 10 commandes les plus utiles** :

1. `docker-compose up -d` - Démarrer
2. `docker-compose down` - Arrêter
3. `docker-compose ps` - État
4. `docker-compose logs -f` - Logs en temps réel
5. `docker-compose exec backend bash` - Shell backend
6. `docker volume ls | grep logs` - Volumes de logs
7. `docker-compose exec backend ls /app/logs/` - Liste logs backend
8. `docker-compose restart backend` - Redémarrer backend
9. `bash test-resilience.sh` - Tests automatisés
10. `docker stats` - Ressources utilisées

---

## 📚 Documentation

- **Guide complet** : `DOCKER-GUIDE.md`
- **Tests** : `TESTING.md`
- **Évaluation** : `DOCKER-EVALUATION.md`
- **Cette aide-mémoire** : `DOCKER-COMMANDS.md`
