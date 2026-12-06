from shottrack.importer import scan_once


def test_scan_once_finds_new_exr(tmp_path):
    (tmp_path / "a.exr").write_text("")
    (tmp_path / "b.txt").write_text("")
    assert scan_once(str(tmp_path), set()) == ["a.exr"]
