#!/bin/bash
# Script de restauration de la base de données de production depuis un backup.

# Couleurs pour le terminal
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Vérifier qu'un fichier de backup a été fourni en argument
if [ -z "$1" ]; then
  echo -e "${RED}❌ Erreur : Vous devez spécifier un fichier de backup.${NC}"
  echo ""
  echo "Usage: bash restore.sh <chemin_du_fichier_backup>"
  echo ""
  echo "Exemple: bash restore.sh backups/prod_db_backup_2025-10-10_14-30-00.sql"
  echo ""
  echo -e "${YELLOW}Fichiers de backup disponibles :${NC}"
  ls -1 backups/*.sql 2>/dev/null || echo "  (aucun backup trouvé dans le dossier backups/)"
  exit 1
fi

BACKUP_FILE=$1

# Vérifier que le fichier existe
if [ ! -f "$BACKUP_FILE" ]; then
  echo -e "${RED}❌ Erreur : Le fichier '$BACKUP_FILE' n'existe pas.${NC}"
  exit 1
fi

echo -e "${YELLOW}⚠️  ATTENTION : Cette opération va ÉCRASER toutes les données actuelles de la base de production !${NC}"
echo ""
read -p "Êtes-vous sûr de vouloir continuer ? (oui/non) : " CONFIRM

if [ "$CONFIRM" != "oui" ]; then
  echo -e "${YELLOW}Restauration annulée.${NC}"
  exit 0
fi

echo ""
echo -e "${YELLOW}🔄 Démarrage de la restauration...${NC}"

# Étape 1 : Arrêter le backend pour éviter les connexions actives
echo "  1️⃣  Arrêt du backend de production..."
docker compose -f docker-compose.prod.yml stop backend

# Étape 2 : Supprimer et recréer la base de données
echo "  2️⃣  Suppression et recréation de la base de données..."
# Terminer toutes les connexions actives à la base
docker compose -f docker-compose.prod.yml exec -T db psql -U postgres -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = 'timemanager_prod' AND pid <> pg_backend_pid();" > /dev/null 2>&1
docker compose -f docker-compose.prod.yml exec -T db psql -U postgres -c "DROP DATABASE IF EXISTS timemanager_prod;" > /dev/null 2>&1
docker compose -f docker-compose.prod.yml exec -T db psql -U postgres -c "CREATE DATABASE timemanager_prod;" > /dev/null 2>&1

# Étape 3 : Restaurer le backup
echo "  3️⃣  Restauration du backup..."
cat "$BACKUP_FILE" | docker compose -f docker-compose.prod.yml exec -T db psql -U postgres -d timemanager_prod > /dev/null 2>&1

# Vérifier si la restauration a réussi
if [ $? -eq 0 ]; then
  echo "  4️⃣  Redémarrage du backend..."
  docker compose -f docker-compose.prod.yml start backend > /dev/null 2>&1
  echo ""
  echo -e "${GREEN}✅ Restauration réussie !${NC}"
  echo -e "   Base de données restaurée depuis : ${GREEN}$BACKUP_FILE${NC}"
else
  echo ""
  echo -e "${RED}❌ Erreur lors de la restauration.${NC}"
  echo "  4️⃣  Redémarrage du backend..."
  docker compose -f docker-compose.prod.yml start backend > /dev/null 2>&1
  exit 1
fi
