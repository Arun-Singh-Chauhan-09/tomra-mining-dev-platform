# Drill 03 — Restore GitLab from backup

**Question:** a backup nobody has restored is only a hope. Can we restore, and how long does it take (RTO)?

## Prepare
1. Create a project, push some commits, run a pipeline, add a masked CI variable.
2. Run the backup by hand: `sudo /opt/devplatform/backup/backup.sh`
3. Check the `BackupStale` alert is **not** firing and "Hours since last backup" shows ~0.

## Break it (this deletes GitLab's data, test VM only)
```bash
cd /opt/devplatform/platform
docker compose rm -sf gitlab
docker volume rm devplatform_gitlab-data devplatform_gitlab-config
docker compose up -d gitlab    # empty GitLab
```

## Restore
```bash
sudo COMPOSE_DIR=/opt/devplatform/platform \
  /opt/devplatform/backup/restore-gitlab.sh /srv/backups/<latest-folder>
```

## Check
- Project, commits and pipeline history are back
- The masked CI variable can still be read by a job. This proves `gitlab-secrets.json` was restored too
- `gitlab:check` output has no errors

## Result
_TODO: RTO printed by the script, backup size, any manual step needed._

## What I learned
_TODO_
