"""GitLab pipeline health exporter.

Answers the developer-experience questions the built-in metrics don't:
"how often do our pipelines fail?" and "how long do developers wait?".
Every POLL_SECONDS it reads the last N pipelines of each project from the
GitLab API and exposes them as Prometheus metrics on :9105.

Only needs a token with read_api scope.
"""

from __future__ import annotations

import json
import logging
import os
import statistics
import time
import urllib.request
from collections.abc import Iterable

LOG = logging.getLogger("pipeline_exporter")

FINISHED = {"success", "failed"}  # canceled/skipped/running are ignored


def summarize(pipelines: Iterable[dict]) -> dict:
    """Turns a list of GitLab pipeline objects into the numbers we export.

    Pure function (no network), so it is what the unit tests cover.
    """
    finished = [p for p in pipelines if p.get("status") in FINISHED]
    failed = sum(1 for p in finished if p["status"] == "failed")
    durations = [p["duration"] for p in finished if p.get("duration")]
    return {
        "recent_total": len(finished),
        "failed": failed,
        "failure_ratio": (failed / len(finished)) if finished else 0.0,
        "duration_median": statistics.median(durations) if durations else 0.0,
    }


class GitLabClient:
    def __init__(self, base_url: str, token: str, timeout: float = 10.0):
        self.base_url = base_url.rstrip("/")
        self.token = token
        self.timeout = timeout

    def _get(self, path: str):
        req = urllib.request.Request(
            f"{self.base_url}/api/v4{path}", headers={"PRIVATE-TOKEN": self.token}
        )
        with urllib.request.urlopen(req, timeout=self.timeout) as resp:
            return json.load(resp)

    def recent_pipelines(self, project_id: str, limit: int) -> list[dict]:
        # The list endpoint has no duration, so fetch each pipeline's detail.
        listing = self._get(f"/projects/{project_id}/pipelines?per_page={limit}&order_by=id&sort=desc")
        return [self._get(f"/projects/{project_id}/pipelines/{p['id']}") for p in listing]


def main() -> None:
    from prometheus_client import Gauge, start_http_server

    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    client = GitLabClient(os.environ["GITLAB_URL"], os.environ["GITLAB_TOKEN"])
    projects = [p.strip() for p in os.environ.get("GITLAB_PROJECTS", "").split(",") if p.strip()]
    limit = int(os.environ.get("PIPELINE_WINDOW", "20"))
    poll = int(os.environ.get("POLL_SECONDS", "60"))

    g_total = Gauge("gitlab_pipelines_recent_total", "Finished pipelines in the window", ["project"])
    g_ratio = Gauge("gitlab_pipelines_failure_ratio", "Share of failed pipelines in the window", ["project"])
    g_median = Gauge("gitlab_pipeline_duration_median_seconds", "Median pipeline duration", ["project"])
    g_up = Gauge("gitlab_pipeline_exporter_scrape_success", "1 if the last GitLab API read worked", ["project"])

    start_http_server(9105)
    LOG.info("serving metrics on :9105 for projects %s", projects)

    while True:
        for project in projects:
            try:
                s = summarize(client.recent_pipelines(project, limit))
                g_total.labels(project).set(s["recent_total"])
                g_ratio.labels(project).set(s["failure_ratio"])
                g_median.labels(project).set(s["duration_median"])
                g_up.labels(project).set(1)
            except Exception:  # keep serving old values; the up metric shows the problem
                LOG.exception("reading project %s failed", project)
                g_up.labels(project).set(0)
        time.sleep(poll)


if __name__ == "__main__":
    main()
