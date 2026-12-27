"""Sigma's Manager, first slice, and its public catalogue v0: manager/.

The Manager is run as a stranger's would be, under the PowerShell this machine has (Windows PowerShell on Windows,
pwsh elsewhere; skipped where there is none), against the real catalogue for the plans and against a fake part (a
local git repository with a tag and a stub installer) for the applies. Nothing is installed on the machine: the
part's home, the Manager's own folder, the clone and the brain's folder are all under tmp_path.
"""

import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

import pytest

REPO = Path(__file__).resolve().parents[1]
TRIAL = REPO / "manager"
MANAGER = TRIAL / "manager.ps1"
CATALOGUE = TRIAL / "catalogue.json"
WINDOWS = os.name == "nt"
SHELL = shutil.which("powershell") if WINDOWS else shutil.which("pwsh")
needs_shell = pytest.mark.skipif(SHELL is None, reason="no PowerShell on this machine")
PARTS = ["brain", "hub", "apps", "mesh", "lab"]
PUBLIC = ["home-desk", "agent-pilot", "workshop", "homelab", "small-team"]

FACTS = {
    "windows": {"os": "windows", "arch": "amd64", "cpu_cores": 8, "memory_gb": 15.9, "disk_free_gb": 200, "gpu": None,
                "display": True, "root": False, "git": "2.47.1", "python": "3.12.10", "python_venv": True,
                "winget": "1.30", "pkg": None, "container_runtime": None},
    "windows-bare": {"os": "windows", "arch": "amd64", "display": True, "root": False, "git": None, "python": None,
                     "python_venv": False, "winget": "1.30", "pkg": None},
    "windows-no-winget": {"os": "windows", "arch": "amd64", "display": True, "root": False, "git": None,
                          "python": "3.9.1", "python_venv": True, "winget": None, "pkg": None},
    "linux-user": {"os": "linux", "arch": "amd64", "display": False, "root": False, "git": None, "python": "3.12.3",
                   "python_venv": False, "winget": None, "pkg": "apt-get"},
    "linux-root": {"os": "linux", "arch": "amd64", "display": False, "root": True, "git": None, "python": None,
                   "python_venv": False, "winget": None, "pkg": "apt-get"},
    "linux-root-dnf": {"os": "linux", "arch": "amd64", "display": False, "root": True, "git": None, "python": None,
                       "python_venv": False, "winget": None, "pkg": "dnf"},
}


def own_git(tmp_path):
    """A git configuration of the test's own, in place of the machine's global one: the scratch repositories must not
    depend on it (a machine that signs every commit makes git wait on a passphrase nobody types)."""
    cfg = tmp_path / "gitconfig"
    if not cfg.exists():
        cfg.write_text("[user]\n\tname = Ada Example\n\temail = ada@example.invalid\n[commit]\n\tgpgsign = false\n"
                       "[tag]\n\tgpgsign = false\n", encoding="utf-8")
    return {"GIT_CONFIG_GLOBAL": str(cfg)}


def manager(tmp_path, *args, facts="windows", catalogue=None, env=None, lang="en"):
    """One run of the Manager: (exit code, stdout, stderr). Its own folder is tmp_path/sigma, never the home's."""
    facts_file = tmp_path / f"facts-{facts}.json"
    facts_file.write_text(json.dumps(FACTS[facts]), encoding="utf-8")
    cmd = [SHELL, "-NoProfile"] + (["-ExecutionPolicy", "Bypass"] if WINDOWS else []) + ["-File", str(MANAGER)]
    cmd += ["-Lang", lang, "-Facts", str(facts_file)]
    if catalogue:
        cmd += ["-Catalogue", str(catalogue)]
    cmd += [str(a) for a in args]
    run_env = dict(os.environ, SIGMA_HOME=str(tmp_path / "sigma"), GIT_AUTHOR_NAME="Ada Example",
                   GIT_AUTHOR_EMAIL="ada@example.invalid", GIT_COMMITTER_NAME="Ada Example",
                   GIT_COMMITTER_EMAIL="ada@example.invalid", **own_git(tmp_path))
    run_env.update(env or {})
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", env=run_env,
                       stdin=subprocess.DEVNULL, timeout=300, cwd=tmp_path)
    return r.returncode, r.stdout, r.stderr


def report(tmp_path, *args, **kw):
    code, out, err = manager(tmp_path, *args, "-Json", **kw)
    return code, json.loads(out.strip().splitlines()[-1]), err


def catalogue():
    return json.loads(CATALOGUE.read_text(encoding="utf-8"))


def expected_sum(cat, preset, agents, machines):
    """The questionnaire's rule, computed from the catalogue alone: what the Manager must answer."""
    presets = {p["id"]: p for p in cat["presets"] if p.get("audience") == "public"}
    p = presets[preset]
    shown = presets[p["without_agents"]] if agents == "none" and p.get("without_agents") else p
    terms = list(shown["parts"]) + (list(shown["parts_with_agents"]) if agents != "none" else [])
    if machines != "one":
        terms += cat["rules"]["several_machines_add"]
    return [x for x in cat["rules"]["order"] if x in terms]


# ---------------------------------------------------------------- the files


def test_the_scripts_are_ascii():
    """A BOM-less script read by Windows PowerShell 5.1 is read as ANSI: every text with an accent lives in the
    texts file or the catalogue."""
    for name in ("manager.ps1", "manager.sh", "proof/from-nothing.sh", "proof/windows-new-account.ps1"):
        data = (TRIAL / name).read_bytes()
        assert not data.startswith(b"\xef\xbb\xbf"), f"{name}: a byte order mark"
        bad = [i for i, b in enumerate(data) if b > 126 or (b < 32 and b not in (9, 10, 13))]
        assert not bad, f"{name}: a byte outside ASCII at offset {bad[0]}"
        if name.endswith(".sh"):
            assert b"\r\n" not in data, f"{name}: CRLF line ends break a POSIX shell"


def test_the_texts_hold_the_same_keys_in_both_languages():
    texts = json.loads((TRIAL / "manager.texts.json").read_text(encoding="utf-8"))
    assert set(texts["fr"]) == set(texts["en"])
    script = MANAGER.read_text(encoding="ascii")
    used = set()
    for chunk in script.split("T '")[1:]:
        used.add(chunk.split("'", 1)[0])
    missing = {k for k in used if k and k not in texts["en"]}
    assert not missing, f"keys the script asks for and the texts file lacks: {sorted(missing)}"


# ---------------------------------------------------------------- the catalogue


def test_the_catalogue_holds_the_parts_their_states_and_the_public_presets():
    cat = catalogue()
    assert cat["schema"] == "catalogue/v1"
    assert [b["id"] for b in cat["bricks"]] == PARTS
    states = {b["id"]: b["state"] for b in cat["bricks"]}
    assert states == {"brain": "available", "hub": "preparation", "apps": "preparation", "mesh": "planned",
                      "lab": "private"}
    for b in cat["bricks"]:
        assert set(b["labels"]) == {"fr", "en"} and {"name", "short", "role", "now"} <= set(b["labels"]["fr"])
    public = [p for p in cat["presets"] if p.get("audience") == "public"]
    assert [p["id"] for p in public] == PUBLIC
    assert all(p["kind"] == "persona" and p["modules"] == [] for p in public)
    assert {p["id"] for p in cat["presets"] if p.get("kind") == "base"} == {"lite", "default", "recommended"}
    # the engine's modules belong to the part that ships them, under neutral names (never a registry's ids)
    assert cat["modules"] and all(m["brick"] == "brain" for m in cat["modules"])
    assert "rules" in {m["id"] for m in cat["modules"]}


def test_an_available_part_installs_the_version_the_engine_emitted():
    cat = catalogue()
    dists = {d["id"]: d for d in cat["distributions"]}
    for b in cat["bricks"]:
        if b["state"] != "available":
            assert "distribution" not in b
            continue
        d = dists[b["distribution"]]
        install = d["install"]
        assert install["ref"] == "v" + d["version"], "the signed tag is the emitted version's, never typed by hand"
        assert install["repo"].startswith("https://") and install["plan"] and install["apply"]
        assert install["apply"][:len(install["plan"])] == install["plan"], "the apply is the plan plus a switch"
        assert d["brick"] == b["id"] and set(d["commands"]) >= {"update", "verify", "uninstall"}


def test_the_bootstrap_names_the_engine_the_catalogue_installs():
    """The catalogue's engine version follows the emitting engine (produce.py); the bootstrap's note on where its
    PowerShell pin comes from is moved by hand with it."""
    version = next(d for d in catalogue()["distributions"] if d["id"] == "base")["version"]
    assert f"pins at v{version} " in (TRIAL / "manager.sh").read_text(encoding="ascii")


def test_brain_catalogue_validate_accepts_the_catalogue():
    pytest.importorskip("brain")
    r = subprocess.run([sys.executable, "-m", "brain", "catalogue", "validate", str(CATALOGUE)], capture_output=True,
                       text=True, encoding="utf-8", errors="replace", timeout=120)
    assert r.returncode == 0, r.stdout + r.stderr


def producer():
    spec = importlib.util.spec_from_file_location("sigma_produce", TRIAL / "catalogue" / "produce.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


ENGINE = {"schema": "catalogue/v1", "generated": {"at": "2026-01-01T00:00:00Z", "by": "example 1.2.3"},
          "modules": [{"id": "rules", "name": "rules", "brick": "D"}],
          "distributions": [{"id": "base", "name": "the engine", "kind": "base", "version": "1.2.3", "bundled": True}],
          "presets": [{"id": "lite", "name": "Lite", "kind": "base", "modules": ["rules"]}]}


def test_the_producer_joins_the_engine_catalogue_and_the_typed_source():
    produce = producer()
    parts = json.loads((TRIAL / "catalogue" / "parts.json").read_text(encoding="utf-8"))
    doc = produce.join(ENGINE, parts, "2026-01-02T00:00:00Z")
    base = next(d for d in doc["distributions"] if d["id"] == "base")
    assert base["install"]["ref"] == "v1.2.3" and base["brick"] == "brain"
    assert doc["modules"] == [{"id": "rules", "name": "rules", "brick": "brain"}]
    assert [p["id"] for p in doc["presets"]] == ["lite"] + PUBLIC
    assert produce.same(doc, produce.join(ENGINE, parts, "2030-01-01T00:00:00Z")), "the date alone is no change"


def test_the_producer_refuses_a_source_that_does_not_hold():
    produce = producer()
    parts = json.loads((TRIAL / "catalogue" / "parts.json").read_text(encoding="utf-8"))
    for change, word in (
        (lambda p: p["parts"][1].update(state="ready"), "state"),
        (lambda p: p["parts"][1].update(state="available"), "available"),          # no distribution ships the hub
        (lambda p: p["parts"][3].update(distribution="base"), "only an available"),
        (lambda p: p["presets"][0]["parts"].append("kettle"), "no part"),
        (lambda p: p["presets"][1].update(without_agents="nobody"), "no public"),
    ):
        broken = json.loads(json.dumps(parts))
        change(broken)
        with pytest.raises(produce.Refused, match=word):
            produce.join(ENGINE, broken, "2026-01-02T00:00:00Z")


# ---------------------------------------------------------------- the plan


@needs_shell
def test_the_sum_follows_the_questionnaire_for_every_answer(tmp_path):
    """Five presets, three answers on agents, three on machines: the Manager's sum is the catalogue's rule (no
    agents, no Brain; several machines add the mesh), and a plan writes nothing."""
    cat = catalogue()
    for preset in PUBLIC:
        for agents in ("cloud", "local", "none"):
            for machines in ("one", "some", "server"):
                code, doc, err = report(tmp_path, "-Preset", preset, "-Agents", agents, "-Machines", machines)
                assert code == 0, err
                assert doc["sum"] == expected_sum(cat, preset, agents, machines), (preset, agents, machines)
                assert ("brain" in doc["sum"]) == (agents != "none" and preset != "home-desk")
                assert doc["mode"] == "plan"
    assert not (tmp_path / "sigma").exists(), "a plan writes nothing, not even the Manager's own folder"


@needs_shell
def test_a_plan_names_every_step_and_changes_nothing(tmp_path):
    clone, home = tmp_path / "engine", tmp_path / "brain-home"
    code, out, err = manager(tmp_path, "-Preset", "agent-pilot", "-EngineDir", clone)
    assert code == 0, err
    version = next(d for d in catalogue()["distributions"] if d["id"] == "base")["version"]
    assert f"The Brain {version}" in out and "plan only: nothing was changed" in out
    for word in ("git: found (2.47.1)", "python 3.10 or later: found (3.12.10)", "git clone", f"--detach v{version}",
                 "install.ps1", "-Apply", "--version", "--interactive"):
        assert word in out, word
    assert not clone.exists() and not (tmp_path / "sigma").exists()
    assert not home.exists() or not any(home.iterdir())


@needs_shell
def test_missing_prerequisites_are_installed_by_winget_or_left_to_the_person(tmp_path):
    code, doc, _ = report(tmp_path, "-Preset", "agent-pilot", "-EngineDir", tmp_path / "e", facts="windows-bare")
    commands = [s["command"] for s in doc["steps"]]
    assert "winget install --id Git.Git -e" in commands and "winget install --id Python.Python.3.12 -e" in commands
    # a Python older than the part asks for is missing; with no winget the install is the person's own
    code, doc, _ = report(tmp_path, "-Preset", "agent-pilot", "-EngineDir", tmp_path / "e", facts="windows-no-winget")
    assert doc["steps"][0]["kind"] == "yours" and "git, python" in doc["steps"][0]["name"]
    # Linux, not root: one line for the person, with sudo in it; the Manager never runs it
    code, doc, _ = report(tmp_path, "-Preset", "agent-pilot", "-EngineDir", tmp_path / "e", facts="linux-user")
    yours = [s for s in doc["steps"] if s["kind"] == "yours"][0]
    assert yours["command"] == "sudo apt-get update && sudo apt-get install -y git python3 python3-venv"
    assert doc["who"]["tier"] == "lite", "a machine with no screen starts from the Lite level"
    # Linux, root (a container): the same packages, run by the Manager, never through sudo
    code, doc, _ = report(tmp_path, "-Preset", "agent-pilot", "-EngineDir", tmp_path / "e", facts="linux-root")
    commands = [s["command"] for s in doc["steps"]]
    assert "apt-get update" in commands and "apt-get install -y git python3 python3-venv" in commands
    assert not any("sudo" in c for c in commands)
    # one command is one step, whatever the package manager (a list of one command must not unroll into its words)
    code, doc, _ = report(tmp_path, "-Preset", "agent-pilot", "-EngineDir", tmp_path / "e", facts="linux-root-dnf")
    installs_ = [s["command"] for s in doc["steps"] if s["kind"] == "install" and s["command"].startswith("dnf")]
    assert installs_ == ["dnf install -y git python3"]


@needs_shell
def test_winget_runs_on_the_console_and_is_the_persons_gesture_under_json(tmp_path):
    """winget asks its own questions: in the lines mode it is a step the Manager runs on the console; with -Json,
    where nobody can see or answer them, it is the person's gesture and the apply stops before it."""
    code, out, err = manager(tmp_path, "-Preset", "agent-pilot", "-EngineDir", tmp_path / "e", facts="windows-bare")
    assert code == 0, err
    assert "install  Git.Git, through winget" in out and "winget install --id Git.Git -e" in out
    code, doc, _ = report(tmp_path, "-Preset", "agent-pilot", "-EngineDir", tmp_path / "e", facts="windows-bare")
    assert [s["kind"] for s in doc["steps"][:2]] == ["yours", "yours"]
    code, doc, _ = report(tmp_path, "-Preset", "agent-pilot", "-EngineDir", tmp_path / "e", "-Apply",
                          facts="windows-bare")
    assert code == 2 and doc["ok"] is False and not (tmp_path / "e").exists()


@needs_shell
def test_the_apply_stops_before_a_prerequisite_that_is_the_persons(tmp_path):
    code, out, err = manager(tmp_path, "-Preset", "agent-pilot", "-EngineDir", tmp_path / "e", "-Apply",
                             facts="linux-user")
    assert code == 2, out + err
    assert "stopped before step 1" in out and "sudo apt-get" in out
    assert not (tmp_path / "e").exists()


@needs_shell
def test_refusals(tmp_path):
    for args, word in (
        (["-Preset", "wizard"], "unknown preset wizard"),
        (["-Preset", "home-desk", "-With", "lab"], "private"),
        (["-Preset", "home-desk", "-With", "kettle"], "no part"),
        ([], "no -Preset was given"),
    ):
        code, out, err = manager(tmp_path, *args)
        assert code == 2 and word in err, (args, out, err)
    later = tmp_path / "later.json"
    later.write_text(json.dumps(dict(catalogue(), schema="catalogue/v2")), encoding="utf-8")
    code, out, err = manager(tmp_path, "-Preset", "home-desk", catalogue=later)
    assert code == 2 and "catalogue/v2" in err and "later contract" in err
    assert not (tmp_path / "sigma").exists()


@needs_shell
def test_french_is_read_from_the_texts_file(tmp_path):
    code, out, err = manager(tmp_path, "-Preset", "homelab", "-Agents", "none", lang="fr")
    assert code == 0, err
    assert "première tranche" in out and "Prévu. D'ici là chaque machine s'installe seule." in out
    assert "rien ne s'installe aujourd'hui" in out


@needs_shell
def test_the_brains_starting_level_is_a_level_and_a_preset_a_starting_point(tmp_path):
    """In the Manager's texts « profil » means a hat of a person only;
    the Brain's Lite, Default and Recommended are its « niveau » (level), and a preset is a « point de départ ». The
    -Tier switch, the catalogue's key and the engine's own word (its profile) do not change."""
    for lang, level, word in (("fr", "niveau lite", r"\bprofils?\b"), ("en", "level lite", r"\bprofiles?\b")):
        code, out, err = manager(tmp_path, "-Preset", "agent-pilot", "-Tier", "lite", "-EngineDir", tmp_path / "e",
                                 lang=lang)
        assert code == 0, err
        assert out.count(f"({level})") == 2, f"{lang}: the part's line and the installer's step name the level"
        assert not re.search(word, out, re.IGNORECASE), f"{lang}: the plan calls the Brain's level a profile"
    code, out, err = manager(tmp_path, "-Preset", "wizard", lang="fr")
    assert code == 2 and "point de départ inconnu wizard" in err, err


@needs_shell
def test_the_banner_shows_the_day_the_catalogue_was_generated(tmp_path):
    """PowerShell 7 reads an ISO time in JSON as a date, Windows PowerShell as a string: the banner shows yyyy-MM-dd
    under both (the 2026-12-11 Linux proof, under pwsh, showed « generated 12/11/2026 »)."""
    code, out, err = manager(tmp_path, "-Preset", "agent-pilot", "-EngineDir", tmp_path / "e")
    assert code == 0, err
    assert f"generated {catalogue()['generated']['at'][:10]})" in out.splitlines()[0]


# ---------------------------------------------------------------- the apply, against a fake part

STUB_INSTALLER = r"""param([switch]$Apply, [string]$Tier)
$ErrorActionPreference = 'Stop'
if ($env:FAKE_FAIL) { Write-Output 'the stub installer fails'; Write-Output $env:FAKE_FAIL; exit 3 }
if (-not $Apply) { Write-Output "stub plan (tier $Tier)"; exit 0 }
$onWindows = ([IO.Path]::DirectorySeparatorChar -eq '\')
$bin = if ($onWindows) { Join-Path $env:BRAIN_HOME 'venv\Scripts' } else { Join-Path $env:BRAIN_HOME 'venv/bin' }
[void](New-Item -ItemType Directory -Force -Path $bin)
Copy-Item (Join-Path $PSScriptRoot 'brain-stub.ps1') (Join-Path $bin 'brain-stub.ps1') -Force
if ($onWindows) {
    Set-Content -Path (Join-Path $bin 'brain.cmd') -Encoding ASCII -Value '@powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0brain-stub.ps1" %*'
} else {
    Set-Content -Path (Join-Path $bin 'brain') -Value ("#!/bin/sh`nexec pwsh -NoProfile -File `"`$(dirname `"`$0`")/brain-stub.ps1`" `"`$@`"")
    chmod +x (Join-Path $bin 'brain')
}
Add-Content -Path (Join-Path $env:BRAIN_HOME 'installs.log') -Value "apply tier=$Tier cwd=$((Get-Location).Path.Replace('\', '/'))"
Write-Output 'stub apply done'
"""

STUB_BRAIN = r"""if ($args[0] -eq '--version') { Write-Output 'brain 9.9.9'; exit 0 }
if ($args[0] -eq 'init') {
    if ($env:FAKE_INIT_FAIL) { Write-Output 'the stub init fails'; exit 4 }
    if ($args -contains '--apply') {
        [void](New-Item -ItemType Directory -Force -Path $args[1])
        Set-Content -Path (Join-Path $args[1] 'config.json') -Value ('{"args": "' + ($args -join ' ').Replace('\', '/') + '"}')
        Write-Output 'stub init written'
    } else { Write-Output 'stub init plan' }
    exit 0
}
if ($args[0] -eq 'check') { Write-Output 'stub check OK'; exit 0 }
exit 9
"""


@pytest.fixture
def fake(tmp_path):
    """A part to install: a git repository with a tag v9.9.9 and a stub installer, and a catalogue that names it."""
    if shutil.which("git") is None:
        pytest.skip("no git on this machine")
    repo = tmp_path / "part-repo"
    installer = repo / "packages" / "brain" / "installer"
    installer.mkdir(parents=True)
    (installer / "install.ps1").write_text(STUB_INSTALLER, encoding="ascii")
    (installer / "brain-stub.ps1").write_text(STUB_BRAIN, encoding="ascii")
    env = dict(os.environ, GIT_AUTHOR_NAME="Ada Example", GIT_AUTHOR_EMAIL="ada@example.invalid",
               GIT_COMMITTER_NAME="Ada Example", GIT_COMMITTER_EMAIL="ada@example.invalid", **own_git(tmp_path))
    for cmd in (["init", "-q", "-b", "main"], ["add", "-A"], ["commit", "-q", "-m", "a part"], ["tag", "v9.9.9"]):
        subprocess.run(["git", "-C", str(repo)] + cmd, check=True, env=env, capture_output=True, timeout=60)
    cat = catalogue()
    base = next(d for d in cat["distributions"] if d["id"] == "base")
    base["version"] = "9.9.9"
    base["install"].update(repo=str(repo), ref="v9.9.9")
    base["install"]["bin"]["windows"] = "{part_home}/venv/Scripts/brain.cmd"
    del base["install"]["launcher"]     # the stub puts no command on the PATH; the tests of it name their own
    path = tmp_path / "fake-catalogue.json"
    path.write_text(json.dumps(cat), encoding="utf-8")
    return {"catalogue": path, "clone": tmp_path / "clone", "brain": tmp_path / "my-brain",
            "home": Path(os.environ["BRAIN_HOME"]), "sigma": tmp_path / "sigma"}


def apply_args(fake, *more):
    return ["-Preset", "agent-pilot", "-EngineDir", fake["clone"], "-BrainDir", fake["brain"], *more]


def installs(fake):
    """How many times the stub installer applied."""
    return len((fake["home"] / "installs.log").read_text(encoding="utf-8-sig").splitlines())


def log_lines(fake):
    return [json.loads(x) for x in (fake["sigma"] / "manager.log.jsonl").read_text(encoding="utf-8").splitlines()]


@needs_shell
def test_an_apply_installs_the_part_by_its_own_installer(tmp_path, fake):
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"])
    assert code == 0, out + err
    for word in ("stub plan", "stub apply done", "done: brain 9.9.9", "--interactive"):
        assert word in out, word
    assert (fake["clone"] / ".git").is_dir()
    head = subprocess.run(["git", "-C", str(fake["clone"]), "rev-parse", "--abbrev-ref", "HEAD"], capture_output=True,
                          text=True, timeout=60).stdout.strip()
    assert head == "main", "the clone is put back on its default branch"
    assert installs(fake) == 1
    said = (fake["home"] / "installs.log").read_text(encoding="utf-8-sig").strip()
    assert said.endswith("/clone/packages/brain/installer"), \
        f"the installer runs from the folder the catalogue names, never from the caller's own: {said}"
    state = json.loads((fake["sigma"] / "state.json").read_text(encoding="utf-8"))
    assert (state["schema"], state["preset"]) == ("sigma.manager.state/v1", "agent-pilot")
    assert (state["parts"]["brain"]["version"], state["parts"]["brain"]["ref"]) == ("9.9.9", "v9.9.9")
    (line,) = log_lines(fake)
    assert (line["schema"], line["verb"], line["mode"], line["ok"], line["to"]) == \
        ("sigma.manager.log/v1", "install", "apply", True, "9.9.9")
    assert [s["ok"] for s in line["steps"]] == [True] * len(line["steps"])
    assert not fake["brain"].exists(), "with no -Owner the person's own brain is theirs to create"


@needs_shell
def test_a_second_apply_changes_nothing_and_the_settings_moment_reads_what_is_there(tmp_path, fake):
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"])
    assert code == 0, out + err
    # again: the part answers its version, so there is nothing to do and nothing is installed twice
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"])
    assert code == 0, out + err
    assert "already installed: nothing to do" in out
    assert installs(fake) == 1 and len(log_lines(fake)) == 1
    # the settings moment reads what is there and prints the part's own commands
    code, doc, err = report(tmp_path, "-Status", catalogue=fake["catalogue"])
    brain = next(p for p in doc["parts"] if p["id"] == "brain")
    assert brain["installed"] == "9.9.9" and brain["by_manager"] is True
    assert brain["commands"]["update"] == ["brain", "update"]
    assert [p["installed"] for p in doc["parts"] if p["id"] != "brain"] == [None, None, None, None]


@needs_shell
def test_with_an_owner_the_first_run_creates_the_persons_brain(tmp_path, fake):
    code, out, err = manager(tmp_path, "-Preset", "small-team", "-EngineDir", fake["clone"], "-BrainDir",
                             fake["brain"], "-Owner", "Ada Example", "-Tier", "lite", "-Apply",
                             catalogue=fake["catalogue"])
    assert code == 0, out + err
    assert "stub init plan" in out and "stub init written" in out and "stub check OK" in out
    said = json.loads((fake["brain"] / "config.json").read_text(encoding="utf-8-sig"))["args"]
    assert "--owner Ada Example" in said and "--preset lite" in said and said.endswith("--kind team")
    assert "tier=lite" in (fake["home"] / "installs.log").read_text(encoding="utf-8-sig")
    assert (fake["brain"] / ".git").is_dir()
    # a brain that exists is left as it is
    code, out, err = manager(tmp_path, "-Preset", "small-team", "-EngineDir", fake["clone"], "-BrainDir",
                             fake["brain"], "-Owner", "Ada Example", catalogue=fake["catalogue"])
    assert code == 0 and "already holds a brain" in out


@needs_shell
def test_a_failed_installer_fails_the_apply_and_records_nothing_as_installed(tmp_path, fake):
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"],
                             env={"FAKE_FAIL": "1"})
    assert code == 1, out + err
    assert "failed at step" in out and "the stub installer fails" in out
    line = json.loads((fake["sigma"] / "manager.log.jsonl").read_text(encoding="utf-8").splitlines()[0])
    assert line["ok"] is False and line["steps"][-1]["ok"] is False
    state = fake["sigma"] / "state.json"
    assert not state.exists() or "brain" not in json.loads(state.read_text(encoding="utf-8"))["parts"]
    assert not (fake["home"] / "installs.log").exists()


@needs_shell
def test_a_part_installed_and_verified_is_recorded_even_when_its_first_run_fails(tmp_path, fake):
    """What is recorded is what ran: the installer applied and the version was read back, so the part is installed,
    and the failed first run fails the apply and its log line without undoing that fact."""
    code, out, err = manager(tmp_path, *apply_args(fake), "-Owner", "Ada Example", "-Apply",
                             catalogue=fake["catalogue"], env={"FAKE_INIT_FAIL": "1"})
    assert code == 1, out + err
    assert "the stub init fails" in out and "failed at step" in out
    state = json.loads((fake["sigma"] / "state.json").read_text(encoding="utf-8"))
    assert state["parts"]["brain"]["version"] == "9.9.9"
    (line,) = log_lines(fake)
    assert line["ok"] is False and line["steps"][-1]["ok"] is False
    assert not (fake["brain"] / "config.json").exists()


@needs_shell
def test_a_folder_that_is_no_clone_of_the_part_is_refused(tmp_path, fake):
    fake["clone"].mkdir()
    (fake["clone"] / "notes.txt").write_text("mine", encoding="utf-8")
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"])
    assert code == 2, out + err
    assert "is no clone of" in out and (fake["clone"] / "notes.txt").read_text(encoding="utf-8") == "mine"


# ---------------------------------------------------------------- Claude Code linked to the brain

LINK = "claude plugin install brain-core@brain"


@needs_shell
def test_the_plan_shows_the_two_commands_that_link_claude_code(tmp_path):
    """Without them the Brain is installed and no session gets the person's rules: the plan names them, after the step
    that creates the brain, with or without -Owner; they stay the person's gesture."""
    target = tmp_path / "my-brain"
    for more in ([], ["-Owner", "Ada Example"]):
        code, doc, err = report(tmp_path, "-Preset", "agent-pilot", "-EngineDir", tmp_path / "e", "-BrainDir", target,
                                *more)
        assert code == 0, err
        kinds, commands = [s["kind"] for s in doc["steps"]], [s["command"] for s in doc["steps"]]
        assert commands[-2:] == [f"claude plugin marketplace add {target}", LINK] and kinds[-2:] == ["yours", "yours"]
        assert any(" init " in c for c in commands[:-2])


@needs_shell
def test_claude_code_already_linked_or_not_here_is_said(tmp_path, monkeypatch):
    args = ("-Preset", "agent-pilot", "-EngineDir", tmp_path / "e")
    monkeypatch.setitem(FACTS, "linked", dict(FACTS["windows"], claude_code=True, claude_plugins=["brain-core@brain"]))
    monkeypatch.setitem(FACTS, "no-claude", dict(FACTS["windows"], claude_code=False, claude_plugins=None))
    code, out, err = manager(tmp_path, *args, facts="linked")
    assert code == 0 and "Claude Code is linked" in out and LINK not in out, out + err
    code, out, err = manager(tmp_path, *args, facts="no-claude")
    assert code == 0 and "Claude Code was not found here" in out and LINK in out, out + err


@needs_shell
def test_the_apply_ends_with_the_two_commands_and_runs_neither(tmp_path, fake):
    code, out, err = manager(tmp_path, *apply_args(fake), "-Owner", "Ada Example", "-Apply", catalogue=fake["catalogue"])
    assert code == 0, out + err
    end = out.split("done: brain 9.9.9", 1)[1]
    assert f"claude plugin marketplace add {fake['brain']}" in end and LINK in end
    assert "reopen your agent sessions" in end
    # an agent that reads -Json gets the commands too
    code, doc, err = report(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"])
    assert code == 0 and LINK in [s.get("command") for s in doc["steps"]], err


# ---------------------------------------------------------------- the settings moment: what stays, the way back


@needs_shell
def test_the_settings_moment_says_what_an_uninstall_leaves_and_how_to_go_back(tmp_path, fake):
    code, out, err = manager(tmp_path, *apply_args(fake), "-Owner", "Ada Example", "-Apply", catalogue=fake["catalogue"])
    assert code == 0, out + err
    # -EngineDir is not given again: the clone's folder is read from the Manager's state
    code, out, err = manager(tmp_path, "-Status", "-BrainDir", fake["brain"], catalogue=fake["catalogue"])
    assert code == 0, err
    assert f"leaves the engine's download in {fake['clone']}" in out and LINK in out
    assert "docs/release.md#rollback" in out
    code, doc, err = report(tmp_path, "-Status", "-BrainDir", tmp_path / "elsewhere", catalogue=fake["catalogue"])
    brain = next(p for p in doc["parts"] if p["id"] == "brain")
    assert brain["uninstall_leaves"] == [str(fake["clone"])] and brain["claude_code_linked"] is False
    code, out, err = manager(tmp_path, "-Status", "-BrainDir", tmp_path / "elsewhere", catalogue=fake["catalogue"])
    assert "no brain was found in" in out and LINK not in out


# ---------------------------------------------------------------- each failure says which one it is


def causes():
    """The failures the script can name: what Find-Cause and Get-WingetCause return, and New-Failure's own."""
    script = MANAGER.read_text(encoding="ascii")
    found = set(re.findall(r"return '([a-z_]+)'", script)) | set(re.findall(r"default \{ return '([a-z_]+)'", script))
    found |= set(re.findall(r"New-Failure [^\n]*? '([a-z_]+)' @\(", script)) | {"first_run", "installer"}
    return found


def test_every_failure_has_its_words_and_its_gesture_in_both_languages():
    texts = json.loads((TRIAL / "manager.texts.json").read_text(encoding="utf-8"))
    names = causes()
    assert {"network", "hashes", "consent", "new_window", "version", "not_found", "after"} <= names
    for lang in ("en", "fr"):
        whys = [texts[lang][f"why_{c}"] for c in names]
        assert len(set(whys)) == len(whys), f"{lang}: two failures share one message"
        assert all(texts[lang][f"fix_{c}"] for c in names)
    slots = {k: set(re.findall(r"\{(\d)\}", v)) for k, v in texts["en"].items()}
    assert slots == {k: set(re.findall(r"\{(\d)\}", v)) for k, v in texts["fr"].items()}


@needs_shell
@pytest.mark.parametrize("said, cause, word", [
    ("ERROR: THESE PACKAGES DO NOT MATCH THE HASHES FROM THE REQUIREMENTS FILE.", "hashes", "its hash differs"),
    ("Could not fetch URL: Max retries exceeded with url: /simple/", "network", "the download was cut off"),
    ("SSLError(SSLCertVerificationError: certificate verify failed)", "certificate", "certificate was refused"),
    ("OSError: [Errno 28] No space left on device", "disk", "no space left"),
    ("[WinError 32] used elsewhere", "in_use", "another program holds it"),
    ("something nobody foresaw", "installer", "an installer called by this step stopped (exit 3)"),
])
def test_a_failed_installer_says_which_failure_it_is(tmp_path, fake, said, cause, word):
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"],
                             env={"FAKE_FAIL": said})
    assert code == 1, out + err
    end = out[out.index("failed at step"):]
    assert word in end and said in end, "the plain words, then what the program said"
    assert "todo " in end and "run the same command again" in end
    assert log_lines(fake)[0]["steps"][-1]["cause"] == cause


@needs_shell
def test_a_download_cut_off_is_no_installer_failure(tmp_path, fake):
    cat = json.loads(fake["catalogue"].read_text(encoding="utf-8"))
    next(d for d in cat["distributions"] if d["id"] == "base")["install"]["repo"] = "http://127.0.0.1:9/brain.git"
    fake["catalogue"].write_text(json.dumps(cat), encoding="utf-8")
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"],
                             env={"NO_PROXY": "127.0.0.1", "no_proxy": "127.0.0.1"})
    assert code == 1 and "the download was cut off" in out and "127.0.0.1" in out, out + err
    assert not fake["clone"].exists()


@needs_shell
def test_a_wrong_version_says_what_was_expected_and_from_where_it_came(tmp_path, fake):
    cat = json.loads(fake["catalogue"].read_text(encoding="utf-8"))
    next(d for d in cat["distributions"] if d["id"] == "base")["version"] = "9.9.10"
    fake["catalogue"].write_text(json.dumps(cat), encoding="utf-8")
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"])
    assert code == 1, out + err
    assert "expected brain 9.9.10, got brain 9.9.9 (from " in out and "brain update" in out
    assert "run the same command again" not in out, "a second run would only say that another version is installed"


@needs_shell
def test_winget_codes_are_told_apart(tmp_path):
    """The function alone, read out of the script (winget is never run here): a consent refused, a window to reopen,
    the network and an unknown code are four failures, not one."""
    script = tmp_path / "codes.ps1"
    script.write_text(f"""$inv = [Globalization.CultureInfo]::InvariantCulture
$ast = [Management.Automation.Language.Parser]::ParseFile('{MANAGER}', [ref]$null, [ref]$null)
$f = $ast.Find({{ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Get-WingetCause' }}, $true)
. ([scriptblock]::Create($f.Extent.Text))
foreach ($c in 0, 1223, -1978334964, -1978335224, -1978334971, -1978334961, -1978334967, -1978335226) {{ Get-WingetCause $c }}
""", encoding="ascii")
    cmd = [SHELL, "-NoProfile"] + (["-ExecutionPolicy", "Bypass"] if WINDOWS else []) + ["-File", str(script)]
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=120, stdin=subprocess.DEVNULL)
    assert r.stdout.split() == ["new_window", "consent", "consent", "network", "disk", "policy", "reboot", "winget"], \
        r.stderr


# ---------------------------------------------------------------- the proof on a real Windows, its two refusals


WINDOWS_PROOF = TRIAL / "proof" / "windows-new-account.ps1"
STAGED = ("manager.ps1", "manager.texts.json", "catalogue.json", "proof/windows-new-account.ps1")
needs_windows = pytest.mark.skipif(not WINDOWS or SHELL is None, reason="the Windows proof runs under Windows PowerShell")


def windows_proof(tmp_path, *args, script=WINDOWS_PROOF):
    """One run of the Windows proof's script. Only its refusals and -Stage run here: its proof installs the real
    Brain into the account it runs in, so it runs only in a new account (README, « The proof on a real Windows »)."""
    cmd = [SHELL, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(script)] + [str(a) for a in args]
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace",
                       stdin=subprocess.DEVNULL, timeout=120, cwd=tmp_path)
    return r.returncode, r.stdout, r.stderr


@needs_windows
def test_the_windows_proof_refuses_an_account_that_is_not_new(tmp_path):
    """An account whose home holds a brain, a Manager's folder or a clone is the owner's: the proof would install
    into it. It refuses before it writes anything, even its log."""
    home = tmp_path / "home"
    (home / ".brain").mkdir(parents=True)
    (home / "my-brain").mkdir()
    code, out, err = windows_proof(tmp_path, "-AccountHome", home, "-To", tmp_path / "shared")
    assert code == 2, out + err
    assert "this account is not new" in err and ".brain, my-brain" in err
    assert not (tmp_path / "shared").exists()


@needs_windows
def test_the_windows_proof_runs_nothing_for_a_home_that_is_not_this_accounts(tmp_path):
    """-AccountHome is the tests' door to the newness check: a new home that is not this account's passes the check,
    and the script stops there, so no test ever runs the Manager's apply on the machine."""
    home = tmp_path / "home"
    home.mkdir()
    code, out, err = windows_proof(tmp_path, "-AccountHome", home, "-To", tmp_path / "shared")
    assert code == 2 and "nothing runs" in err, out + err
    assert not (tmp_path / "shared").exists()


@needs_windows
def test_the_windows_proof_stages_the_manager_for_the_new_account(tmp_path):
    code, out, err = windows_proof(tmp_path, "-Stage", "-To", tmp_path / "shared")
    assert code == 0, out + err
    staged = tmp_path / "shared" / "manager"
    for rel in STAGED:
        assert (staged / rel).read_bytes() == (TRIAL / rel).read_bytes(), rel
    assert str(staged / "proof" / "windows-new-account.ps1") in out, "the line to run in the new account"
    # staging from the staged copy would copy a file onto itself
    code, out, err = windows_proof(tmp_path, "-Stage", "-To", tmp_path / "shared",
                                   script=staged / "proof" / "windows-new-account.ps1")
    assert code == 2 and "staged copy already" in err, out + err
