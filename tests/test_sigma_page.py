"""Sigma's landing page: what its build must hold."""

import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

REPO = Path(__file__).resolve().parents[1]
PAGE = REPO / "page"
CATALOGUE = REPO / "manager" / "catalogue.json"


def build(out, *args, script=PAGE / "build.py"):
    r = subprocess.run([sys.executable, str(script), "--out", str(out), *map(str, args)], capture_output=True, text=True,
                       encoding="utf-8", env={**__import__("os").environ, "PYTHONIOENCODING": "utf-8"}, timeout=60)
    return r.returncode, r.stdout + r.stderr


@pytest.fixture(scope="module")
def site(tmp_path_factory):
    out = tmp_path_factory.mktemp("site")
    code, said = build(out)
    assert code == 0, said
    return out


def test_both_pages_say_the_catalogue_s_parts_and_version(site):
    cat = json.loads(CATALOGUE.read_text(encoding="utf-8"))
    ref = next(d for d in cat["distributions"] if d.get("brick") == "brain")["install"]["ref"]
    for name, lang in (("index.html", "fr"), ("en.html", "en")):
        text = (site / name).read_text(encoding="utf-8")
        assert f'<html lang="{lang}">' in text and ref in text
        for b in cat["bricks"]:
            assert f'id="b-{b["id"]}"' in text and b["labels"][lang]["role"].replace("'", "’") in text
        assert {v for v in re.findall(r"\bv(\d+\.\d+\.\d+)\b", text)} == {ref[1:]}
        assert "noindex" in text and 'class="ribbon"' in text  # a preview says so


def test_publication_waits_for_the_owner_s_gestures(tmp_path):
    waits = json.loads((PAGE / "waits.json").read_text(encoding="utf-8"))
    if any(w["done"] is not True for w in waits["waits"]):
        code, said = build(tmp_path / "refused", "--publish")
        assert code == 1 and "not ready to publish" in said and not (tmp_path / "refused").exists()
    # all done, in a copy of the folder: the preview's marks are gone
    copy = tmp_path / "copy"
    shutil.copytree(PAGE, copy, ignore=shutil.ignore_patterns("site"))
    for w in waits["waits"]:
        w["done"] = True
    (copy / "waits.json").write_text(json.dumps(waits), encoding="utf-8")
    code, said = build(tmp_path / "out", "--publish", "--catalogue", CATALOGUE, script=copy / "build.py")
    assert code == 0, said
    text = (tmp_path / "out" / "index.html").read_text(encoding="utf-8")
    assert "noindex" not in text and 'class="ribbon"' not in text


def test_no_font_without_its_licence(site):
    fonts = {p.stem for p in (site / "fonts").glob("*.woff2")}
    licences = {p.stem.removeprefix("OFL-") for p in (site / "fonts").glob("OFL-*.txt")}
    assert fonts and all(any(f.startswith(name) for name in licences) for f in fonts)


def test_a_part_s_new_state_stops_the_build(tmp_path):
    cat = json.loads(CATALOGUE.read_text(encoding="utf-8"))
    next(b for b in cat["bricks"] if b["id"] == "hub")["state"] = "available"
    (tmp_path / "c.json").write_text(json.dumps(cat), encoding="utf-8")
    code, said = build(tmp_path / "out", "--catalogue", tmp_path / "c.json")
    assert code == 1 and "read page.html again" in said


@pytest.mark.skipif(not shutil.which("node"), reason="node is not on this machine")
def test_the_questionnaire_never_offers_the_brain_without_agents(site):
    data = re.search(r'id="data">(.*?)</script>', (site / "en.html").read_text(encoding="utf-8"), re.S).group(1)
    js = ("const f=require(process.argv[1]),d=JSON.parse(process.argv[2]),o=[];for(const preset in d.presets)"
          "for(const agents of ['cloud','local','none'])for(const machines of ['one','some','server']){"
          "const s=f(d,{preset,agents,machines});o.push([preset,agents,machines,s.terms.map(p=>p.id),s.notes,s.team])}"
          "console.log(JSON.stringify(o))")
    r = subprocess.run(["node", "-e", js, str(site / "page.js"), data], capture_output=True, text=True, encoding="utf-8",
                       timeout=60)
    assert r.returncode == 0, r.stderr
    rows = json.loads(r.stdout)
    assert len(rows) == 45
    for preset, agents, machines, terms, notes, team in rows:
        assert terms and "lab" not in terms
        assert not (agents == "none" and "brain" in terms)
        assert machines == "one" or "mesh" in terms
        assert ("brain" in terms) != ("empty" in notes)
        assert team == (preset == "small-team" and agents != "none")
