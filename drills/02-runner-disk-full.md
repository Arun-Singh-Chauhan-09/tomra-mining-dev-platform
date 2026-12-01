# Drill 02 — Build host disk fills up

**Question:** do we notice before builds start failing with "No space left on device"?

## Break it
```bash
# Fill the disk until ~10% is free (adjust size to your VM)
df -h /
sudo fallocate -l 150G /var/tmp/drill-fill.img
df -h /
```
Run a pipeline.

## What should happen
| Signal | Expected |
|---|---|
| `RunnerDiskAlmostFull` alert | fires after 5 min under 15% free |
| Grafana "disk free" gauge | turns red |
| Pipeline | may fail in `build:linux` with a disk error. Visible in Loki: `{container=~".*runner.*"} \|= "no space"` |
| `runner-cleanup.sh` (hourly cron) | runs, but cannot remove our fill file. Correct: it only prunes Docker leftovers, never data volumes |

## Fix
```bash
sudo rm /var/tmp/drill-fill.img
sudo /usr/local/bin/runner-cleanup.sh   # run now instead of waiting for the cron
```
Retry the failed job.

## Result
_TODO: free % when the alert fired, how much the cleanup script freed on its own._

## What I learned
_TODO_
