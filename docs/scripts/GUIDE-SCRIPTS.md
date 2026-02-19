# 📁 Guide Complet des Scripts

## 📂 Structure des Scripts

```
scripts/
├── backup/                  # Scripts de sauvegarde et restauration
│   ├── backup.sh           # Création de backups de la base de données
│   └── restore.sh          # Restauration depuis un backup
│
├── seed/                    # Scripts de population de données
│   └── seed-database.sh    # Seeding de la base de données (Dev/Prod)
│
└── tests/                   # Scripts de tests et validation
    ├── test-resilience.sh  # Tests de résilience (Linux/Mac/Git Bash)
    └── test-resilience.ps1 # Tests de résilience (Windows PowerShell)
```

## 🔧 Scripts Disponibles

### 1. Sauvegarde et Restauration (backup/)

#### backup.sh - Création de Backups

**Description :** Crée une sauvegarde complète de la base de données de production.

**Utilisation :**
```bash
bash scripts/backup/backup.sh
```

**Résultat :**
- Crée un fichier dans `backups/prod_db_backup_YYYY-MM-DD_HH-MM-SS.sql`
- Le backup contient toutes les données de la base PostgreSQL
- Le fichier est compressé et horodaté automatiquement

**Prérequis :**
- Docker Compose en cours d'exécution
- Conteneur de base de données accessible

**Exemple :**
```bash
$ bash scripts/backup/backup.sh
✅ Backup créé : backups/prod_db_backup_2025-01-09_14-30-00.sql
```

**📚 Documentation détaillée :** Voir [docs/backup_restore/BACKUP.md](../backup_restore/BACKUP.md) pour un guide complet incluant l'automatisation des backups et les bonnes pratiques.

#### restore.sh - Restauration de la Base

**Description :** Restaure la base de données depuis un fichier de backup.

**Utilisation :**
```bash
# Restaurer depuis un backup spécifique
bash scripts/backup/restore.sh backups/prod_db_backup_2025-01-09_14-30-00.sql

# Lister les backups disponibles
bash scripts/backup/restore.sh
```

**⚠️ ATTENTION :** Cette opération écrase toutes les données existantes !

**Prérequis :**
- Docker Compose en cours d'exécution
- Fichier de backup valide

**Options :**

**📚 Documentation détaillée :** Voir [docs/backup_restore/BACKUP.md](../backup_restore/BACKUP.md) pour les procédures complètes de restauration, les précautions à prendre et les rapports de tests.
- Sans argument : affiche la liste des backups disponibles
- Avec fichier : restaure la base depuis ce backup

### 2. Population de Données (seed/)

#### seed-database.sh - Seeding de la Base

**Description :** Peuple la base de données avec des données de test ou de production, incluant utilisateurs, équipes et historique de pointages.

**Utilisation :**
```bash
# Données de développement (26 personnages fictifs + 6 mois d'historique)
bash scripts/seed/seed-database.sh dev

# Données de production (19 utilisateurs professionnels + 6 mois d'historique)
bash scripts/seed/seed-database.sh prod

# Générer seulement l'historique (pour utilisateurs existants)
bash scripts/seed/seed-database.sh clock

# Vérifier l'état de la base
bash scripts/seed/seed-database.sh status

# Réinitialiser la base (⚠️ supprime tout)
bash scripts/seed/seed-database.sh reset
```

**Modes disponibles :**

| Commande | Description | Utilisateurs créés |
|----------|-------------|-------------------|
| `dev` | Données fictives (Marvel, Harry Potter, Star Wars...) | 26 (1 admin + 5 managers + 20 employés) |
| `prod` | Structure d'entreprise professionnelle | 19 (1 admin + 3 managers + 15 employés) |
| `clock` | Génère 6 mois de pointages pour utilisateurs existants | N/A |
| `status` | Affiche statistiques et liste des utilisateurs | N/A |
| `reset` | Efface toutes les données ⚠️ | N/A |

**Données générées :**
- **Utilisateurs** avec rôles (admin, manager, employee)
- **Équipes** thématiques (dev) ou métiers (prod)
- **Appartenances** aux équipes (team memberships)
- **Pointages** : 6 mois d'historique avec profils comportementaux variés
  - WORKAHOLIC : Heures supplémentaires, week-ends
  - LATE : Retards fréquents
  - FORGETFUL : Oublis de pointage (anomalies)
  - PERFECT : Horaires réguliers

**Identifiants (dev) :**
- Admin : `dev-admin` / `dev123`
- Managers : `manager123`
- Employés : `user123`

**Identifiants (prod) :**
- ⚠️ Changez immédiatement les mots de passe par défaut !

**📚 Documentation complète :** 
- Guide détaillé : [docs/seeding/GUIDE-SEEDING.md](../seeding/GUIDE-SEEDING.md)
- Identifiants dev : [docs/seeding/DEV_DATA_CREDENTIALS.md](../seeding/DEV_DATA_CREDENTIALS.md)

### 3. Tests de Résilience (tests/)

#### test-resilience.sh / .ps1 - Tests Docker

**Description :** Vérifie la persistance des logs et la résilience de l'infrastructure Docker après arrêts, crashes et redémarrages.

**Utilisation rapide :**
```bash
# Linux/Mac - Dev
bash scripts/tests/test-resilience.sh

# Linux/Mac - Prod
bash scripts/tests/test-resilience.sh prod

# Windows PowerShell
.\scripts\tests\test-resilience.ps1 -Environment prod
```

**📚 Documentation complète :** Voir [TESTS-RESILIENCE.md](TESTS-RESILIENCE.md) pour tous les scénarios de test détaillés, les commandes manuelles, le dépannage et les tests de performance.

## 🚀 Utilisation Rapide

### Workflow Typique de Développement

```bash
# 1. Démarrer l'environnement
docker-compose up -d

# 2. Peupler la base avec des données de test
bash scripts/seed/seed-database.sh dev

# 3. Tester la résilience
bash scripts/tests/test-resilience.sh

# 4. Créer un backup avant des modifications importantes
bash scripts/backup/backup.sh
```

### Workflow de Production

```bash
# 1. Créer un backup avant toute modification
bash scripts/backup/backup.sh

# 2. Démarrer l'environnement de production
docker-compose -f docker-compose.prod.yml up -d

# 3. Peupler avec des données professionnelles (première installation)
bash scripts/seed/seed-database.sh prod

# 4. Tester la résilience en production
bash scripts/tests/test-resilience.sh prod

# 5. En cas de problème, restaurer depuis le backup
bash scripts/backup/restore.sh backups/prod_db_backup_YYYY-MM-DD_HH-MM-SS.sql
```

### Restauration après Incident

```bash
# 1. Lister les backups disponibles
bash scripts/backup/restore.sh

# 2. Choisir le backup le plus récent
bash scripts/backup/restore.sh backups/prod_db_backup_2025-01-09_14-30-00.sql

# 3. Vérifier l'état de la base
bash scripts/seed/seed-database.sh status

# 4. Redémarrer les services
docker-compose restart
```

## 📚 Documentation Complémentaire

| Sujet | Fichier |
|-------|---------|
| Tests de résilience | [TESTS-RESILIENCE.md](TESTS-RESILIENCE.md) |
| Seeding de la base | [docs/seeding/GUIDE-SEEDING.md](../seeding/GUIDE-SEEDING.md) |
| Identifiants dev | [docs/seeding/DEV_DATA_CREDENTIALS.md](../seeding/DEV_DATA_CREDENTIALS.md) |
| Backup/Restore détaillé | [docs/backup_restore/BACKUP.md](../backup_restore/BACKUP.md) |
| Rapports de tests backup | [docs/backup_restore/TEST-BACKUP-RESTORE-REPORT.md](../backup_restore/TEST-BACKUP-RESTORE-REPORT.md) |
| Docker | [docs/docker_doc/](../docker_doc/) |

## 💡 Bonnes Pratiques

1. **Toujours créer un backup avant :**
   - Restauration d'un backup
   - Modification de la structure de la base
   - Mise à jour majeure de production

2. **Utiliser l'environnement approprié :**
   - `dev` pour le développement et les tests
   - `prod` pour la production

3. **Tester la résilience régulièrement :**
   - Avant chaque déploiement
   - Après des modifications d'infrastructure
   - Périodiquement en production

4. **Garder plusieurs backups :**
   - Conserver au moins les 7 derniers backups
   - Archiver les backups importants (fin de mois, avant migration)

## 🐛 Dépannage

### Le script ne démarre pas

```bash
# Vérifier les permissions
chmod +x scripts/backup/*.sh
chmod +x scripts/seed/*.sh
chmod +x scripts/tests/*.sh
```

### Docker n'est pas disponible

```bash
# Vérifier que Docker est lancé
docker ps

# Démarrer Docker Compose
docker-compose up -d
```

### Le backup échoue

```bash
# Vérifier que le conteneur de base de données est actif
docker-compose ps

# Vérifier les logs
docker-compose logs db
```

### La restauration échoue

```bash
# Vérifier que le fichier de backup existe
ls -lh backups/

# Vérifier le format du fichier
head -n 5 backups/prod_db_backup_YYYY-MM-DD_HH-MM-SS.sql
```

## 📝 Notes Techniques

- Tous les scripts sont compatibles avec Bash 4.0+
- Les scripts Windows nécessitent PowerShell 5.0+
- Les chemins sont relatifs et fonctionnent depuis la racine du projet
- Les scripts utilisent des couleurs ANSI pour améliorer la lisibilité
- Gestion d'erreurs intégrée avec codes de sortie appropriés

---

**Dernière mise à jour :** 9 janvier 2026  
**Mainteneur :** Time Manager DevOps Team
