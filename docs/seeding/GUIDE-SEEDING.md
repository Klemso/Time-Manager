# 🗃️ Guide Complet du Seeding de la Base de Données

## 📋 Vue d'Ensemble

Le script de seeding (`scripts/seed/seed-database.sh`) automatise le peuplement de la base de données Time Manager avec des données cohérentes et réalistes. Il offre plusieurs modes pour différents environnements et cas d'usage.

**Script :** `scripts/seed/seed-database.sh`

## 🚀 Utilisation Rapide

```bash
# Depuis la racine du projet
bash scripts/seed/seed-database.sh [commande]
```

## 🛠️ Commandes Disponibles

| Commande | Description | Documentation |
|---------|-------------|---------------|
| `dev` | **Données de Développement**<br>Peuple la BDD avec 26 personnages fictifs (Avengers, Harry Potter, etc.) et des profils comportementaux spécifiques. | [📖 Guide Seeding Dev](./DATABASE-SEEDING-DEV.md)<br>[🔑 Identifiants Dev](./DEV-DATA-CREDENTIALS.md) |
| `prod` | **Données de Production**<br>Peuple la BDD avec une structure d'entreprise réaliste (19 utilisateurs, 3 équipes). | [📖 Guide Seeding Prod](./DATABASE-SEEDING-PROD.md) |
| `clock` | **Génération d'Historique**<br>Génère 6 mois d'entrées de pointage (arrivée/départ) pour les utilisateurs *existants*, basés sur leurs profils. | - |
| `status` | **État des Lieux**<br>Affiche le nombre actuel d'Utilisateurs, d'Équipes et de Pointages. | - |
| `reset` | **⚠️ Effacer la Base**<br>Réinitialise complètement la base de données (Mode Docker uniquement). | - |

## ⚙️ Fonctionnement

Le script détecte automatiquement s'il s'exécute à l'intérieur d'un conteneur Docker ou sur la machine hôte.
- **Mode Docker** : Exécute les commandes via `docker-compose exec`.
- **Mode Local** : Exécute les commandes via l'environnement Python local (si configuré).

## 🧩 Profils et Comportements

La génération des pointages utilise des "Profils Psychologiques" pour créer des données réalistes pour les graphiques et KPI :

- **WORKAHOLIC** (Bourreau de travail) : Arrivée tôt, départ tardif, travail possible le week-end.
- **LATE** (Retardataire) : Arrivées fréquemment en retard.
- **FORGETFUL** (Tête en l'air) : Oublie occasionnellement de pointer la sortie (crée des anomalies).
- **PERFECT** (Parfait) : Horaires standards, comportement constant.

### 1. `dev` - Données de Développement

**Description :** Peuple la base avec 26 personnages fictifs issus de l'univers Marvel, Harry Potter, Star Wars, Game of Thrones et des légendes tech.

**Utilisation :**
```bash
bash scripts/seed/seed-database.sh dev
```

**Données créées :**
- **26 utilisateurs** fictifs avec personnalités variées
- **5 équipes thématiques** (Avengers, Hogwarts, Jedi Council, etc.)
- **1 administrateur** (Nick Fury - `dev-admin`)
- **6 mois d'historique** de pointages automatiquement générés

**Caractéristiques :**
- Emails en `@dev-timemanager.local`
- Mots de passe simples pour le dev :
  - Admin : `dev123`
  - Managers : `manager123`
  - Employés : `user123`
- Profils comportementaux variés (voir section Profils)

**Documentation associée :** [DEV_DATA_CREDENTIALS.md](DEV_DATA_CREDENTIALS.md)

### 2. `prod` - Données de Production

**Description :** Peuple la base avec une structure d'entreprise professionnelle et réaliste.

**Utilisation :**
```bash
bash scripts/seed/seed-database.sh prod
```

**Données créées :**
- **19 utilisateurs** avec noms professionnels
- **3 équipes métiers** (Finance, Engineering, Operations)
- **1 administrateur système**
- **6 mois d'historique** de pointages standards (9h-18h)

**Caractéristiques :**
- Emails en `@yourcompany.com` (à modifier)
- Mots de passe sécurisés par défaut :
  - Admin : `CHANGE_THIS_PASSWORD_IMMEDIATELY`
  - Managers : `SecureManager2024!`
  - Employés : `SecureEmployee2024!`
- Horaires de travail standards et professionnels

**⚠️ IMPORTANT :** Changez immédiatement les mots de passe après le premier déploiement en production !

### 3. `clock` - Génération d'Historique

**Description :** Génère 6 mois d'entrées de pointage (clock entries) pour les utilisateurs existants.

**Utilisation :**
```bash
bash scripts/seed/seed-database.sh clock
```

**Prérequis :**
- Des utilisateurs doivent déjà exister dans la base
- Les utilisateurs doivent avoir des profils comportementaux définis

**Données créées :**
- Entrées de pointage (arrivée/départ) pour les 6 derniers mois
- Données cohérentes avec les profils utilisateurs
- Variations réalistes (retards, oublis, week-ends travaillés selon profil)

**Cas d'usage :**
- Régénérer l'historique après modification des profils
- Ajouter des données de pointage après un import d'utilisateurs
- Tester l'application avec des données historiques

### 4. `status` - État de la Base

**Description :** Affiche un résumé complet de l'état actuel de la base de données.

**Utilisation :**
```bash
bash scripts/seed/seed-database.sh status
```

**Informations affichées :**
- Nombre total d'utilisateurs
- Répartition par rôle (superusers, managers, employés)
- Nombre d'équipes
- Nombre d'appartenances à des équipes
- Nombre d'entrées de pointage
- Liste détaillée de tous les utilisateurs

**Exemple de sortie :**
```
Current Database Status:
==========================
Users: 26
   - Superusers: 1
   - Managers: 5
   - Employees: 20
Teams: 5
Team Memberships: 25
Clock Entries: 3120

Users Overview:
  SUPERUSER  | Nick Fury            | admin@dev-timemanager.local
  MANAGER    | Tony Stark           | tony@avengers.local
  EMPLOYEE   | Steve Rogers         | cap@avengers.local
  ...
```

### 5. `reset` - Réinitialisation Complète

**Description :** Efface toutes les données de la base de données.

**Utilisation :**
```bash
bash scripts/seed/seed-database.sh reset
```

**⚠️ ATTENTION :** Cette commande supprime TOUTES les données de manière irréversible !

**Actions effectuées :**
1. Suppression de toutes les entrées de pointage
2. Suppression de toutes les appartenances aux équipes
3. Suppression de toutes les équipes
4. Suppression de tous les utilisateurs
5. Affichage de l'état final (vide)

**Cas d'usage :**
- Nettoyer la base avant un nouveau seeding
- Réinitialiser l'environnement de développement
- Préparer des tests automatisés

**Recommandation :** Créez un backup avant de réinitialiser :
```bash
bash scripts/backup/backup.sh
bash scripts/seed/seed-database.sh reset
```

## 🧩 Profils Comportementaux

Le script utilise des profils psychologiques pour générer des données de pointage réalistes et variées. Ces profils permettent de tester différents scénarios et KPI.

### WORKAHOLIC (Bourreau de travail)

**Comportement :**
- Arrive tôt (7h30-8h30)
- Part tard (19h-21h)
- Peut travailler le week-end
- Amplitude horaire élevée (10-13h/jour)

**Utilisateurs exemples (dev) :**
- Tony Stark (Avengers)
- Anakin Skywalker (Jedi Council)

**Usage :** Tester les alertes de burnout, graphiques d'heures supplémentaires

### LATE (Retardataire)

**Comportement :**
- Arrive régulièrement en retard (9h15-10h00)
- Part dans les horaires normaux
- Retards fréquents mais prévisibles

**Utilisateurs exemples (dev) :**
- Ron Weasley (Hogwarts)
- Draco Malfoy (Hogwarts)

**Usage :** Tester les indicateurs de ponctualité, graphiques de retard

### FORGETFUL (Tête en l'air)

**Comportement :**
- Oublie occasionnellement de pointer la sortie
- Crée des "clock-in" sans "clock-out" correspondant
- Génère des anomalies dans les données

**Utilisateurs exemples (dev) :**
- Bruce Banner (Avengers)
- Neville Longbottom (Hogwarts)
- Jar-Jar Binks (Jedi Council)

**Usage :** Tester la détection d'anomalies, validation des données, alertes

### PERFECT (Parfait)

**Comportement :**
- Arrive à l'heure (8h55-9h05)
- Part à l'heure (17h55-18h05)
- Très peu de variations
- Baseline pour les statistiques

**Utilisateurs exemples (dev) :**
- Steve Rogers (Avengers)
- Hermione Granger (Hogwarts)
- Master Yoda (Jedi Council)

**Usage :** Référence pour les comparaisons, tests de normalité

### NIGHT_SHIFT (Travailleur de nuit)

**Comportement :**
- Horaires décalés (20h-4h ou similaire)
- Rythme inversé
- Peut chevaucher deux jours calendaires

**Utilisateurs exemples (dev) :**
- Bruce Wayne (Wayne Enterprises)

**Usage :** Tester la gestion des horaires nocturnes, calcul multi-jours

### CHAOTIC (Chaotique)

**Comportement :**
- Horaires imprévisibles
- Mélange de tous les patterns
- Variations extrêmes

**Utilisateurs exemples (dev) :**
- Selina Kyle (Wayne Enterprises)

**Usage :** Tester la robustesse face à des données erratiques

## ⚙️ Fonctionnement Technique

### Détection du Mode d'Exécution

Le script détecte automatiquement son environnement d'exécution :

**Mode Docker (par défaut) :**
- Détecté si `docker-compose ps` montre des conteneurs actifs
- Exécute les commandes via `docker-compose exec -T backend`
- Utilise la base PostgreSQL du conteneur

**Mode Local :**
- Détecté si `USE_SQLITE=true` dans `.env`
- Exécute les commandes directement via Python
- Utilise SQLite ou PostgreSQL local

### Structure des Données

#### Environnement Dev

**Équipes créées :**
1. **Avengers Initiative** (R&D) - 5 membres
2. **Hogwarts School** (Legacy Code) - 5 membres
3. **Jedi Council** (Ops) - 5 membres
4. **The Fellowship** (QA) - 5 membres
5. **Wayne Enterprises** (Finance) - 5 membres

**Total :** 26 utilisateurs (1 admin + 5 managers + 20 employés)

#### Environnement Prod

**Équipes créées :**
1. **Finance & Accounting** - 6 membres (1 manager + 5 employés)
2. **Engineering & Development** - 6 membres (1 manager + 5 employés)
3. **Operations & Support** - 7 membres (1 manager + 6 employés)

**Total :** 19 utilisateurs (1 admin + 3 managers + 15 employés)

### Génération de l'Historique

Le script génère automatiquement 6 mois de données de pointage :

**Paramètres :**
- Période : 6 mois avant la date d'exécution
- Fréquence : Tous les jours ouvrés (lun-ven) + variations selon profil
- Données : Paires clock-in / clock-out avec timestamps réalistes

**Algorithme :**
1. Pour chaque jour de la période
2. Déterminer si l'utilisateur travaille (selon profil)
3. Générer heure d'arrivée (avec variation selon profil)
4. Générer heure de départ (avec variation selon profil)
5. Appliquer anomalies si profil FORGETFUL
6. Créer les entrées en base de données

## 📚 Workflows Recommandés

### Développement Initial

```bash
# 1. Démarrer l'environnement
docker-compose up -d

# 2. Peupler avec des données de test
bash scripts/seed/seed-database.sh dev

# 3. Vérifier l'état
bash scripts/seed/seed-database.sh status

# 4. Tester l'application avec les identifiants du DEV_DATA_CREDENTIALS.md
```

### Tests Automatisés

```bash
# 1. Nettoyer la base
bash scripts/seed/seed-database.sh reset

# 2. Charger les données de test
bash scripts/seed/seed-database.sh dev

# 3. Exécuter les tests
pytest

# 4. Nettoyer après les tests
bash scripts/seed/seed-database.sh reset
```

### Régénération de l'Historique

```bash
# Situation : Vous avez modifié les profils comportementaux

# 1. Supprimer seulement les pointages (manuellement via Django shell)
docker-compose exec backend python manage.py shell
>>> from time_clock.models import ClockEntry
>>> ClockEntry.objects.all().delete()
>>> exit()

# 2. Régénérer l'historique
bash scripts/seed/seed-database.sh clock

# 3. Vérifier
bash scripts/seed/seed-database.sh status
```

### Première Installation en Production

```bash
# 1. Créer un backup de sécurité (même si vide)
bash scripts/backup/backup.sh

# 2. Charger les données de production
bash scripts/seed/seed-database.sh prod

# 3. Vérifier
bash scripts/seed/seed-database.sh status

# 4. IMPORTANT : Changer tous les mots de passe !
# Se connecter et modifier via l'interface admin

# 5. Créer un nouveau backup avec les vrais mots de passe
bash scripts/backup/backup.sh
```

### Migration Dev → Prod

```bash
# Ne JAMAIS utiliser les données dev en prod !
# Les données dev contiennent des mots de passe faibles

# À la place :
# 1. Utiliser le seeding prod
bash scripts/seed/seed-database.sh prod

# 2. Ou importer vos propres données
# 3. Ou créer manuellement via l'admin
```

## 🐛 Dépannage

### Le script ne trouve pas Docker

**Problème :**
```
❌ Docker containers are not running!
```

**Solution :**
```bash
# Vérifier que Docker est lancé
docker ps

# Démarrer les conteneurs
docker-compose up -d

# Attendre que tout soit prêt
sleep 10

# Réessayer
bash scripts/seed/seed-database.sh dev
```

### Erreur de permission

**Problème :**
```
Permission denied: ./scripts/seed/seed-database.sh
```

**Solution :**
```bash
# Rendre le script exécutable
chmod +x scripts/seed/seed-database.sh

# Réessayer
bash scripts/seed/seed-database.sh dev
```

### La base n'est pas vide

**Problème :** Le seeding échoue car des données existent déjà

**Solution :**
```bash
# Option 1 : Reset complet (supprime tout)
bash scripts/seed/seed-database.sh reset
bash scripts/seed/seed-database.sh dev

# Option 2 : Backup puis reset (recommandé)
bash scripts/backup/backup.sh
bash scripts/seed/seed-database.sh reset
bash scripts/seed/seed-database.sh dev
```

### Les pointages ne sont pas générés

**Problème :** Seeding réussi mais pas d'entrées de pointage

**Solution :**
```bash
# Générer manuellement l'historique
bash scripts/seed/seed-database.sh clock

# Vérifier
bash scripts/seed/seed-database.sh status
```

### Mode local ne fonctionne pas

**Problème :** Le script essaie d'utiliser Docker alors que vous voulez du local

**Solution :**
```bash
# Ajouter dans .env
echo "USE_SQLITE=true" >> .env

# Réessayer
bash scripts/seed/seed-database.sh dev
```

## 💡 Bonnes Pratiques

1. **Toujours vérifier l'état avant de seeder :**
   ```bash
   bash scripts/seed/seed-database.sh status
   ```

2. **Créer un backup avant reset en production :**
   ```bash
   bash scripts/backup/backup.sh
   bash scripts/seed/seed-database.sh reset
   ```

3. **Utiliser `dev` pour le développement, `prod` pour la production :**
   - Ne jamais utiliser les données dev en production
   - Ne jamais utiliser les données prod en développement local

4. **Changer les mots de passe en production :**
   - Les mots de passe par défaut du mode `prod` doivent être changés
   - Utiliser des mots de passe forts et uniques

5. **Documenter vos données personnalisées :**
   - Si vous modifiez le script pour ajouter vos propres utilisateurs
   - Documentez-les dans un fichier séparé (ex: `CUSTOM_CREDENTIALS.md`)

6. **Tester avec différents profils :**
   - Utilisez les différents profils comportementaux pour valider vos KPI
   - Vérifiez que l'application gère bien les anomalies (FORGETFUL)

## 🔗 Documentation Complémentaire

- **Identifiants de développement :** [DEV_DATA_CREDENTIALS.md](DEV_DATA_CREDENTIALS.md)
- **Guide des scripts :** [docs/scripts/GUIDE-SCRIPTS.md](../scripts/GUIDE-SCRIPTS.md)
- **Backup/Restore :** [docs/backup_restore/BACKUP.md](../backup_restore/BACKUP.md)

---