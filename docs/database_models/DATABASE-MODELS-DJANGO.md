# Documentation des Modèles de Base de Données

## Vue d'ensemble
Système de gestion du temps avec 3 applications Django et 4 modèles de base de données pour la gestion des utilisateurs, l'organisation des équipes et le suivi du temps.

## Modèle User (`application user`)

**Étend AbstractUser de Django**

### Champs
- **Clé Primaire**: `id` (UUID)
- **Champs Additionnels**: 
  - `email` (EmailField, unique=True) - Surcharge avec contrainte d'unicité
  - `phone` (CharField, max_length=255, unique=True)
  - `role` (CharField, choix: EMPLOYEE/MANAGER/ADMIN, par défaut: EMPLOYEE)
  - `created_at` (DateTimeField, auto_now_add=True)
  - `updated_at` (DateTimeField, auto_now=True)
- **Champs Hérités**: `first_name`, `last_name`, `is_active`, gestion des mots de passe

### Méthodes
- `__str__()`: Retourne le nom formaté et l'affichage de l'email

### Fonctionnalités
- Authentification compatible JWT
- Contrôle d'accès basé sur les rôles
- Clé primaire UUID pour la sécurité

---

## Modèle ClockEntry (`application time_clock`)

**Suivi du temps pour les événements d'entrée/sortie**

### Champs
- **Clé Primaire**: `id` (UUID)
- `user` (ForeignKey vers User, CASCADE)
- `type` (CharField, choix: IN/OUT)
- `timestamp` (DateTimeField, auto_now_add=False, null=True, blank=True, défaut à maintenant lors de la sauvegarde)
- `note` (CharField, max_length=255, optionnel)

### Méthodes
- `clean()`: Valide les règles métier - empêche les doubles entrées/sorties
- `save(*args, **kwargs)`: Appelle `full_clean()` puis super().save() pour la validation (supporte le paramètre `skip_validation`)
- `__str__()`: Retourne l'utilisateur, le type et l'horodatage formaté

### Options Meta
- `ordering = ['-timestamp']`: Entrées les plus récentes en premier

### Contraintes
- `unique_user_timestamp`: Assure une combinaison unique d'utilisateur et d'horodatage

### Logique Métier
- Impossible de pointer IN si déjà pointé IN
- Impossible de pointer OUT si déjà pointé OUT
- Validation exécutée lors de la sauvegarde

---

## Modèle Team (`application team_manager`)

**Organisation et gestion des équipes**

### Champs
- **Clé Primaire**: `id` (UUID)
- `name` (CharField, max_length=255)
- `description` (TextField)
- `manager` (ForeignKey vers User, PROTECT, related_name='managed_teams')
- `created_at` (DateTimeField, auto_now_add=True)
- `updated_at` (DateTimeField, auto_now=True)

### Méthodes
- `clean()`: Valide que le manager a le rôle MANAGER ou ADMIN et n'est pas déjà référent d'une autre équipe
- `save(*args, **kwargs)`: Appelle `full_clean()` puis super().save() pour la validation
- `__str__()`: Retourne le nom de l'équipe et les détails du manager

### Options Meta
- `ordering = ['name']`: Ordre alphabétique

### Logique Métier
- Le manager doit avoir le rôle MANAGER ou ADMIN
- Un manager ne peut être référent que d'UNE seule équipe à la fois
- Le manager ne peut pas être supprimé (contrainte PROTECT)

---

## Modèle TeamMembership (`application team_manager`)

**Relation plusieurs-à-plusieurs entre Teams et Users**

### Champs
- **Clé Primaire**: `id` (UUID)
- `team` (ForeignKey vers Team, CASCADE, related_name='memberships')
- `user` (ForeignKey vers User, CASCADE, related_name='team_memberships')
- `joined_at` (DateTimeField, auto_now_add=True)

### Méthodes
- `__str__()`: Retourne le nom de l'utilisateur et le nom de l'équipe

### Options Meta
- `unique_together = ['team', 'user']`: Empêche les appartenances en double
- `ordering = ['-joined_at']`: Appartenances les plus récentes en premier

### Logique Métier
- Les utilisateurs ne peuvent pas rejoindre la même équipe plusieurs fois
- Suppression en cascade lorsque l'équipe ou l'utilisateur est supprimé

---

## Relations

### Un-à-Plusieurs
- **User → ClockEntry**: Les utilisateurs peuvent avoir plusieurs entrées d'horloge
- **User → Team** (en tant que manager): Les utilisateurs peuvent gérer plusieurs équipes

### Plusieurs-à-Plusieurs
- **User ↔ Team** (via TeamMembership): Les utilisateurs peuvent être membres de plusieurs équipes

### Contraintes de Clés Étrangères
- **ClockEntry.user**: CASCADE (supprime les entrées lorsque l'utilisateur est supprimé)
- **Team.manager**: PROTECT (empêche la suppression du manager s'il gère des équipes)
- **TeamMembership.team**: CASCADE (supprime les appartenances lorsque l'équipe est supprimée)
- **TeamMembership.user**: CASCADE (supprime les appartenances lorsque l'utilisateur est supprimé)

---

## Méthodes de Validation

### Méthode `clean()`
- **Objectif**: Logique de validation personnalisée avant la sauvegarde
- **User**: Pas de validation personnalisée
- **ClockEntry**: Empêche les états d'horloge en double
- **Team**: Valide le rôle du manager
- **TeamMembership**: Pas de validation personnalisée

### Surcharge de la Méthode `save()`
- **ClockEntry**: Appelle `full_clean()` pour la validation
- **Team**: Appelle `full_clean()` pour la validation
- **User/TeamMembership**: Utilise la sauvegarde Django par défaut

### Contraintes de Base de Données
- **Unique Together**: TeamMembership (team, user)
- **Contraintes Uniques**: 
  - User: email, phone
  - ClockEntry: (user, timestamp)
- **Choix**: Rôle utilisateur (EMPLOYEE/MANAGER/ADMIN), type ClockEntry (IN/OUT)
- **Clés Étrangères**: Toutes avec CASCADE/PROTECT approprié

---

## Interface d'Administration

Tous les modèles enregistrés avec l'administration Django disposant de:
- Affichages de liste avec champs pertinents
- Fonctionnalité de recherche
- Options de filtrage
- Édition en ligne pour les relations
- Champs d'horodatage en lecture seule
