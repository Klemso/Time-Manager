#!/bin/bash

# Attendre que PostgreSQL soit prêt
echo "Waiting for PostgreSQL..."
while ! nc -z $DB_HOST $DB_PORT; do
  sleep 0.1
done
echo "PostgreSQL started"

# Appliquer les migrations
echo "Applying database migrations..."
python manage.py migrate --noinput

# Créer un superutilisateur par défaut si nécessaire (optionnel)
# python manage.py createsuperuser --noinput --username admin --email admin@example.com || true

# Collecter les fichiers statiques
echo "Collecting static files..."
python manage.py collectstatic --noinput || true

# Démarrer le serveur
echo "Starting server..."
exec "$@"
