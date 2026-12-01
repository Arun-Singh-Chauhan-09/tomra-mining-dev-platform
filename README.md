# tomra-mining-dev-platform

A self-hosted **development platform for a C++ product team**: source control
and CI (GitLab), artifact management (Artifactory), Linux **and** Windows build
runners, monitoring, backups, and failure drills.

I built it as a proof of work for the **DevOps Engineer role at TOMRA Mining
(Wedel)**. It targets the parts of the job description I had least hands-on
experience with: Artifactory, C++ build workflows, Windows runners/PowerShell,
virtualised infrastructure and backups of development infrastructure.

> **Not affiliated with TOMRA.** No TOMRA code or data is used. The "product"
> is a toy ore/waste classifier I wrote so the platform has something real to
> build, test, package and release.

![ci](https://github.com/Arun-Singh-Chauhan-09/tomra-mining-dev-platform/actions/workflows/ci.yml/badge.svg)

## What it looks like

```
              Proxmox (terraform/proxmox)
 ┌───────────────────────────────────────────────┐   ┌──────────────────────┐
 │ devplatform-01  Ubuntu 24.04 (ansible/)       │   │ winrunner-01         │
 │                                               │   │ Windows Server 2022  │
 │  GitLab CE ──── Linux runner (Docker)         │◄──┤ GitLab runner (pwsh) │
 │     │                                         │   │ MSVC + CMake         │
 │     └── release tag ──► Artifactory C/C++ CE  │   │ (windows/*.ps1)      │
 │                         (Conan packages)      │   └──────────────────────┘
 │                                               │
 │  Prometheus ◄─ node, runner, GitLab, blackbox,│
 │      │          pipeline-exporter (Python)    │
 │      ├─► Alertmanager ─► team channel         │
 │  Loki ◄─ Alloy (all container logs)           │
 │  Grafana: one "Dev Platform Overview" board   │
 │                                               │
 │  02:00 cron: backup.sh ─► /srv/backups (+rsync│
 │              off-host) ─► backup metric       │
 └───────────────────────────────────────────────┘
```

## Repository layout

| Path | What it is |
|---|---|
| `classifier/` | C++17 library + CLI, CMake build, unit tests, golden-dataset regression test, Conan 2 recipe |
| `.gitlab-ci.yml` | Main pipeline: lint, build + test on **Linux (GCC)** and **Windows (MSVC)**, Conan package, publish to Artifactory on tags |
| `.github/workflows/ci.yml` | Public mirror of the checks so the build is visible on GitHub (Ubuntu + Windows matrix) |
| `platform/` | Docker Compose stack: GitLab, runner, Artifactory, Prometheus, Alertmanager, blackbox, node-exporter, Loki, Alloy, Grafana |
| `exporter/` | Python exporter: pipeline failure ratio and median duration per project (developer-experience metrics) |
| `ansible/` | Turns a fresh Ubuntu VM into the platform host: hardening, firewall, Docker, stack, cleanup + backup crons |
| `windows/` | PowerShell: set up the Windows build runner; clean old builds when disk is low |
| `terraform/proxmox/` | The two VMs on Proxmox (bpg/proxmox provider) |
| `backup/` | Nightly backup of GitLab + Artifactory, and a timed GitLab restore |
| `drills/` | Four failure drills with expected signals and fixes |

## Design decisions

1. **Build and test never depend on Artifactory.** Only the release stage
   publishes. An Artifactory outage blocks releases, not developers ([drill 01](drills/01-artifactory-down.md)).
2. **Every change builds on both compilers.** GCC and MSVC disagree on
   warnings and headers; finding that in the MR is cheaper than at release.
   Warnings are errors on both.
3. **A golden dataset protects behaviour, not just code.** Unit tests check
   single cases; the golden test checks that a recorded set of readings still
   gives the same ore/waste counts ([drill 04](drills/04-bad-release.md)).
4. **Retries only for infrastructure failures** (`runner_system_failure`,
   `api_failure`, ...). A flaky *test* must stay visible, not be retried away.
5. **Backups include `gitlab-secrets.json`.** The GitLab backup archive does not
   contain it, and without it CI variables cannot be decrypted after a restore.
   The restore is measured, not assumed ([drill 03](drills/03-restore-gitlab.md)).
6. **Artifactory is stopped for about a minute at 02:00 for a consistent copy.**
   Acceptable for a dev platform at night; a bigger team would use Artifactory's
   own backup or a filestore snapshot instead.
7. **Measure developer experience.** Uptime alone doesn't say if developers
   are happy. The exporter tracks how often pipelines fail and how long people
   wait, and alerts when more than 30% of recent pipelines fail.

## Run it

**Locally, the C++ part only** (any OS with CMake and a C++17 compiler):
```bash
cmake -S classifier -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build --config Release
ctest --test-dir build -C Release --output-on-failure
./build/oresort-cli classifier/data/golden_particles.csv
```

**The full platform** (one VM with ~16 GB RAM):
```bash
# 1. VMs (optional, if you have Proxmox)
cd terraform/proxmox && terraform init && terraform apply
# 2. Host setup
ansible-galaxy collection install -r ansible/requirements.yml
cp ansible/inventory.example.ini ansible/inventory.ini     # edit the IP
ansible-playbook -i ansible/inventory.ini ansible/site.yml # first run fails until .env exists
# 3. On the host: create /opt/devplatform/platform/.env from .env.example, rerun step 2
# 4. Register the Linux runner (token from GitLab > Admin > Runners, tag "linux")
/opt/devplatform/platform/register-runner.sh glrt-xxxx
# 5. On the Windows VM (elevated pwsh), tag "windows"
.\windows\Setup-WindowsRunner.ps1 -GitLabUrl http://gitlab.local:8080 -RunnerToken glrt-yyyy
```
In GitLab, add masked CI/CD variables `ARTIFACTORY_URL`, `ARTIFACTORY_USER`,
`ARTIFACTORY_TOKEN`, and create a local Conan repository `conan-local` in Artifactory.

| Service | URL |
|---|---|
| GitLab | http://&lt;host&gt;:8080 |
| Artifactory | http://&lt;host&gt;:8082 |
| Grafana | http://&lt;host&gt;:3000 |
| Prometheus | http://&lt;host&gt;:9090 |

## Security basics

- SSH keys only, no root login, firewall limited to the office network (`ansible/roles/common`)
- Secrets only in `.env` (git-ignored) and masked GitLab variables; the Proxmox token only in `TF_VAR_` environment
- Exporter uses a `read_api` token and runs as a non-root user
- Container logs size-limited so they cannot fill the disk
- Image versions pinned in `.env`, updated deliberately

## Status

| Part | State |
|---|---|
| C++ build + tests (Linux + Windows) | runs in GitHub Actions |
| Exporter unit tests, shellcheck, terraform validate, ansible syntax, PSScriptAnalyzer | runs in GitHub Actions |
| Full stack on a VM + drills | in progress. Results go into each drill's _Result_ section |

## What I would add next

- Conan **remote** + **virtual** repos in Artifactory, so third-party C++
  dependencies are cached internally (faster builds, works offline)
- `ccache` on both runners to cut C++ rebuild time
- Runner autoscaling for build peaks before releases
- A small GPU or data-processing runner for ML/image-processing jobs
