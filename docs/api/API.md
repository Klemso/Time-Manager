# 📘 Documentation API - Time Manager

Cette documentation décrit tous les endpoints disponibles dans l'application Time Manager.

**URL de base** : `http://localhost/api/`

---

## 📑 Table des Matières

1. [Authentification](#authentification)
2. [Utilisateurs](#utilisateurs)
3. [Équipes](#équipes)
4. [Pointages (Clocks)](#pointages-clocks)
5. [Rapports & KPI](#rapports--kpi)
6. [Système](#système)

---

## 🔐 Authentification

### POST /api/users/login/
**Description** : Connexion d'un utilisateur avec email et mot de passe.

**Permissions** : Publique (AllowAny)

**Body** :
```json
{
  "email": "user@example.com",
  "password": "password123"
}
```

**Réponse (200 OK)** :
```json
{
  "message": "Login successful.",
  "user": {
    "id": "uuid",
    "username": "username",
    "email": "user@example.com",
    "first_name": "John",
    "last_name": "Doe",
    "role": "EMPLOYEE",
    "is_active": true,
    "date_joined": "2024-01-01T00:00:00Z"
  },
  "tokens": {
    "access": "jwt-access-token",
    "refresh": "jwt-refresh-token"  // Uniquement pour mobile
  }
}
```

**Note** : Pour les clients Web, le refresh token est stocké dans un cookie httpOnly.

**Erreurs** :
- `400 BAD_REQUEST` : Données invalides
- `401 UNAUTHORIZED` : Email ou mot de passe incorrect

---

### POST /api/users/logout/
**Description** : Déconnexion de l'utilisateur (supprime le cookie httpOnly).

**Permissions** : Publique (AllowAny)

**Réponse (200 OK)** :
```json
{
  "message": "Logout successful."
}
```

---

### POST /api/users/token/refresh/
**Description** : Rafraîchir le token d'accès JWT.

**Permissions** : Publique (AllowAny)

**Body** :
```json
{
  "refresh": "jwt-refresh-token"  // Uniquement pour mobile
}
```

**Note** : Pour les clients Web, le refresh token est lu depuis le cookie.

**Réponse (200 OK)** :
```json
{
  "access": "new-jwt-access-token"
}
```

**Erreurs** :
- `401 UNAUTHORIZED` : Token invalide ou expiré

---

## 👥 Utilisateurs

### GET /api/users/
**Description** : Liste tous les utilisateurs actifs.

**Permissions** : MANAGER ou SUPERUSER uniquement

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Réponse (200 OK)** :
```json
{
  "message": "Users retrieved successfully.",
  "count": 10,
  "users": [
    {
      "id": "uuid",
      "username": "username",
      "email": "user@example.com",
      "first_name": "John",
      "last_name": "Doe",
      "role": "EMPLOYEE",
      "is_active": true,
      "date_joined": "2024-01-01T00:00:00Z"
    }
  ]
}
```

**Erreurs** :
- `401 UNAUTHORIZED` : Non authentifié
- `403 FORBIDDEN` : Pas de permission (non manager)

---

### POST /api/users/
**Description** : Créer un nouvel utilisateur.

**Permissions** : MANAGER ou SUPERUSER uniquement

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Body** :
```json
{
  "username": "newuser",
  "email": "newuser@example.com",
  "password": "securepassword",
  "first_name": "Jane",
  "last_name": "Doe",
  "role": "EMPLOYEE"  // "EMPLOYEE" ou "MANAGER"
}
```

**Réponse (201 CREATED)** :
```json
{
  "message": "User created successfully.",
  "user": {
    "id": "uuid",
    "username": "newuser",
    "email": "newuser@example.com",
    "first_name": "Jane",
    "last_name": "Doe",
    "role": "EMPLOYEE",
    "is_active": true,
    "date_joined": "2024-01-01T00:00:00Z"
  }
}
```

**Erreurs** :
- `400 BAD_REQUEST` : Données invalides
- `403 FORBIDDEN` : Pas de permission

---

### GET /api/users/{user_id}/
**Description** : Récupérer les détails d'un utilisateur spécifique.

**Permissions** : 
- EMPLOYEE : uniquement soi-même
- MANAGER/SUPERUSER : n'importe quel utilisateur

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Réponse (200 OK)** :
```json
{
  "message": "User retrieved successfully.",
  "user": {
    "id": "uuid",
    "username": "username",
    "email": "user@example.com",
    "first_name": "John",
    "last_name": "Doe",
    "role": "EMPLOYEE",
    "is_active": true,
    "date_joined": "2024-01-01T00:00:00Z"
  }
}
```

**Erreurs** :
- `403 FORBIDDEN` : Pas de permission
- `404 NOT_FOUND` : Utilisateur non trouvé

---

### PUT /api/users/{user_id}/
**Description** : Mettre à jour un utilisateur (modification partielle).

**Permissions** :
- EMPLOYEE : peut modifier ses propres informations (sauf rôle)
- MANAGER/SUPERUSER : peut modifier n'importe quel utilisateur

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Body** (tous les champs sont optionnels) :
```json
{
  "first_name": "Updated Name",
  "email": "newemail@example.com",
  "role": "MANAGER"  // Uniquement MANAGER/SUPERUSER
}
```

**Réponse (200 OK)** :
```json
{
  "message": "User updated successfully.",
  "user": {
    "id": "uuid",
    "username": "username",
    "email": "newemail@example.com",
    "first_name": "Updated Name",
    "last_name": "Doe",
    "role": "MANAGER",
    "is_active": true,
    "date_joined": "2024-01-01T00:00:00Z"
  }
}
```

**Erreurs** :
- `400 BAD_REQUEST` : Données invalides
- `403 FORBIDDEN` : Tentative de changer le rôle sans permission

---

### DELETE /api/users/{user_id}/
**Description** : Désactiver un utilisateur (soft delete : `is_active=False`).

**Permissions** :
- EMPLOYEE : peut se désactiver soi-même
- MANAGER/SUPERUSER : peut désactiver n'importe quel utilisateur

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Réponse (200 OK)** :
```json
{
  "message": "User deactivated successfully.",
  "deleted_user": {
    "id": "uuid",
    "username": "username",
    "email": "user@example.com"
  },
  "deleted_by_role": "MANAGER"
}
```

---

### GET /api/users/managers/
**Description** : Liste uniquement les utilisateurs avec le rôle MANAGER.

**Permissions** : MANAGER ou SUPERUSER uniquement

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Réponse (200 OK)** :
```json
{
  "message": "Managers retrieved successfully.",
  "count": 3,
  "users": [
    {
      "id": "uuid",
      "username": "manager1",
      "role": "MANAGER",
      ...
    }
  ]
}
```

---

### POST /api/users/{user_id}/reactivate/
**Description** : Réactiver un utilisateur désactivé (`is_active=True`).

**Permissions** : MANAGER ou SUPERUSER uniquement

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Réponse (200 OK)** :
```json
{
  "message": "User reactivated successfully.",
  "user": {
    "id": "uuid",
    "is_active": true,
    ...
  }
}
```

---

### GET /api/users/{user_id}/clocks/
**Description** : Liste les pointages d'un utilisateur spécifique.

**Permissions** :
- EMPLOYEE : uniquement ses propres pointages
- MANAGER : pointages de son équipe
- SUPERUSER : tous les pointages

**Query Parameters** (optionnels) :
- `start` : Date de début (YYYY-MM-DD)
- `end` : Date de fin (YYYY-MM-DD)

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Réponse** : Voir [GET /api/clocks/](#get-apiclocks)

---

## 🏢 Équipes

### GET /api/teams/
**Description** : Liste les équipes avec leurs membres.

**Permissions** :
- EMPLOYEE : uniquement son équipe
- MANAGER/SUPERUSER : toutes les équipes

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Réponse (200 OK)** :
```json
[
  {
    "id": "uuid",
    "name": "Frontend Development",
    "description": "Team description",
    "manager": {
      "id": "uuid",
      "username": "manager1",
      "email": "manager@example.com",
      "first_name": "Manager",
      "last_name": "One"
    },
    "members": [
      {
        "id": "uuid",
        "user": {
          "id": "uuid",
          "username": "employee1",
          "email": "emp1@example.com",
          "first_name": "Employee",
          "last_name": "One",
          "role": "EMPLOYEE"
        },
        "joined_at": "2024-01-01T00:00:00Z"
      }
    ],
    "members_count": 5,
    "created_at": "2024-01-01T00:00:00Z"
  }
]
```

---

### POST /api/teams/
**Description** : Créer une nouvelle équipe.

**Permissions** : MANAGER ou SUPERUSER

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Body** :
```json
{
  "name": "Backend Engineering",
  "description": "Backend team",
  "manager": "manager-uuid"  // Optionnel pour MANAGER (utilise request.user), obligatoire pour SUPERUSER
}
```

**Note** : Le manager doit avoir le rôle MANAGER. Le manager est automatiquement ajouté comme membre de l'équipe.

**Réponse (201 CREATED)** :
```json
{
  "id": "uuid",
  "name": "Backend Engineering",
  "description": "Backend team",
  "manager": {
    "id": "uuid",
    "username": "manager1",
    ...
  },
  "members": [],
  "members_count": 1,
  "created_at": "2024-01-01T00:00:00Z"
}
```

**Erreurs** :
- `400 BAD_REQUEST` : Manager non trouvé ou pas de rôle MANAGER
- `403 FORBIDDEN` : Pas de permission

---

### PUT /api/teams/{id}/
**Description** : Mettre à jour une équipe (modification partielle).

**Permissions** : MANAGER (n'importe quel manager) ou SUPERUSER

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Body** (tous les champs sont optionnels) :
```json
{
  "name": "Updated Team Name",
  "description": "New description",
  "manager": "new-manager-uuid"
}
```

**Note** : Si le manager change, le nouveau manager est retiré de son ancienne équipe et ajouté à cette équipe.

**Réponse (200 OK)** :
```json
{
  "id": "uuid",
  "name": "Updated Team Name",
  "description": "New description",
  "manager": {...},
  ...
}
```

**Erreurs** :
- `400 BAD_REQUEST` : Manager non trouvé ou pas de rôle MANAGER
- `403 FORBIDDEN` : Pas de permission

---

### DELETE /api/teams/{id}/
**Description** : Supprimer une équipe.

**Permissions** : Manager de l'équipe ou SUPERUSER uniquement

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Réponse (204 NO_CONTENT)**

**Erreurs** :
- `403 FORBIDDEN` : Seul le manager de l'équipe ou un superuser peut supprimer
- `404 NOT_FOUND` : Équipe non trouvée

---

### POST /api/teams/{team_id}/members/
**Description** : Ajouter un membre à une équipe.

**Permissions** : Manager de l'équipe ou SUPERUSER

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Body** :
```json
{
  "user_id": "user-uuid"
}
```

**Notes importantes** :
- Un utilisateur ne peut appartenir qu'à une seule équipe à la fois
- Si l'utilisateur est déjà dans une autre équipe, il sera déplacé
- Les ADMIN et SUPERUSER ne peuvent pas être membres d'équipe
- Un manager référent d'une équipe ne peut pas être ajouté à une autre équipe

**Réponse (201 CREATED)** :
```json
{
  "id": "membership-uuid",
  "team": "team-uuid",
  "user": "user-uuid",
  "joined_at": "2024-01-01T00:00:00Z"
}
```

**Erreurs** :
- `400 BAD_REQUEST` : `user_id` manquant ou utilisateur non trouvé
- `400 BAD_REQUEST` : Admin/superuser ne peuvent pas être membres
- `403 FORBIDDEN` : Pas de permission
- `409 CONFLICT` : L'utilisateur est manager référent d'une autre équipe

---

### DELETE /api/teams/{team_id}/members/
**Description** : Retirer un membre d'une équipe.

**Permissions** : Manager de l'équipe ou SUPERUSER

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Body** :
```json
{
  "user_id": "user-uuid"
}
```

**Réponse (204 NO_CONTENT)**

**Erreurs** :
- `400 BAD_REQUEST` : `user_id` manquant
- `403 FORBIDDEN` : Pas de permission
- `404 NOT_FOUND` : Membership non trouvé

---

## ⏰ Pointages (Clocks)

### GET /api/clocks/
**Description** : Liste les pointages (clock entries) avec filtres.

**Permissions** :
- EMPLOYEE : uniquement ses propres pointages
- MANAGER : ses propres pointages OU pointages de son équipe (avec filtres)
- SUPERUSER : tous les pointages

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Query Parameters** (tous optionnels) :
- `start` : Date de début (YYYY-MM-DD), défaut = début du mois en cours
- `end` : Date de fin (YYYY-MM-DD), défaut = maintenant
- `user` : UUID de l'utilisateur (MANAGER/SUPERUSER)
- `team` : UUID de l'équipe (MANAGER/SUPERUSER)

**Exemples** :
```
GET /api/clocks/                              # Mois en cours (self pour EMPLOYEE)
GET /api/clocks/?start=2024-01-01&end=2024-01-31  # Période spécifique
GET /api/clocks/?user=uuid                   # Pointages d'un utilisateur (MANAGER/SUPERUSER)
GET /api/clocks/?team=uuid                   # Pointages d'une équipe (MANAGER/SUPERUSER)
```

**Réponse (200 OK)** :
```json
[
  {
    "id": "uuid",
    "user": {
      "id": "uuid",
      "username": "employee1",
      "email": "emp@example.com",
      "first_name": "John",
      "last_name": "Doe"
    },
    "type": "IN",  // "IN" ou "OUT"
    "timestamp": "2024-01-15T09:00:00Z",
    "note": "Arrivé au bureau"
  },
  {
    "id": "uuid",
    "user": {...},
    "type": "OUT",
    "timestamp": "2024-01-15T18:00:00Z",
    "note": "Fin de journée"
  }
]
```

**Erreurs** :
- `400 BAD_REQUEST` : Format de date invalide
- `403 FORBIDDEN` : Tentative d'accès à des pointages non autorisés

---

### POST /api/clocks/
**Description** : Créer un nouveau pointage (IN ou OUT).

**Permissions** :
- EMPLOYEE : peut créer uniquement pour soi-même
- MANAGER : peut créer pour soi-même ou les membres de son équipe
- SUPERUSER : peut créer pour n'importe qui

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Body** :
```json
{
  "type": "IN",  // "IN" ou "OUT"
  "timestamp": "2024-01-15T09:00:00Z",  // Optionnel, défaut = maintenant
  "note": "Arrivée au bureau",          // Optionnel
  "user": "user-uuid"  // Optionnel, défaut = request.user (MANAGER/SUPERUSER uniquement)
}
```

**Réponse (201 CREATED)** :
```json
{
  "id": "uuid",
  "user": {
    "id": "uuid",
    "username": "employee1",
    ...
  },
  "type": "IN",
  "timestamp": "2024-01-15T09:00:00Z",
  "note": "Arrivée au bureau"
}
```

**Erreurs** :
- `400 BAD_REQUEST` : Pointage en double (même timestamp)
- `403 FORBIDDEN` : Pas de permission pour créer pour cet utilisateur

---

### GET /api/clocks/{pk}/
**Description** : Récupérer un pointage spécifique.

**Permissions** :
- EMPLOYEE : uniquement ses propres pointages
- MANAGER : pointages de son équipe
- SUPERUSER : tous les pointages

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Réponse (200 OK)** :
```json
{
  "id": "uuid",
  "user": {...},
  "type": "IN",
  "timestamp": "2024-01-15T09:00:00Z",
  "note": "Arrivée au bureau"
}
```

**Erreurs** :
- `403 FORBIDDEN` : Pas de permission
- `404 NOT_FOUND` : Pointage non trouvé

---

### PATCH /api/clocks/{pk}/
**Description** : Mettre à jour un pointage (modification partielle).

**Permissions** :
- EMPLOYEE : peut modifier uniquement la `note` de ses propres pointages
- MANAGER/SUPERUSER : peut modifier `note`, `timestamp` et `type`

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Body** (tous les champs sont optionnels) :
```json
{
  "note": "Note mise à jour",
  "timestamp": "2024-01-15T09:05:00Z",  // MANAGER/SUPERUSER uniquement
  "type": "OUT"  // MANAGER/SUPERUSER uniquement (si valide)
}
```

**Réponse (200 OK)** :
```json
{
  "id": "uuid",
  "user": {...},
  "type": "OUT",
  "timestamp": "2024-01-15T09:05:00Z",
  "note": "Note mise à jour"
}
```

**Erreurs** :
- `400 BAD_REQUEST` : Timestamp en conflit
- `403 FORBIDDEN` : Pas de permission

---

### DELETE /api/clocks/{pk}/
**Description** : Supprimer un pointage.

**Permissions** : MANAGER ou SUPERUSER uniquement

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Réponse (204 NO_CONTENT)**

**Erreurs** :
- `403 FORBIDDEN` : Seul un manager ou superuser peut supprimer
- `404 NOT_FOUND` : Pointage non trouvé

---

## 📊 Rapports & KPI

### GET /api/reports/personal/
**Description** : Récupérer les KPI personnels d'un utilisateur (heures travaillées, statistiques).

**Permissions** : Tous les utilisateurs authentifiés (pour eux-mêmes)

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Query Parameters** (optionnels) :
- `period` : `week` ou `month` (défaut: `week`)
- `date` : Date de référence (YYYY-MM-DD), défaut = aujourd'hui

**Exemples** :
```
GET /api/reports/personal/                      # Semaine en cours
GET /api/reports/personal/?period=month        # Mois en cours
GET /api/reports/personal/?period=week&date=2024-01-15  # Semaine du 15 janvier
```

**Réponse (200 OK)** :
```json
{
  "user": {
    "id": "uuid",
    "username": "employee1",
    "email": "emp@example.com",
    "role": "EMPLOYEE"
  },
  "period": "week",
  "kpi": {
    "total_hours": 40.5,
    "total_minutes": 2430,
    "days_worked": 5,
    "entries_count": 10,
    "average_hours_per_day": 8.1,
    "lateness_rate": 5.2,
    "entries": [
      {
        "id": "uuid",
        "type": "IN",
        "timestamp": "2024-01-15T09:00:00Z",
        "note": ""
      }
    ],
    "history": [
      {
        "date": "2024-01-15",
        "hours": 8.5
      }
    ]
  }
}
```

**Erreurs** :
- `400 BAD_REQUEST` : Période ou date invalide

---

### GET /api/reports/team/
**Description** : Récupérer les KPI d'une équipe (statistiques globales et par membre).

**Permissions** :
- EMPLOYEE : peut voir les KPI de son équipe
- MANAGER : peut voir les KPI de son équipe
- SUPERUSER : peut voir les KPI de toutes les équipes (vue globale par défaut)

**Headers** :
```
Authorization: Bearer <jwt-access-token>
```

**Query Parameters** (optionnels) :
- `period` : `week` ou `month` (défaut: `week`)
- `date` : Date de référence (YYYY-MM-DD), défaut = aujourd'hui
- `team_id` : UUID de l'équipe (SUPERUSER peut spécifier, sinon équipe de l'utilisateur)

**Exemples** :
```
GET /api/reports/team/                         # Équipe de l'utilisateur, semaine en cours
GET /api/reports/team/?period=month           # Équipe de l'utilisateur, mois en cours
GET /api/reports/team/?team_id=uuid           # Équipe spécifique (SUPERUSER)
```

**Réponse (200 OK)** :
```json
{
  "period": "week",
  "is_global": false,
  "team": {
    "id": "uuid",
    "name": "Frontend Development",
    "manager_username": "manager1",
    "manager_first_name": "Manager",
    "manager_last_name": "One",
    "description": "Team description"
  },
  "kpi": {
    "team_members_count": 5,
    "total_hours": 200.5,
    "average_hours_per_member": 40.1,
    "lateness_rate": 3.5,
    "members": [
      {
        "user_id": "uuid",
        "username": "employee1",
        "email": "emp1@example.com",
        "first_name": "John",
        "last_name": "Doe",
        "total_hours": 42.0,
        "total_minutes": 2520,
        "days_worked": 5,
        "entries_count": 10,
        "lateness_rate": 2.0
      }
    ],
    "history": [
      {
        "date": "2024-01-15",
        "hours": 40.5
      }
    ]
  }
}
```

**Notes** :
- Si `team_id` n'est pas fourni et que l'utilisateur est SUPERUSER, `is_global=true` et les stats sont pour toute l'entreprise
- Si `team_id` n'est pas fourni pour un EMPLOYEE/MANAGER, les stats sont pour leur équipe

**Erreurs** :
- `400 BAD_REQUEST` : Période ou date invalide
- `403 FORBIDDEN` : Pas membre de l'équipe
- `404 NOT_FOUND` : Équipe non trouvée

---

## 🔧 Système

### GET /api/health/
**Description** : Health check pour vérifier que le backend et la base de données fonctionnent.

**Permissions** : Publique (AllowAny)

**Réponse (200 OK)** :
```json
{
  "status": "healthy",
  "message": "Backend is running successfully!",
  "timestamp": "2024-01-15T10:00:00Z",
  "version": "1.0.0",
  "database": "ok"
}
```

**Réponse (503 SERVICE_UNAVAILABLE)** :
```json
{
  "status": "unhealthy",
  "message": "Backend is running successfully!",
  "timestamp": "2024-01-15T10:00:00Z",
  "version": "1.0.0",
  "database": "error"
}
```

---

### GET /api/test-data/
**Description** : Endpoint de test qui renvoie des données fictives.

**Permissions** : Publique (AllowAny)

**Réponse (200 OK)** :
```json
{
  "users": [
    {"id": 1, "name": "John Doe", "email": "john@example.com"}
  ]
}
```

---

## 📖 Schéma API (OpenAPI/Swagger)

L'application expose également une documentation interactive via Swagger :

- **Schema JSON** : `GET /api/schema/`
- **Swagger UI** : `GET /api/schema/swagger-ui/`
- **ReDoc** : `GET /api/schema/redoc/`

---

## 🔑 Authentification JWT

Tous les endpoints protégés nécessitent un token JWT dans le header :

```
Authorization: Bearer <jwt-access-token>
```

### Flux d'authentification

1. **Login** : `POST /api/users/login/` → Obtenir `access` et `refresh` tokens
2. **Utilisation** : Inclure `access` token dans les requêtes API
3. **Refresh** : Quand `access` expire, utiliser `POST /api/users/token/refresh/` avec `refresh` token
4. **Logout** : `POST /api/users/logout/` pour supprimer le cookie (Web)

### Durée de vie des tokens

- **Access Token** : 60 minutes
- **Refresh Token** : 7 jours

---

## 📝 Codes de Statut HTTP

- `200 OK` : Succès
- `201 CREATED` : Ressource créée avec succès
- `204 NO_CONTENT` : Succès sans contenu (DELETE)
- `400 BAD_REQUEST` : Données invalides
- `401 UNAUTHORIZED` : Non authentifié ou token invalide
- `403 FORBIDDEN` : Pas de permission
- `404 NOT_FOUND` : Ressource non trouvée
- `409 CONFLICT` : Conflit (ex: utilisateur déjà membre d'une équipe)
- `503 SERVICE_UNAVAILABLE` : Service indisponible
