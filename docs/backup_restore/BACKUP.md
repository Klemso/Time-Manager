# 💾 Backup et Restauration de la Base de Données

Ce guide explique comment sauvegarder et restaurer la base de données de production.

## 📋 Table des Matières

- [Backup de la Base de Données](#backup-de-la-base-de-données)
- [Restauration de la Base de Données](#restauration-de-la-base-de-données)
- [Automatisation des Backups](#automatisation-des-backups)
- [Bonnes Pratiques](#bonnes-pratiques)

---

## 💾 Backup de la Base de Données

### Commande Rapide

```bash
bash backup.sh
# ou depuis n'importe quel dossier
bash scripts/backup/backup.sh
```

**Note :** Le script principal est dans `scripts/backup/backup.sh`, mais un wrapper est disponible à la racine du projet.

### Ce que fait le script

1. Crée un dossier `backups/` s'il n'existe pas
2. Génère un fichier SQL avec un timestamp : `prod_db_backup_YYYY-MM-DD_HH-MM-SS.sql`
3. Utilise `pg_dump` pour exporter toutes les données de la base `timemanager_prod`

### Exemple de sortie

```
✅ Backup de la base de données de production créé avec succès :
   -> backups/prod_db_backup_2025-10-10_14-30-00.sql
```

---

## 🔄 Restauration de la Base de Données

### ⚠️ ATTENTION

**La restauration écrase TOUTES les données actuelles de la base de production !**

Assure-toi d'avoir un backup récent avant de lancer une restauration.

### Commande

```bash
bash restore.sh <chemin_du_fichier_backup>
# ou depuis n'importe quel dossier
bash scripts/backup/restore.sh <chemin_du_fichier_backup>
```

### Exemple

```bash
bash restore.sh backups/prod_db_backup_2025-10-10_14-30-00.sql
```

### Ce que fait le script

1. Demande confirmation (tu dois taper `oui`)
2. Arrête le backend pour éviter les connexions actives
3. Supprime et recrée la base de données `timemanager_prod`
4. Restaure les données depuis le fichier de backup
5. Redémarre le backend

### Lister les backups disponibles

Sans argument, le script `restore.sh` affiche les backups disponibles :

```bash
bash restore.sh
```

Sortie :
```
❌ Erreur : Vous devez spécifier un fichier de backup.

Usage: bash restore.sh <chemin_du_fichier_backup>

Exemple: bash restore.sh backups/prod_db_backup_2025-10-10_14-30-00.sql

Fichiers de backup disponibles :
backups/prod_db_backup_2025-10-10_08-00-00.sql
backups/prod_db_backup_2025-10-10_14-30-00.sql
backups/prod_db_backup_2025-10-10_20-15-00.sql
```

---

## 🤖 Automatisation des Backups

### Option 1 : Cron Job (Linux/Mac)

Ajoute une tâche cron pour faire un backup automatique tous les jours à 2h du matin :

```bash
crontab -e
```

Ajoute cette ligne :

```
0 2 * * * cd /chemin/vers/ton/projet && bash backup.sh >> backups/backup.log 2>&1
```

### Option 2 : Tâche Planifiée (Windows)

Crée un fichier `backup.bat` :

```batch
@echo off
cd C:\Users\alexf\Epitech\Tp_1\T-DEV-700-project-NCE_15
bash backup.sh
```

Puis dans le **Planificateur de tâches Windows** :
1. Créer une tâche de base
2. Déclencheur : Tous les jours à 2h du matin
3. Action : Démarrer un programme → `C:\chemin\vers\backup.bat`

### Option 3 : Script Docker (tous les OS)

Créer un conteneur qui fait des backups périodiques :

```yaml
# Ajouter dans docker-compose.prod.yml
  backup:
    image: postgres:16-alpine
    volumes:
      - ./backups:/backups
    environment:
      PGPASSWORD: postgres
    command: >
      sh -c "while true; do
        pg_dump -h db -U postgres -d timemanager_prod > /backups/backup_$$(date +%Y%m%d_%H%M%S).sql
        sleep 86400
      done"
    depends_on:
      - db
```

---

## ✅ Bonnes Pratiques

### 1. Fréquence et Rétention

- **Développement** : 1 backup/semaine, garder les 4 derniers
- **Production** : 1 backup/jour, garder les 7 derniers + backups avant déploiements
- **Production critique** : Plusieurs backups/jour + stratégie 7 quotidiens / 4 hebdomadaires / 12 mensuels

### 2. Stockage Externe

⚠️ **Important** : Stocke les backups sur un support externe (Cloud, NAS, serveur distant via `rsync`/`scp`)

### 3. Test de Restauration

🧪 **Teste régulièrement tes backups !** Un backup non testé est potentiellement inutilisable. Restaure-le dans un environnement de test et vérifie la cohérence des données.

### 4. Backup Avant Déploiement

**Toujours** faire un backup avant une mise à jour majeure ou une migration :
```bash
bash backup.sh  # Avant déploiement
# En cas de problème : bash restore.sh backups/prod_db_backup_YYYY-MM-DD_HH-MM-SS.sql
```

---

## 🔍 Vérification de l'Intégrité

Vérifier la validité d'un backup :
```bash
ls -lh backups/prod_db_backup_*.sql  # Taille > quelques Ko
grep -c "INSERT INTO" backups/prod_db_backup_*.sql  # Contient des données
```

---

## 📞 Dépannage

### Erreur : "database is being accessed by other users"

**Solution** : Arrête le backend avant la restauration :

```bash
docker compose -f docker-compose.prod.yml stop backend
# Puis lance la restauration
bash restore.sh backups/mon_backup.sql
```

### Erreur : "permission denied"

**Solution** : Assure-toi que les scripts sont exécutables :

```bash
chmod +x backup.sh restore.sh
```

### Le backup est vide ou très petit

**Causes possibles** :
1. La base de données est vide
2. Le conteneur de la DB n'est pas démarré
3. Mauvais nom de base de données

**Vérification** :

```bash
# Vérifier que la DB est accessible
docker compose -f docker-compose.prod.yml exec db psql -U postgres -d timemanager_prod -c "\dt"
```

---

## 📚 Ressources

- [Documentation PostgreSQL - pg_dump](https://www.postgresql.org/docs/current/app-pgdump.html)
- [Documentation PostgreSQL - pg_restore](https://www.postgresql.org/docs/current/app-pgrestore.html)
- [Guide Docker](../docker_doc/DOCKER-GUIDE.md)
