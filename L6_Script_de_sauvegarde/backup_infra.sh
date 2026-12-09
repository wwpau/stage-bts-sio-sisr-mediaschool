#!/usr/bin/env bash
set -euo pipefail

DATE=$(date +%F_%H-%M)
BACKUP_HOST="192.168.40.40"
BACKUP_USER="root"
SSH_KEY="/root/.ssh/id_ed25519_backup"
LOG_FILE="/var/log/backup_infra.log"

echo "[$DATE] inicio del respaldo desde $(hostname)" | tee -a "$LOG_FILE"
tar -czf - /etc/bind/ | ssh -i "$SSH_KEY" -o StrictHostKeyChecking=accept-new "$BACKUP_USER@$BACKUP_HOST" "cat > /srv/backups/files/bind_$DATE.tar.gz" | tee -a "$LOG_FILE"
echo "[$DATE] Fin del respaldo" | tee -a "$LOG_FILE"
