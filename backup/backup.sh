#!/usr/bin/env bash
# Nightly backup of the dev platform (installed as a cron job by Ansible).
#
#  - GitLab: official `gitlab-backup create` (repos, DB, uploads, CI data)
#    plus gitlab-secrets.json and gitlab.rb, which the backup does NOT contain.
#    Without the secrets file, CI variables and 2FA cannot be decrypted.
#  - Artifactory: CE has no hot-backup API we rely on, so it is stopped for
#    a minute at 02:00 and its volume is archived. Trade-off accepted for a
#    dev platform; documented in the README.
#
# On success it writes a timestamp metric that Prometheus alerts on.
set -euo pipefail

COMPOSE_DIR="${COMPOSE_DIR:-/opt/devplatform/platform}"
BACKUP_DIR="${BACKUP_DIR:-/srv/backups}"
KEEP_DAYS="${KEEP_DAYS:-7}"
TEXTFILE_DIR="${TEXTFILE_DIR:-/var/lib/node_exporter/textfile}"
STAMP="$(date +%Y%m%d-%H%M%S)"
DEST="$BACKUP_DIR/$STAMP"

log() { echo "$(date -Is) $*"; }

mkdir -p "$DEST"
cd "$COMPOSE_DIR"

log "GitLab: creating application backup"
docker compose exec -T gitlab gitlab-backup create STRATEGY=copy SKIP=registry
docker compose cp gitlab:/var/opt/gitlab/backups/. "$DEST/gitlab/"
docker compose cp gitlab:/etc/gitlab/gitlab-secrets.json "$DEST/gitlab/"
docker compose cp gitlab:/etc/gitlab/gitlab.rb "$DEST/gitlab/"
# Keep only the newest archive inside the container; history lives in $BACKUP_DIR
docker compose exec -T gitlab sh -c 'ls -t /var/opt/gitlab/backups/*.tar | tail -n +2 | xargs -r rm -f'

log "Artifactory: short stop for a consistent copy"
docker compose stop artifactory
trap 'docker compose start artifactory' EXIT
docker run --rm \
  -v devplatform_artifactory-data:/data:ro \
  -v "$DEST":/backup \
  alpine:3.20 tar czf /backup/artifactory-data.tgz -C /data .
docker compose start artifactory
trap - EXIT

log "Checksums"
SUMS_TMP="$(mktemp)"
(cd "$DEST" && find . -type f -exec sha256sum {} +) > "$SUMS_TMP"
mv "$SUMS_TMP" "$DEST/SHA256SUMS"

if [[ -n "${BACKUP_REMOTE:-}" ]]; then
  log "Copying off-host to $BACKUP_REMOTE"
  rsync -a "$DEST" "$BACKUP_REMOTE/"
fi

log "Retention: deleting backups older than $KEEP_DAYS days"
find "$BACKUP_DIR" -mindepth 1 -maxdepth 1 -type d -mtime +"$KEEP_DAYS" -exec rm -rf {} +

# Atomic write so Prometheus never reads a half-written file
mkdir -p "$TEXTFILE_DIR"
printf 'devplatform_backup_last_success_timestamp_seconds %s\n' "$(date +%s)" > "$TEXTFILE_DIR/backup.prom.tmp"
mv "$TEXTFILE_DIR/backup.prom.tmp" "$TEXTFILE_DIR/backup.prom"

log "Backup finished: $DEST ($(du -sh "$DEST" | cut -f1))"
