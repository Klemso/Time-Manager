# Architecture de Routage des URLs - Time Manager

Ce document explique le fonctionnement du routage des URLs dans notre projet Django et comment l'étendre.

## Vue d'ensemble

Comprendre l'architecture des URLs pour :

- Ajouter des routes efficacement
- Comprendre le flux des requêtes
- Maintenir une structure cohérente

## Système d'URLs Django

### URLs Hiérarchiques

Django utilise une composition **hiérarchique** des URLs :

```python
# URL finale = Base + Module + Endpoint
/api/users/register/ = api/ + users/ + register/
```

### Convention Django

```python
# ✅ Méthode Django (notre projet)
path('users/', include('user.urls'))      # Pas de "/" au début, "/" à la fin
path('register/', views.register_user)    # Dans user/urls.py

# ❌ Style d'autres frameworks
path('/users', include('user.urls'))      # Style Express.js/Flask
```

## 🔧 Architecture du Projet

### 1. Point d'Entrée Principal : `config/urls.py`

```python
urlpatterns = [
    path('admin/', admin.site.urls),           # Administration Django
    path('api/schema/', SpectacularAPIView.as_view()),  # Documentation API
    path('api/', include(api_patterns)),       # Toutes les APIs ici
]
```

### 2. Regroupement des Patterns API

```python
# Dans config/urls.py
api_patterns = [
    # Authentification
    path('users/', include('user.urls')),
    path('token/', TokenObtainPairView.as_view()),

    # Modules métiers
    path('teams/', include('team_manager.urls')),
    path('clocks/', include('time_clock.urls')),
    path('reports/', include('reports.urls')),

    # Endpoints système
    path('health/', health_check),
    path('test-data/', test_data_view),
]
```

### 3. URLs Spécifiques aux Apps

```python
# user/urls.py
urlpatterns = [
    path('', views.UsersView.as_view(), name='users_collection'),
    path('login/', views.UserLoginView.as_view(), name='login_user'),
    path('<uuid:user_id>/', views.UserDetailView.as_view(), name='user_detail'),
]

# team_manager/urls.py
urlpatterns = [
    path('', views.TeamListCreateView.as_view(), name='team-list-create'),
    path('<uuid:id>/', views.TeamDetailView.as_view(), name='team-detail'),
    path('<uuid:team_id>/members/', views.TeamMembersView.as_view(), name='team-members-manage'),
]
```

## 🔄 Flux de Requête

Exemple : `POST /api/users/login/`

1. **Client** → `POST /api/users/login/`
2. **config/urls.py** → `path('api/', include(api_patterns))`
3. **api_patterns** → `path('users/', include('user.urls'))`
4. **user/urls.py** → `path('login/', views.UserLoginView.as_view())`
5. **Exécution** → `views.UserLoginView.post(request)`

## 🚀 Ajouter de Nouvelles Routes

### Exemple : Ajout d'un module "Analytics"

**Étape 1 : Créer l'app Django**

```bash
docker-compose exec backend python manage.py startapp analytics
```

**Étape 2 : Ajouter à INSTALLED_APPS**

```python
# config/settings.py
INSTALLED_APPS = [
    # ... existant
    'analytics',
]
```

**Étape 3 : Créer les URLs**

```python
# analytics/urls.py
urlpatterns = [
    path('dashboard/', views.dashboard_view, name='analytics_dashboard'),
    path('export/', views.export_data, name='export_data'),
]
```

**Étape 4 : Ajouter à api_patterns**

```python
# config/urls.py
api_patterns = [
    # Existant
    path('users/', include('user.urls')),
    path('teams/', include('team_manager.urls')),

    # Nouveau module
    path('analytics/', include('analytics.urls')),
]
```

**Résultat : URLs disponibles**

- `GET /api/analytics/dashboard/`
- `POST /api/analytics/export/`

## 📋 Conventions du Projet

### Nommage des URLs

```python
# ✅ Recommandé
path('teams/', include('team_manager.urls'))      # Pluriel, descriptif
path('clocks/', include('time_clock.urls'))       # Tirets pour séparateurs

# ❌ À éviter
path('team/', include('team_manager.urls'))       # Singulier
path('timeclock/', include('time_clock.urls'))    # Pas de séparateur
```

### Structure des Endpoints

```python
# Modèle CRUD standard
urlpatterns = [
    path('', views.list_create),              # GET: liste, POST: créer
    path('<uuid:id>/', views.detail),         # GET/PUT/DELETE: détail
    path('search/', views.search),            # GET: rechercher
    path('bulk/', views.bulk_operations),     # POST: opérations en masse
]
```

## 🔐 Intégration de l'Authentification

### URLs Publiques (sans token requis)

```python
# user/urls.py
class UserLoginView(APIView):
    permission_classes = [AllowAny]
    
    def post(self, request):
        pass
```

**Endpoints publics :**

- `POST /api/users/login/` - Connexion utilisateur
- `GET /api/health/` - Vérification de santé
- `GET /api/test-data/` - Données de test

### URLs Protégées (token JWT requis)

```python
# team_manager/urls.py
class TeamListCreateView(APIView):
    permission_classes = [IsAuthenticated]
    
    def post(self, request):
        # request.user disponible automatiquement
        pass
```

**Utilisation :**

```bash
# Endpoint public
curl -X POST http://localhost/api/users/login/ \
  -H "Content-Type: application/json" \
  -d '{"email":"test@test.com","password":"password123"}'

# Endpoint protégé
curl -X POST http://localhost/api/teams/ \
  -H "Authorization: Bearer votre-jwt-token" \
  -H "Content-Type: application/json"
```

## 🧪 Développement & Debug

### Tester une route spécifique

```bash
docker-compose exec backend python manage.py shell
>>> from django.urls import reverse
>>> reverse('login_user')  # Retourne: '/api/users/login/'
```

### Tests API rapides

```bash
# Health check
curl -X GET http://localhost/api/health/

# Obtenir un token JWT
curl -X POST http://localhost/api/users/login/ \
  -H "Content-Type: application/json" \
  -d '{"email":"user@test.com","password":"password123"}'
```

## 📊 Vue d'ensemble de l'Architecture Actuelle

```
localhost/api/
├── users/                           ← Authentification & Gestion utilisateurs
│   ├── [GET/POST]                   ← Liste/Créer utilisateurs (MANAGER)
│   ├── login/ [POST]                ← Connexion
│   ├── logout/ [POST]               ← Déconnexion
│   ├── token/refresh/ [POST]        ← Rafraîchir token JWT
│   ├── managers/ [GET]              ← Liste managers (MANAGER)
│   ├── <uuid>/ [GET/PUT/DELETE]     ← Détail utilisateur
│   ├── <uuid>/reactivate/ [POST]    ← Réactiver utilisateur (MANAGER)
│   └── <uuid>/clocks/ [GET]         ← Pointages utilisateur
├── teams/                           ← Gestion des équipes
│   ├── [GET/POST]                   ← Liste/Créer équipes
│   ├── <uuid>/ [PUT/DELETE]         ← Modifier/Supprimer équipe
│   └── <uuid>/members/ [POST/DELETE]← Ajouter/Retirer membres
├── clocks/                          ← Gestion du temps
│   ├── [GET/POST]                   ← Liste/Créer pointages
│   └── <uuid>/ [GET/PATCH/DELETE]   ← Détail/Modifier/Supprimer
├── reports/                         ← Rapports et KPI
│   ├── personal/ [GET]              ← KPI personnels
│   └── team/ [GET]                  ← KPI d'équipe/globaux
├── health/ [GET]                    ← Health check système
└── test-data/ [GET]                 ← Données de test
```

## 🎯 Bonnes Pratiques

### ✅ À Faire

- **Grouper par fonctionnalité** - Une app = un domaine métier
- **Utiliser des noms explicites** - `clocks` pas `tc`
- **Suivre les conventions REST** - GET, POST, PUT, DELETE
- **Mettre à jour la documentation** pour les nouvelles routes

### ❌ À Éviter

- **URLs trop longues** - Garder les chemins concis
- **Concepts mélangés** - Ne pas mélanger user et team dans la même app
- **Oublier api_patterns** - Penser à ajouter les nouvelles apps
- **Patterns dupliqués** - Chaque pattern doit être unique

## 🔄 Workflow de Développement

1. **Créer l'app** : `python manage.py startapp app_name`
2. **Ajouter à INSTALLED_APPS** (settings.py)
3. **Créer views.py** (logique métier)
4. **Créer urls.py** (routes de l'app)
5. **Ajouter à api_patterns** (config/urls.py)
6. **Tester les endpoints**

### Exemple de commit

```bash
git commit -m "feat: Ajout du module analytics

- Ajout des opérations CRUD analytics
- Ajout de l'export PDF
- Routes: GET/POST /api/analytics/, GET /api/analytics/<id>/"
```

---

## 📚 Documentation Complémentaire

Pour une documentation détaillée de tous les endpoints avec exemples de requêtes/réponses, consultez :
- **[API.md](./API.md)** - Documentation complète des endpoints API

---

**Cette architecture assure une structure API cohérente, maintenable et évolutive.** 🚀
