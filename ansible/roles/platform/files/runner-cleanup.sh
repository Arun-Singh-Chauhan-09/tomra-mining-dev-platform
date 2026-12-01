#!/usr/bin/env bash
# Frees disk on the build host when it gets low. C++ builds and Docker
# images fill disks quickly (see drills/02-runner-disk-full.md).
# Only acts below the threshold, so a healthy host keeps its caches warm.
set -euo pipefail

THRESHOLD_PCT="${THRESHOLD_PCT:-20}"   # act when less than this % is free

free_pct() { df --output=pcent / | tail -1 | tr -dc '0-9' | awk '{print 100 - $1}'; }

before=$(free_pct)
if (( before >= THRESHOLD_PCT )); then
  echo "$(date -Is) ${before}% free, nothing to do"
  exit 0
fi

echo "$(date -Is) only ${before}% free, cleaning"
# Stopped job containers and unused images/build cache older than 3 days.
# Volumes are NOT pruned: GitLab and Artifactory data live in volumes.
docker container prune -f --filter "until=72h"
docker image prune -af --filter "until=72h"
docker builder prune -af --filter "until=72h"

echo "$(date -Is) now $(free_pct)% free"
