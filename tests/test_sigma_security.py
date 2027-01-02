"""The blank list of security controls: blank, whole, and not edited by hand."""

import importlib.util
import json
from pathlib import Path

import pytest

SECURITY = Path(__file__).resolve().parents[1] / "security"
spec = importlib.util.spec_from_file_location("sigma_security_render", SECURITY / "render.py")
render = importlib.util.module_from_spec(spec)
spec.loader.exec_module(render)


@pytest.fixture
def doc():
    return json.loads((SECURITY / "controls.json").read_text(encoding="utf-8"))


def test_the_list_is_blank(doc):
    """No answer, no proof, no way to check that would speak of somebody's own set-up."""
    assert set(doc) == {"format", "date", "level_rule_fr", "levels", "targets", "families", "standards", "controls",
                        "sha256"}
    for control in doc["controls"]:
        assert set(control) == {"id", "family", "target", "level", "control_fr", "refs", "state"}
        assert control["state"] == "unknown"


def test_every_control_is_once_on_the_page(doc):
    page = (SECURITY / "controles.md").read_text(encoding="utf-8")
    ids = [c["id"] for c in doc["controls"]]
    assert len(ids) == len(set(ids))
    assert all(page.count(f"- [ ] `{i}` ") == 1 for i in ids)


def test_the_readme_counts_right(doc):
    readme = (SECURITY / "README.md").read_text(encoding="utf-8")
    assert f"{len(doc['controls'])} points" in readme
    for level in doc["levels"]:
        row = next(line for line in readme.splitlines() if line.startswith(f"| {level['id']} {level['name_fr']} "))
        assert row.endswith(f"| {sum(c['level'] == level['id'] for c in doc['controls'])} |")


def test_both_files_are_as_produced():
    assert render.main(["--check"]) == 0


def test_an_edit_by_hand_is_seen(tmp_path, monkeypatch, doc):
    doc["controls"][0]["control_fr"] += " Et plus."
    (tmp_path / "controls.json").write_text(json.dumps(doc), encoding="utf-8")
    monkeypatch.setattr(render, "LIST", tmp_path / "controls.json")
    assert render.main(["--check"]) == 1
