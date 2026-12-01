#!/usr/bin/env bash
# Restores GitLab from a backup folder made by backup.sh and prints how long
# it took (our measured RTO). Used in drills/03-restore-gitlab.md.
#
# usage: restore-gitlab.sh /srv/backups/20261201-020000
set -euo pipefail

SRC="${1:?usage: restore-gitlab.sh <backup-folder>}"
COMPOSE_DIR="${COMPOSE_DIR:-/opt/devplatform/platform}"
START=$(date +%s)

cd "$SRC" && sha256sum --quiet -c SHA256SUMS
echo "checksums OK"

ARCHIVE=$(find "$SRC/gitlab" -maxdepth 1 -name '*_gitlab_backup.tar' | sort | tail -n 1)
[[ -n "$ARCHIVE" ]] || { echo "no GitLab archive in $SRC/gitlab"; exit 1; }
BACKUP_ID=$(basename "$ARCHIVE" _gitlab_backup.tar)

cd "$COMPOSE_DIR"
docker compose cp "$ARCHIVE" gitlab:/var/opt/gitlab/backups/
docker compose exec -T gitlab chown git:git "/var/opt/gitlab/backups/$(basename "$ARCHIVE")"

# Secrets first: the DB restore is useless without the matching keys
docker compose cp "$SRC/gitlab/gitlab-secrets.json" gitlab:/etc/gitlab/gitlab-secrets.json

docker compose exec -T gitlab gitlab-ctl stop puma
docker compose exec -T gitlab gitlab-ctl stop sidekiq
docker compose exec -T gitlab gitlab-backup restore BACKUP="$BACKUP_ID" force=yes
docker compose restart gitlab

echo "waiting for GitLab to become ready..."
until docker compose exec -T gitlab curl -fsS http://localhost/-/readiness > /dev/null 2>&1; do
  sleep 10
done
docker compose exec -T gitlab gitlab-rake gitlab:check SANITIZE=true

END=$(date +%s)
echo "restore finished in $(( (END - START) / 60 )) min $(( (END - START) % 60 )) s"
