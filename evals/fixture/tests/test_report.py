from shottrack.report import latest_versions


def test_latest_versions_keeps_newest_per_shot():
    renders = [
        {"shot": "sh010", "version": 1, "path": "a"},
        {"shot": "sh010", "version": 3, "path": "b"},
        {"shot": "sh020", "version": 2, "path": "c"},
    ]
    assert [r["path"] for r in latest_versions(renders)] == ["b", "c"]
