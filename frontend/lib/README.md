# Structure du Projet Flutter - Time Manager

## 📁 Architecture

Ce projet suit l'architecture **Feature-First** avec **BLoC** pour la gestion d'état.

```
lib/
├── main.dart                    # Point d'entrée de l'application
├── config/                      # Configuration de l'app (dev/prod)
│   ├── app_config.dart
│   ├── dev_config.json
│   └── prod_config.json
├── core/                        # Code partagé dans toute l'app
│   ├── api/                     # Client API (Dio)
│   ├── models/                  # Modèles de données
│   ├── repositories/            # Accès aux données
│   ├── theme/                   # Thème de l'app
│   ├── utils/                   # Fonctions utilitaires
│   └── widgets/                 # Widgets globaux réutilisables
└── features/                    # Fonctionnalités de l'app
    ├── authentication/          # Connexion/Déconnexion
    │   ├── bloc/               # Gestion d'état
    │   │   ├── auth_bloc.dart
    │   │   ├── auth_event.dart
    │   │   └── auth_state.dart
    │   ├── screens/            # Pages
    │   │   └── login_screen.dart
    │   └── widgets/            # Composants UI
    │       ├── custom_button.dart
    │       └── custom_text_field.dart
    └── dashboard/              # (à implémenter)
```

## 🔐 Authentification

### Identifiants de Test

**Employé :**
- Email: `test`
- Mot de passe: `test`

**Manager (connexion rapide) :**
- Bouton direct "Connexion rapide Manager"

### Utilisation

```dart
// Pour se connecter en tant qu'employé
context.read<AuthBloc>().add(
  LoginRequested(email: 'test', password: 'test')
);

// Pour se connecter en tant que manager
context.read<AuthBloc>().add(QuickLoginAsManager());

// Pour se déconnecter
context.read<AuthBloc>().add(LogoutRequested());
```

## 🚀 Lancer l'Application

### Mode Développement (avec hot reload)

```bash
# Assure-toi que le backend est lancé
docker compose up -d

# Configure adb reverse pour localhost
adb reverse tcp:8080 tcp:8080

# Lance l'app sur ton device
flutter run --flavor dev -d <DEVICE_ID>
```

### Build APK

```bash
# Dev APK (pointe vers ton PC via Wi-Fi)
flutter build apk --flavor dev

# Prod APK
flutter build apk --flavor prod
```

## 📦 Dépendances Principales

- `flutter_bloc`: Gestion d'état
- `dio`: Client HTTP
- `flutter`: SDK Flutter

## 🎨 Conventions de Code

- **Widgets** : PascalCase (ex: `LoginScreen`)
- **Fichiers** : snake_case (ex: `login_screen.dart`)
- **Variables** : camelCase (ex: `emailController`)
- **Constantes** : camelCase avec `const` (ex: `const primaryColor`)

## 🔄 Workflow Git

```bash
# Créer une nouvelle feature
git checkout -b feat/nom-de-la-feature

# Commit des changements
git add .
git commit -m "feat: description de la feature"

# Push et créer une PR
git push origin feat/nom-de-la-feature
```

## 📝 Todo

- [ ] Implémenter le Dashboard
- [ ] Connecter à l'API backend réelle
- [ ] Ajouter la gestion des erreurs réseau
- [ ] Implémenter la persistance de session (JWT)
- [ ] Ajouter des tests unitaires

## 🐛 Debug

Si l'app ne se connecte pas au backend :

1. Vérifie que le backend est actif : `curl http://localhost:8080/api/health/`
2. Vérifie `adb reverse` : `adb reverse --list`
3. Regarde les logs Flutter : cherche les erreurs Dio dans le terminal
4. Hot restart avec `R` (majuscule) dans le terminal Flutter
