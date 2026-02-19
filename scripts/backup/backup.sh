#!/bin/bash
# Script pour créer un backup de la base de données

# Dossier où seront stockés les backups
BACKUP_DIR="backups"
# Nom du fichier de backup avec la date et l'heure
DATE=$(date +"%Y-%m-%d_%H-%M-%S")
FILENAME="prod_db_backup_$DATE.sql"

# Créer le dossier de backup s'il n'existe pas
mkdir -p $BACKUP_DIR

# ✅ CORRECTION: Utiliser le bon nom de base de données (timemanager_dev, celle utilisée par Django)
docker exec timemanager_db pg_dump -U postgres -d timemanager_dev > "$BACKUP_DIR/$FILENAME"

# Vérifier si la commande a réussi
if [ $? -eq 0 ]; then
  echo "✅ Backup de la base de données créé avec succès :"
  echo "   -> $BACKUP_DIR/$FILENAME"
  ls -lh "$BACKUP_DIR/$FILENAME"
else
  echo "❌ Erreur lors de la création du backup."
  # Supprimer le fichier vide en cas d'erreur
  rm -f "$BACKUP_DIR/$FILENAME"
fi