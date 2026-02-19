# Documentation du Pipeline CI/CD

Ce document fournit un aperçu détaillé du pipeline d'Intégration Continue et de Déploiement Continu (CI/CD) du projet. Le pipeline est défini dans `.github/workflows/ci.yml`.

## Vue d'ensemble

Le pipeline est conçu pour automatiser les tests, le linting, la compilation et les préparations au déploiement pour les applications Backend et Frontend.

- **Événements déclencheurs :**
  - **Push :** Se déclenche lors des poussées (commits) sur les branches `main` et `dev`.
  - **Pull Request :** Se déclenche lors des PR ciblant les branches `main` et `dev`.

- **Infrastructure :**
  - La plupart des jobs s'exécutent sur des runners `self-hosted` (auto-hébergés).
  - `iOS Build` s'exécute sur `macos-latest` (hébergé par GitHub).

- **Registre de Conteneurs :** `ghcr.io` (GitHub Container Registry).

---

## Détail des Jobs

### 1. Backend CI (`backend-ci`)
Ce job se concentre sur la qualité et la stabilité du code pour le backend Django.

- **Environnement :** Ubuntu (Self-hosted), Python 3.12, Service PostgreSQL 16.
- **Étapes :**
  1.  **Installation (Setup) :** Récupération du code (checkout), configuration de Python, création de l'environnement virtuel et installation des dépendances (`requirements-dev.txt`).
  2.  **Linting :** Exécute `flake8` pour vérifier le style et les erreurs de syntaxe.
      - *Condition d'échec :* Échoue lors d'erreurs critiques (E9, F63, F7, F82).
  3.  **Vérifications Django :** Exécute `python manage.py check` pour valider la configuration du projet.
  4.  **Migrations :** Exécute `python manage.py migrate` pour s'assurer de la validité du schéma de base de données.
  5.  **Tests :** Exécute `pytest` avec génération de couverture de code.
- **Artefacts produits :**
  - `backend-lint-logs` : Fichier de log des erreurs de linting (en cas d'échec).
  - `backend-django-check-log` : Log de la sortie des vérifications Django (en cas d'échec).
  - `backend-migration-log` : Log de la sortie des migrations (en cas d'échec).
  - `backend-coverage-report` : Répertoire du rapport de couverture HTML.
  - `backend-failed-test-logs` : Log des tests échoués (en cas d'échec).

### 2. Frontend CI (`frontend-ci`)
Ce job assure que le code frontend Flutter est sain.

- **Environnement :** Ubuntu (Self-hosted), Flutter 3.35.5 (Stable).
- **Étapes :**
  1.  **Installation (Setup) :** Récupération du code, installation de `xz-utils` (si manquant), configuration de Flutter et installation des dépendances (`flutter pub get`).
  2.  **Analyse :** Exécute `flutter analyze` pour vérifier les problèmes de code Dart.
  3.  **Tests :** (Actuellement désactivés/commentés dans le workflow).
- **Artefacts produits :**
  - `frontend-analysis-logs` : Fichier de log des problèmes d'analyse (si trouvés).
- **Sections ignorées :**
  - `flutter test` est actuellement commenté.

### 3. Android Build (`android-build`)
Compile l'application Android destinée à la release.

- **Condition :** S'exécute uniquement sur les événements de `push`. Dépend du succès de `frontend-ci`.
- **Environnement :** Ubuntu (Self-hosted), Java 17, Android SDK API 34.
- **Étapes :**
  1.  **Installation (Setup) :** Configuration de Java, outils en ligne de commande Android SDK, licences, et Flutter.
  2.  **Build :** Exécute `flutter build apk --release`.
- **Artefacts produits :**
  - `android-release-apk` : Le fichier `.apk` compilé.

### 4. iOS Build (`ios-build`)
Compile le bundle de l'application iOS.

- **Condition :** S'exécute uniquement sur les événements de `push`. Dépend du succès de `frontend-ci`.
- **Environnement :** macOS (latest), Flutter 3.35.5.
- **Étapes :**
  1.  **Installation (Setup) :** Configuration de Flutter et des dépendances.
  2.  **Build :** Exécute `flutter build ios --release --no-codesign`.
     - *Note :* `--no-codesign` est utilisé pour permettre la compilation sans certificats Apple Developer dans l'environnement CI.
- **Artefacts produits :**
  - `ios-app` : Le bundle `Runner.app` compilé.

### 5. Build Docker Images (`build-docker-images`)
Compile les images Docker prêtes pour la production et les pousse vers le registre de conteneurs.

- **Condition :** S'exécute uniquement sur les événements de `push`. Dépend du succès de `backend-ci` et `frontend-ci`.
- **Environnement :** Ubuntu (Self-hosted), Docker.
- **Étapes :**
  1.  **Login :** Authentification auprès de `ghcr.io`.
  2.  **Métadonnées :** Extraction des tags et labels (ex: nom de branche, sha).
  3.  **Build & Push (Backend) :** Compile `backend/Dockerfile.prod` et pousse vers `ghcr.io/<owner>/backend`.
  4.  **Build & Push (Frontend) :** Compile `frontend/Dockerfile.prod` et pousse vers `ghcr.io/<owner>/frontend`.
  5.  **Export d'Image (Branche Main Uniquement) :**
      - Si sur la branche `main`, tire la dernière image backend et la sauvegarde en tant que fichier `.tar`.
- **Artefacts produits :**
  - `backend-docker-image` : Une archive tar (`backend_latest.tar`) de l'image docker backend (Uniquement sur la branche `main`).

---

## Tableau Récapitulatif des Artefacts

| Job | Nom de l'Artefact | Condition | Description |
| :--- | :--- | :--- | :--- |
| **Backend CI** | `backend-lint-logs` | En cas d'échec | Logs d'erreurs Flake8 |
| | `backend-django-check-log` | En cas d'échec | Sortie des vérifications Django |
| | `backend-migration-log` | En cas d'échec | Logs des migrations de base de données |
| | `backend-coverage-report` | Toujours | Site du rapport de couverture HTML |
| | `backend-failed-test-logs` | En cas d'échec | Logs des échecs Pytest |
| **Frontend CI** | `frontend-analysis-logs` | En cas de problème | Avertissements/Erreurs Flutter analyze |
| **Android Build** | `android-release-apk` | Sur Push | APK Release Android |
| **iOS Build** | `ios-app` | Sur Push | Bundle d'App iOS (`.app`) |
| **Docker Build** | `backend-docker-image` | Sur Push (Main) | Archive Tar de l'Image Docker Backend |
