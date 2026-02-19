# Rôles et Permissions - Documentation Complète

## Vue d'ensemble

Ce document présente le système de gestion des rôles et permissions de l'application de gestion du temps. Le système repose sur une architecture à trois niveaux de rôles avec des privilèges progressifs, complétée par un statut de super-utilisateur pour l'administration système.

---

## Architecture des Rôles

### Hiérarchie des Rôles

```
┌─────────────────────────────────────────┐
│          SUPERUSER (Django)             │
│    Accès administratif complet          │
│    - Gestion système                    │
│    - Bypass de toutes les restrictions  │
└─────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────┐
│             ADMIN                       │
│    Accès administratif applicatif       │
│    - Gestion globale                    │
│    - Visualisation étendue              │
└─────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────┐
│            MANAGER                      │
│    Gestion d'équipe                     │
│    - Création/gestion d'équipes         │
│    - Gestion des membres                │
└─────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────┐
│           EMPLOYEE                      │
│    Utilisateur standard                 │
│    - Accès à ses propres données        │
│    - Membre d'une équipe                │
└─────────────────────────────────────────┘
```

---

## Définition des Rôles

### 1. EMPLOYEE (Employé)

**Description** : Rôle par défaut pour tous les nouveaux utilisateurs. Les employés ont un accès limité à leurs propres données et fonctionnalités personnelles.

**Caractéristiques** :
- Rôle par défaut à la création d'un compte
- Peut appartenir à une seule équipe à la fois
- Accès restreint aux données personnelles uniquement
- Ne peut pas gérer d'autres utilisateurs

**Permissions** :
- ✅ Consulter ses propres informations personnelles
- ✅ Modifier ses propres informations (sauf le rôle)
- ✅ Créer des entrées d'horloge (clock in/out) pour soi-même uniquement
- ✅ Consulter ses propres entrées d'horloge
- ✅ Modifier les notes de ses propres entrées
- ✅ Voir son équipe actuelle et ses membres
- ❌ Voir les autres utilisateurs du système
- ❌ Créer ou gérer des équipes
- ❌ Ajouter/retirer des membres d'équipe
- ❌ Changer son propre rôle
- ❌ Supprimer des entrées d'horloge
- ❌ Créer des entrées pour d'autres utilisateurs

---

### 2. MANAGER (Gestionnaire)

**Description** : Responsable de la gestion d'une équipe. Les managers peuvent créer et gérer des équipes, superviser les employés et accéder aux données de leur équipe.

**Caractéristiques** :
- Peut créer et gérer des équipes dont il est le manager référent
- Un manager peut être le manager référent d'une seule équipe à la fois
- Lorsqu'un manager est assigné à une équipe, il en devient automatiquement membre
- Ne peut pas être membre d'une autre équipe en tant que simple employé
- Peut créer d'autres utilisateurs avec les rôles EMPLOYEE ou MANAGER

**Permissions** :

#### Gestion des Utilisateurs
- ✅ Consulter la liste de tous les utilisateurs actifs
- ✅ Créer de nouveaux utilisateurs (EMPLOYEE ou MANAGER)
- ✅ Changer les rôles des utilisateurs (vers EMPLOYEE ou MANAGER)
- ✅ Désactiver/réactiver des comptes utilisateurs
- ✅ Consulter la liste des managers
- ❌ Créer des utilisateurs avec le rôle ADMIN
- ❌ Modifier les super-utilisateurs

#### Gestion des Équipes
- ✅ Créer de nouvelles équipes (devient automatiquement le manager référent)
- ✅ Voir toutes les équipes du système
- ✅ Ajouter/retirer des membres de sa propre équipe
- ✅ Ajouter/retirer des membres des autres équipes
- ✅ Supprimer sa propre équipe (si manager référent)
- ❌ Ajouter des ADMIN ou superusers comme membres d'équipe
- ❌ Ajouter un manager qui est déjà manager référent d'une autre équipe

#### Gestion du Temps
- ✅ Consulter ses propres entrées d'horloge (par défaut)
- ✅ Consulter les entrées d'horloge de tous les membres de sa (ses) équipe(s)
- ✅ Créer des entrées d'horloge pour les membres de son équipe
- ✅ Créer des entrées d'horloge pour soi-même
- ✅ Modifier toutes les entrées d'horloge (timestamp, type, notes)
- ✅ Supprimer n'importe quelle entrée d'horloge
- ✅ Filtrer les entrées par utilisateur (membres de son équipe uniquement)
- ✅ Filtrer les entrées par équipe (ses équipes uniquement)

---

### 3. ADMIN (Administrateur)

**Description** : Rôle administratif avec des privilèges étendus pour la gestion globale de l'application. Les admins ont un accès complet similaire aux managers mais avec des capacités supplémentaires.

**Caractéristiques** :
- Accès complet à toutes les fonctionnalités de gestion
- Ne peut pas être membre d'une équipe (restriction métier)
- Ne peut pas être assigné comme manager référent d'une équipe
- Peut gérer tous les utilisateurs sauf les super-utilisateurs Django

**Permissions** :

#### Gestion des Utilisateurs
- ✅ Toutes les permissions des MANAGER
- ✅ Consulter tous les utilisateurs (actifs et inactifs)
- ✅ Créer des utilisateurs avec les rôles EMPLOYEE, MANAGER ou ADMIN
- ✅ Modifier tous les rôles (EMPLOYEE, MANAGER, ADMIN)
- ✅ Accès aux fonctionnalités d'administration avancées

#### Gestion des Équipes
- ✅ Toutes les permissions des MANAGER
- ✅ Gérer toutes les équipes sans restriction
- ✅ Ajouter/retirer des membres de n'importe quelle équipe
- ✅ Modifier ou supprimer n'importe quelle équipe

#### Gestion du Temps
- ✅ Consulter toutes les entrées d'horloge de tous les utilisateurs
- ✅ Créer des entrées pour n'importe quel utilisateur
- ✅ Modifier toutes les entrées d'horloge sans restriction
- ✅ Supprimer n'importe quelle entrée d'horloge
- ✅ Filtrer par n'importe quel utilisateur ou équipe
- ✅ Accès aux rapports et statistiques globales

---

### 4. SUPERUSER (Super-utilisateur Django)

**Description** : Statut spécial Django pour l'administration système. Ce n'est pas un rôle métier mais un flag technique qui donne un accès complet et inconditionnel.

**Caractéristiques** :
- Statut technique Django (flag `is_superuser = True`)
- Bypass automatique de toutes les restrictions de permissions
- Accès à l'interface d'administration Django
- Ne peut pas être membre d'une équipe (restriction métier)
- Utilisé principalement pour la maintenance système

**Permissions** :
- ✅ **Accès complet sans restriction à toutes les fonctionnalités**
- ✅ Bypass de tous les contrôles de permissions
- ✅ Accès à l'interface d'administration Django (`/admin`)
- ✅ Gestion des utilisateurs, équipes, et données sans limitation
- ✅ Peut créer des utilisateurs avec n'importe quel rôle
- ✅ Peut modifier ou supprimer n'importe quelle donnée
- ✅ Accès aux fonctionnalités de débogage et maintenance

**Note importante** : Le SUPERUSER doit être utilisé avec précaution et uniquement pour les tâches d'administration système. Pour la gestion quotidienne, utiliser le rôle ADMIN.

---

## Matrice des Permissions Détaillées

### 📋 Gestion des Utilisateurs

| Action | EMPLOYEE | MANAGER | ADMIN | SUPERUSER |
|--------|----------|---------|-------|-----------|
| Voir sa propre fiche | ✅ | ✅ | ✅ | ✅ |
| Voir les autres utilisateurs | ❌ | ✅ | ✅ | ✅ |
| Créer un EMPLOYEE | ❌ | ✅ | ✅ | ✅ |
| Créer un MANAGER | ❌ | ✅ | ✅ | ✅ |
| Créer un ADMIN | ❌ | ❌ | ✅ | ✅ |
| Modifier ses propres infos | ✅ (sauf rôle) | ✅ | ✅ | ✅ |
| Modifier les autres utilisateurs | ❌ | ✅ | ✅ | ✅ |
| Changer son propre rôle | ❌ | ❌ | ❌ | ✅ |
| Changer le rôle d'un autre | ❌ | ✅ | ✅ | ✅ |
| Désactiver un utilisateur | ❌ | ✅ | ✅ | ✅ |
| Réactiver un utilisateur | ❌ | ✅ | ✅ | ✅ |

### 👥 Gestion des Équipes

| Action | EMPLOYEE | MANAGER | ADMIN | SUPERUSER |
|--------|----------|---------|-------|-----------|
| Voir son équipe | ✅ | ✅ | ✅ | ✅ |
| Voir toutes les équipes | ❌ | ✅ | ✅ | ✅ |
| Créer une équipe | ❌ | ✅ | ✅ | ✅ |
| Modifier une équipe | ❌ | ✅ | ✅ | ✅ |
| Supprimer une équipe | ❌ | ✅ (si manager référent) ou via permissions | ✅ | ✅ |
| Ajouter un membre | ❌ | ✅ | ✅ | ✅ |
| Retirer un membre | ❌ | ✅ | ✅ | ✅ |
| Changer le manager référent | ❌ | ✅ | ✅ | ✅ |

### ⏰ Gestion du Temps (Clock Entries)

| Action | EMPLOYEE | MANAGER | ADMIN | SUPERUSER |
|--------|----------|---------|-------|-----------|
| Créer une entrée pour soi | ✅ | ✅ | ✅ | ✅ |
| Créer une entrée pour un autre | ❌ | ✅ (équipe) | ✅ (tous) | ✅ |
| Voir ses propres entrées | ✅ | ✅ | ✅ | ✅ |
| Voir les entrées de son équipe | ❌ | ✅ | ✅ | ✅ |
| Voir toutes les entrées | ❌ | ❌ | ✅ | ✅ |
| Modifier ses notes | ✅ | ✅ | ✅ | ✅ |
| Modifier timestamp/type | ❌ | ✅ | ✅ | ✅ |
| Supprimer une entrée | ❌ | ✅ | ✅ | ✅ |
| Filtrer par utilisateur | ❌ | ✅ (équipe) | ✅ (tous) | ✅ |
| Filtrer par équipe | ❌ | ✅ (ses équipes) | ✅ (toutes) | ✅ |

---

## Règles de Gestion Spécifiques

### Règles pour les Utilisateurs

1. **Unicité** :
   - L'email doit être unique dans le système
   - Le numéro de téléphone doit être unique dans le système
   - Le nom d'utilisateur (username) doit être unique

2. **Rôle par défaut** :
   - Tout nouvel utilisateur est créé avec le rôle EMPLOYEE par défaut
   - Seuls les MANAGER, ADMIN et SUPERUSER peuvent assigner un rôle différent lors de la création

3. **Modification de rôle** :
   - Un utilisateur ne peut pas changer son propre rôle
   - Seuls MANAGER, ADMIN et SUPERUSER peuvent changer les rôles
   - MANAGER peut assigner les rôles EMPLOYEE et MANAGER uniquement
   - ADMIN peut assigner tous les rôles (EMPLOYEE, MANAGER, ADMIN)
   - SUPERUSER peut tout faire sans restriction

4. **Désactivation** :
   - Les utilisateurs ne sont jamais supprimés physiquement (soft delete)
   - La désactivation met le flag `is_active = False`
   - Les utilisateurs inactifs ne peuvent pas se connecter
   - Seuls MANAGER, ADMIN et SUPERUSER peuvent désactiver des comptes

### Règles pour les Équipes

1. **Manager référent** :
   - Chaque équipe doit avoir un manager référent (obligatoire)
   - Seul un utilisateur avec le rôle MANAGER peut être manager référent
   - Un MANAGER ne peut être manager référent que d'une seule équipe à la fois
   - Si un MANAGER est assigné comme manager référent, il est automatiquement ajouté comme membre de l'équipe
   - Si un MANAGER change d'équipe, il est automatiquement retiré de son ancienne équipe

2. **Membres d'équipe** :
   - Un utilisateur (EMPLOYEE ou MANAGER) ne peut appartenir qu'à une seule équipe à la fois
   - Lorsqu'un utilisateur est ajouté à une équipe, il est automatiquement retiré de son ancienne équipe
   - Les ADMIN et SUPERUSER ne peuvent pas être membres d'équipe (restriction métier)
   - Un MANAGER qui est manager référent d'une équipe ne peut pas être ajouté à une autre équipe

3. **Permissions sur les équipes** :
   - MANAGER et ADMIN peuvent modifier toutes les équipes
   - Seul le manager référent de l'équipe ou un ADMIN/SUPERUSER peut supprimer une équipe
   - MANAGER et ADMIN peuvent ajouter/retirer des membres de n'importe quelle équipe

### Règles pour les Entrées d'Horloge (Clock Entries)

1. **Création** :
   - EMPLOYEE : peut créer uniquement pour soi-même
   - MANAGER : peut créer pour soi-même et les membres de sa (ses) équipe(s)
   - ADMIN/SUPERUSER : peuvent créer pour n'importe quel utilisateur
   - Contrainte d'unicité : un utilisateur ne peut avoir qu'une seule entrée par timestamp exact

2. **Consultation** :
   - EMPLOYEE : voit uniquement ses propres entrées
   - MANAGER : voit par défaut ses propres entrées, mais peut consulter celles de son équipe avec filtre
   - ADMIN/SUPERUSER : peuvent voir toutes les entrées avec ou sans filtre

3. **Modification** :
   - EMPLOYEE : peut modifier uniquement le champ "note" de ses propres entrées
   - MANAGER/ADMIN/SUPERUSER : peuvent modifier tous les champs (note, timestamp, type)
   - Les modifications de timestamp doivent respecter la contrainte d'unicité

4. **Suppression** :
   - EMPLOYEE : ne peut pas supprimer d'entrées
   - MANAGER/ADMIN/SUPERUSER : peuvent supprimer n'importe quelle entrée

5. **Filtrage** :
   - Période par défaut : mois en cours
   - EMPLOYEE : ne peut pas utiliser de filtres (voit uniquement ses données)
   - MANAGER : peut filtrer par utilisateur (équipe) et par équipe (ses équipes uniquement)
   - ADMIN/SUPERUSER : peuvent filtrer par n'importe quel utilisateur ou équipe

---

## Implémentation Technique

### Modèle Utilisateur

```python
class User(AbstractUser):
    ROLE_CHOICES = [
        ('EMPLOYEE', 'Employee'),
        ('MANAGER', 'Manager'),
        ('ADMIN', 'Admin'),
    ]
    
    role = models.CharField(max_length=10, choices=ROLE_CHOICES, default='EMPLOYEE')
    # ... autres champs
```

### Classes de Permission

#### 1. `IsManagerOrSuperuser`
- Vérifie que l'utilisateur a le rôle MANAGER, ADMIN ou est superuser
- Utilisée pour les endpoints nécessitant des privilèges de gestion

#### 2. `IsSelfOrManagerOrSuperuser`
- Permet l'accès si :
  - L'utilisateur accède à ses propres données, OU
  - L'utilisateur est MANAGER/ADMIN, OU
  - L'utilisateur est superuser

#### 3. `EmployeeOwnsObject`
- Permet l'accès si :
  - L'utilisateur possède l'objet (même ID), OU
  - L'utilisateur est MANAGER/ADMIN, OU
  - L'utilisateur est superuser

#### 4. `IsTeamManagerOrSuperuser`
- Pour les opérations sur les équipes :
  - Lecture (GET) : tous les utilisateurs authentifiés
  - Création (POST) : MANAGER, ADMIN ou superuser
  - Modification (PUT/PATCH) : tous les MANAGER/ADMIN ou superuser
  - Suppression (DELETE) : manager référent de l'équipe, ADMIN ou superuser

#### 5. `CanViewClockEntry`
- Permission au niveau objet pour les entrées d'horloge :
  - EMPLOYEE : uniquement ses propres entrées
  - MANAGER/ADMIN : toutes les entrées
  - SUPERUSER : toutes les entrées

#### 6. `CanDeleteClockEntry`
- Permission de suppression pour les entrées d'horloge :
  - EMPLOYEE : aucune suppression
  - MANAGER/ADMIN/SUPERUSER : peuvent supprimer

### Fonctions Utilitaires

```python
# Vérification du rôle
def validate_role(role: str) -> bool:
    """Vérifie si le rôle est valide (EMPLOYEE, MANAGER, ADMIN)"""
    
def can_assign_role(requester) -> bool:
    """Vérifie si l'utilisateur peut assigner des rôles"""
    
def check_manager_or_superuser_permission(user, action: str):
    """Lève PermissionDenied si l'utilisateur n'est pas MANAGER, ADMIN ou superuser"""
```

---

## Points d'Attention pour les Développeurs

### Sécurité

1. **Ne jamais faire confiance au client** :
   - Toujours valider les rôles côté serveur
   - Ne pas s'appuyer uniquement sur les permissions frontend

2. **Vérifications en cascade** :
   - Vérifier d'abord l'authentification
   - Puis vérifier les permissions globales
   - Enfin vérifier les permissions au niveau objet

3. **Protection des endpoints** :
   - Tous les endpoints nécessitent `IsAuthenticated` au minimum
   - Ajouter des permissions spécifiques selon les besoins
   - Documenter clairement les permissions requises

### Bonnes Pratiques

1. **Ordre de vérification** :
```python
# 1. Vérifier superuser en premier (bypass)
if user.is_superuser:
    return True

# 2. Vérifier le rôle ADMIN
if user.role == 'ADMIN':
    return True
    
# 3. Vérifier le rôle MANAGER
if user.role == 'MANAGER':
    # logique spécifique manager
    
# 4. Vérifier EMPLOYEE (défaut)
```

2. **Utiliser les utilitaires** :
   - Privilégier les fonctions utilitaires (`can_assign_role`, `check_manager_or_superuser_permission`)
   - Réutiliser les classes de permission existantes
   - Ne pas dupliquer la logique de vérification

3. **Tests** :
   - Tester chaque rôle pour chaque endpoint
   - Tester les cas limites (changement de rôle, désactivation, etc.)
   - Vérifier les permissions au niveau objet

---