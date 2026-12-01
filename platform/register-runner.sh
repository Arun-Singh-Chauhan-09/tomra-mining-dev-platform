#!/usr/bin/env bash
# Registers the Linux Docker runner with GitLab.
# Create the runner first in GitLab (Admin > CI/CD > Runners > New instance
# runner, tag "linux") and pass the glrt-... token it shows you.
set -euo pipefail

TOKEN="${1:?usage: register-runner.sh <glrt-token>}"
cd "$(dirname "$0")"

docker compose exec -T gitlab-runner gitlab-runner register \
  --non-interactive \
  --url "http://gitlab" \
  --token "$TOKEN" \
  --executor docker \
  --docker-image "alpine:3.20" \
  --docker-network-mode "devplatform_default" \
  --description "linux-docker-01"

# Expose runner metrics to Prometheus on :9252
docker compose exec -T gitlab-runner sh -c \
  "grep -q '^listen_address' /etc/gitlab-runner/config.toml || sed -i '1i listen_address = \":9252\"' /etc/gitlab-runner/config.toml"
docker compose restart gitlab-runner
echo "runner registered"
