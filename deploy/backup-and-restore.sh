#!/usr/bin/env bash
# CINEFLOW Encrypted Daily Backup & Off-Site Sync Script
set -euo pipefail

TIMESTAMP=$(date -u +"%Y%m%dT%H%M%SZ")
BACKUP_DIR="/var/backups/cineflow"
DB_NAME="${DB_DATABASE:-cineflow}"
DB_USER="${DB_USERNAME:-root}"
GPG_RECIPIENT="${BACKUP_GPG_RECIPIENT:-ops@cineflow.example.com}"

mkdir -p "${BACKUP_DIR}"
DUMP_FILE="${BACKUP_DIR}/cineflow_${TIMESTAMP}.sql.gz"
ENC_FILE="${DUMP_FILE}.gpg"

echo "[${TIMESTAMP}] Starting atomic MySQL backup..."
mysqldump --single-transaction --routines --triggers -u "${DB_USER}" "${DB_NAME}" | gzip > "${DUMP_FILE}"

echo "[${TIMESTAMP}] Encrypting backup..."
gpg --batch --yes --trust-model always --encrypt --recipient "${GPG_RECIPIENT}" --output "${ENC_FILE}" "${DUMP_FILE}"
rm -f "${DUMP_FILE}"

# Retain local encrypted backups for 14 days
find "${BACKUP_DIR}" -name "*.sql.gz.gpg" -mtime +14 -delete

echo "[${TIMESTAMP}] Backup complete: ${ENC_FILE}"
# Example off-site sync: aws s3 cp "${ENC_FILE}" s3://cineflow-offsite-backups/db/
