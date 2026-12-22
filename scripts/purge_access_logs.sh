#!/bin/sh
# Supprime les journaux d'accès de nginx de plus de LOG_RETENTION_DAYS jours (183 = six mois).
# Lancé chaque jour par cron_scheduler.sh ; sans effet si le dossier n'est pas monté.

LOG_DIR="${ACCESS_LOG_DIR:-/var/log/ausoleil}"
DAYS="${LOG_RETENTION_DAYS:-183}"

[ -d "$LOG_DIR" ] || exit 0
COUNT=$(find "$LOG_DIR" -type f -name 'access-*.log' -mtime +"$DAYS" | wc -l)
find "$LOG_DIR" -type f -name 'access-*.log' -mtime +"$DAYS" -delete
echo "[scheduler] journaux d'accès : $COUNT fichier(s) de plus de $DAYS jours supprimé(s)"
