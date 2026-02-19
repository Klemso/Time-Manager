# 🧪 Tests de Résilience et Persistance

## 📋 Vue d'Ensemble

Les tests de résilience vérifient que l'infrastructure Docker maintient la persistance des données (logs, base de données) même après des arrêts, des crashes ou des redémarrages. Ces tests sont essentiels pour garantir la fiabilité de l'application en production.

## 🎯 Objectifs des Tests

1. **Persistance des logs** : Les fichiers de logs doivent survivre aux redémarrages
2. **Récupération après crash** : L'application doit se remettre d'un arrêt brutal
3. **Intégrité des volumes** : Les volumes Docker doivent être correctement configurés
4. **Résilience des services** : Tous les services doivent redémarrer correctement

## 🚀 Utilisation

### Linux / macOS / Git Bash

```bash
# Environnement de développement
bash scripts/tests/test-resilience.sh

# Environnement de production
bash scripts/tests/test-resilience.sh prod
```

### Windows PowerShell

```powershell
# Environnement de développement
.\scripts\tests\test-resilience.ps1

# Environnement de production
.\scripts\tests\test-resilience.ps1 -Environment prod
```

## 🧪 Scénarios de Test

### Test 1 : Persistance après Arrêt Normal

**Description :** Vérifie que les logs persistent après un arrêt propre via `docker-compose down`.

**Étapes :**
1. Démarrage des conteneurs
2. Génération de logs (requêtes HTTP)
3. Arrêt propre des conteneurs (`docker-compose down`)
4. Redémarrage des conteneurs
5. Vérification de la présence des logs précédents

**Commande manuelle :**
```bash
# 1. Démarrer
docker-compose up -d

# 2. Générer des logs
curl http://localhost/api/health/

# 3. Voir les logs
docker-compose exec backend ls -lh /app/logs/

# 4. Arrêter proprement
docker-compose down

# 5. Redémarrer
docker-compose up -d

# 6. Vérifier que les logs existent toujours
docker-compose exec backend cat /app/logs/django.log
```

**Résultat attendu :**
- ✅ Les logs précédents sont toujours présents
- ✅ Le fichier `django.log` contient l'historique complet
- ✅ Les volumes Docker sont préservés

### Test 2 : Persistance après Crash

**Description :** Vérifie que les logs persistent après un arrêt brutal (kill).

**Étapes :**
1. Démarrage des conteneurs
2. Génération de logs
3. Arrêt brutal du backend (`docker kill`)
4. Redémarrage du service
5. Vérification de l'intégrité des logs

**Commande manuelle :**
```bash
# 1. Démarrer
docker-compose up -d

# 2. Générer des logs
curl http://localhost/api/health/

# 3. Tuer brutalement le conteneur
docker-compose kill backend

# 4. Redémarrer
docker-compose up -d backend

# 5. Vérifier les logs
docker-compose exec backend cat /app/logs/django.log
```

**Résultat attendu :**
- ✅ Les logs sont intacts malgré le crash
- ✅ Le service backend redémarre correctement
- ✅ Aucune perte de données

### Test 3 : Vérification des Volumes

**Description :** Vérifie que les volumes Docker sont correctement configurés et contiennent des données.

**Commandes manuelles :**
```bash
# Lister tous les volumes de logs
docker volume ls | grep logs

# Inspecter un volume spécifique
docker volume inspect timemanager_backend_logs

# Voir le contenu d'un volume
docker run --rm -v timemanager_backend_logs:/data alpine ls -lh /data
```

**Résultat attendu :**
- ✅ Les volumes `backend_logs` et `nginx_logs` existent
- ✅ Les volumes contiennent des fichiers de logs
- ✅ Les permissions sont correctes

### Test 4 : Récupération Complète du Système

**Description :** Teste la récupération complète après un arrêt de tous les services.

**Étapes :**
1. Arrêt de tous les conteneurs
2. Suppression des conteneurs (mais pas des volumes)
3. Redémarrage complet
4. Vérification de l'intégrité

**Commande manuelle :**
```bash
# 1. Arrêter et supprimer les conteneurs
docker-compose down

# 2. Vérifier que les volumes existent toujours
docker volume ls | grep timemanager

# 3. Redémarrer complètement
docker-compose up -d

# 4. Attendre que les services soient prêts
sleep 10

# 5. Vérifier les logs
docker-compose exec backend cat /app/logs/django.log
docker-compose exec proxy cat /var/log/nginx/access.log
```

**Résultat attendu :**
- ✅ Tous les services redémarrent correctement
- ✅ Les logs historiques sont préservés
- ✅ L'application est fonctionnelle

## 📊 Résultats Attendus

### ✅ Tests Réussis

Si tous les tests passent, vous devriez voir :

```
✅ Test 1: Persistance après arrêt normal       RÉUSSI
✅ Test 2: Persistance après crash              RÉUSSI
✅ Test 3: Vérification des volumes             RÉUSSI
✅ Test 4: Récupération complète                RÉUSSI

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
🎉 TOUS LES TESTS DE RÉSILIENCE ONT RÉUSSI
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
```

### ❌ Tests Échoués

Si des tests échouent, le script affichera :

```
❌ Test 1: Persistance après arrêt normal       ÉCHOUÉ
   └─ Les logs n'ont pas été préservés après docker-compose down

❌ CERTAINS TESTS ONT ÉCHOUÉ
   Vérifiez la configuration des volumes Docker
```

## 🔍 Vérifications Détaillées

### Vérifier les Logs Backend

```bash
# Afficher les logs Django
docker-compose exec backend cat /app/logs/django.log

# Afficher les logs d'erreur
docker-compose exec backend cat /app/logs/error.log

# Lister tous les fichiers de logs
docker-compose exec backend ls -lah /app/logs/
```

### Vérifier les Logs Nginx

```bash
# Logs d'accès
docker-compose exec proxy cat /var/log/nginx/access.log

# Logs d'erreur
docker-compose exec proxy cat /var/log/nginx/error.log

# Lister les fichiers
docker-compose exec proxy ls -lah /var/log/nginx/
```

### Vérifier les Volumes Docker

```bash
# Lister tous les volumes du projet
docker volume ls | grep timemanager

# Inspecter le volume backend_logs
docker volume inspect timemanager_backend_logs

# Voir le contenu
docker run --rm -v timemanager_backend_logs:/logs alpine ls -lah /logs

# Afficher un fichier depuis le volume
docker run --rm -v timemanager_backend_logs:/logs alpine cat /logs/django.log
```

### Vérifier l'État des Conteneurs

```bash
# État de tous les conteneurs
docker-compose ps

# Logs en temps réel
docker-compose logs -f backend

# Logs des 100 dernières lignes
docker-compose logs --tail=100 backend
```

## 🐛 Dépannage

### Les logs ne persistent pas

**Problème :** Les logs disparaissent après `docker-compose down`

**Solution :**
1. Vérifier la configuration des volumes dans `docker-compose.yml` :
   ```yaml
   volumes:
     - backend_logs:/app/logs
   ```
2. Vérifier que le volume est déclaré :
   ```yaml
   volumes:
     backend_logs:
   ```
3. Ne jamais utiliser `docker-compose down -v` (supprime les volumes)

### Les volumes n'existent pas

**Problème :** `docker volume ls` ne montre aucun volume

**Solution :**
```bash
# Créer manuellement les volumes
docker volume create timemanager_backend_logs
docker volume create timemanager_nginx_logs

# Redémarrer les services
docker-compose up -d
```

### Permission denied dans les logs

**Problème :** Erreur d'écriture dans `/app/logs/`

**Solution :**
```bash
# Vérifier les permissions
docker-compose exec backend ls -la /app/logs/

# Corriger les permissions si nécessaire
docker-compose exec backend chmod 755 /app/logs
docker-compose exec backend chown -R 1000:1000 /app/logs
```

### Le backend ne démarre pas après un crash

**Problème :** Le conteneur backend reste en état "Restarting"

**Solution :**
```bash
# Voir les logs d'erreur
docker-compose logs backend

# Redémarrer proprement
docker-compose down
docker-compose up -d

# Vérifier la santé du conteneur
docker-compose ps
docker inspect <container_id> | grep Health
```

## 📈 Tests de Performance

### Test de Charge des Logs

```bash
# Générer 1000 requêtes pour tester la performance d'écriture
for i in {1..1000}; do
  curl -s http://localhost/api/health/ > /dev/null
done

# Vérifier la taille des logs
docker-compose exec backend du -sh /app/logs/

# Vérifier que l'écriture n'a pas ralenti
time curl http://localhost/api/health/
```

### Test de Rotation des Logs

```bash
# Générer beaucoup de logs
for i in {1..10000}; do
  curl -s http://localhost/api/health/ > /dev/null
done

# Vérifier la rotation (si configurée)
docker-compose exec backend ls -lh /app/logs/

# Devrait montrer django.log, django.log.1, etc.
```

## 💡 Bonnes Pratiques

1. **Exécuter les tests régulièrement :**
   - Avant chaque déploiement en production
   - Après modification de docker-compose.yml
   - Hebdomadairement en environnement de production

2. **Surveiller les volumes :**
   - Vérifier l'espace disque des volumes
   - Configurer la rotation des logs
   - Archiver les logs anciens

3. **Documentation des incidents :**
   - Noter les résultats des tests
   - Documenter les échecs et leurs résolutions
   - Maintenir un historique des tests

4. **Automatisation :**
   - Intégrer les tests dans CI/CD
   - Créer des alertes pour les échecs
   - Surveiller les métriques de résilience

## 🔗 Ressources Complémentaires

- [GUIDE-SCRIPTS.md](GUIDE-SCRIPTS.md) - Guide complet des scripts
- [docs/docker_doc/](../docker_doc/) - Documentation Docker
- [docker-compose.yml](../../docker-compose.yml) - Configuration Docker Dev
- [docker-compose.prod.yml](../../docker-compose.prod.yml) - Configuration Docker Prod

## 📞 Support

Si les tests échouent de manière persistante :
1. Vérifier les logs complets : `docker-compose logs`
2. Vérifier la configuration Docker : `docker-compose config`
3. Consulter la documentation Docker officielle
4. Contacter l'équipe DevOps

---

**Dernière mise à jour :** 9 janvier 2026  
**Mainteneur :** Time Manager DevOps Team
