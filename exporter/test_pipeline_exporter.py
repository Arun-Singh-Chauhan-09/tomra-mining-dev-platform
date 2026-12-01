from pipeline_exporter import summarize


def test_counts_only_finished_pipelines():
    s = summarize(
        [
            {"status": "success", "duration": 100},
            {"status": "failed", "duration": 300},
            {"status": "running", "duration": None},
            {"status": "canceled", "duration": 5},
        ]
    )
    assert s["recent_total"] == 2
    assert s["failed"] == 1
    assert s["failure_ratio"] == 0.5
    assert s["duration_median"] == 200


def test_empty_window_is_not_an_error():
    s = summarize([])
    assert s == {"recent_total": 0, "failed": 0, "failure_ratio": 0.0, "duration_median": 0.0}


def test_missing_duration_is_skipped():
    s = summarize([{"status": "success"}, {"status": "success", "duration": 60}])
    assert s["recent_total"] == 2
    assert s["duration_median"] == 60
