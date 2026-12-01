# Drill 01 — Artifactory goes down

**Question:** if the artifact server dies, are developers blocked?

## Break it
```bash
cd /opt/devplatform/platform
docker compose stop artifactory
```
Then push a commit to a merge request, and push a tag `v1.0.1`.

## What should happen
| Signal | Expected |
|---|---|
| `ArtifactoryDown` alert | fires after ~2 min (probe + `for: 2m`) |
| MR pipeline | **passes**. Build and test never talk to Artifactory, by design |
| Tag pipeline | `publish:artifactory` fails after its infra retries; earlier jobs pass |
| Grafana "Service up" | Artifactory red, GitLab green |

## Fix
```bash
docker compose start artifactory
# wait for the probe to go green, then in GitLab: retry publish:artifactory
```
The release continues from the same tested package. Nothing is rebuilt.

## Result
_TODO: fill in after running: time until the alert fired, time to recover,
screenshots of the alert and the failed/retried job._

## What I learned
_TODO_
