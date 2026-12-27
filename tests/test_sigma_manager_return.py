"""Sigma's Manager, once the Brain it installed changed by itself: a brain that asks for another release, an uninstall
not finished, a version newer than the catalogue, a git that knows nobody, what the Manager leaves (the defects that
proof/lifecycle.sh found). Run as test_sigma_manager.py runs it, with its helpers.
"""

import json
import os
import shutil
import subprocess

import pytest

from test_sigma_manager import WINDOWS, apply_args, fake, installs, log_lines, manager, needs_shell, own_git, report

posix_only = pytest.mark.skipif(WINDOWS, reason="on Windows the command's place is the registry's PATH, never a test's")
assert fake     # the fixture, named by the tests that take it


@pytest.fixture
def no_brain_on_path(monkeypatch):
    """A machine whose PATH finds no brain: the engine these tests need may have put its own command there."""
    path = os.environ["PATH"].split(os.pathsep)
    monkeypatch.setenv("PATH", os.pathsep.join(d for d in path if not shutil.which("brain", path=d)))


def with_launcher(fake, tmp_path):
    """The fake part's catalogue, with a command on the PATH at a place of the test's own."""
    link = tmp_path / "bin" / "sigma-test-brain"
    cat = json.loads(fake["catalogue"].read_text(encoding="utf-8"))
    base = next(d for d in cat["distributions"] if d["id"] == "base")
    base["install"]["launcher"] = {"posix": str(link), "windows_path": str(link.parent)}
    fake["catalogue"].write_text(json.dumps(cat), encoding="utf-8")
    return link


def brain_part(doc):
    return next(p for p in doc["parts"] if p["id"] == "brain")


@needs_shell
def test_a_brain_already_here_gets_the_release_it_asks_for(tmp_path, fake):
    env = dict(os.environ, **own_git(tmp_path))
    repo = tmp_path / "part-repo"
    stub = repo / "packages" / "brain" / "installer" / "brain-stub.ps1"
    stub.write_text(stub.read_text(encoding="ascii").replace("9.9.9", "9.10.0"), encoding="ascii")
    for cmd in (["commit", "-q", "-a", "-m", "the next release"], ["tag", "v9.10.0"]):
        subprocess.run(["git", "-C", str(repo), *cmd], check=True, env=env, timeout=60)
    fake["brain"].mkdir()
    config = fake["brain"] / "config.json"
    fake["home"].mkdir(parents=True, exist_ok=True)
    (fake["home"] / "personal.json").write_text(json.dumps({"root": str(fake["brain"])}), encoding="utf-8")

    for asked in ('{"engine": {"pin": "main"}}', "{}", "not json"):
        config.write_text(asked, encoding="utf-8")
        code, doc, err = report(tmp_path, *apply_args(fake), catalogue=fake["catalogue"], env={"BRAIN_PERSONAL": ""})
        assert code == 0 and brain_part(doc)["version"] == "9.9.9", asked

    config.write_text('{"engine": {"pin": "v9.10.0"}}', encoding="utf-8")
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"],
                             env={"BRAIN_PERSONAL": ""})
    assert code == 0, out + err
    assert "your brain asks for its release v9.10.0" in out
    assert log_lines(fake)[-1]["to"] == "9.10.0"
    state = json.loads((fake["sigma"] / "state.json").read_text(encoding="utf-8"))
    assert (state["parts"]["brain"]["version"], state["parts"]["brain"]["ref"]) == ("9.10.0", "v9.10.0")


@needs_shell
@posix_only
def test_an_uninstall_not_finished_is_said_and_finished_by_the_person(tmp_path, fake, no_brain_on_path):
    link = with_launcher(fake, tmp_path)
    link.parent.mkdir()
    link.touch()
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"])
    assert code == 0, out + err
    link.unlink()       # what the part's own uninstall does first; its program waits for a last line
    line = f"rm -rf '{fake['home'] / 'venv'}'"
    code, doc, err = report(tmp_path, "-Status", catalogue=fake["catalogue"])
    assert brain_part(doc)["installed"] is None and brain_part(doc)["unfinished"] == line
    code, out, err = manager(tmp_path, "-Guide", "uninstall", catalogue=fake["catalogue"])
    assert code == 0 and line in out
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"])
    assert code == 2 and line in out and "nothing to do" not in out, out + err
    assert installs(fake) == 1 and (fake["home"] / "venv").is_dir(), "the Manager removes nothing itself"


@needs_shell
@posix_only
def test_an_install_cut_off_before_its_command_is_simply_run_again(tmp_path, fake, no_brain_on_path):
    """Nothing was recorded, so it is no uninstall: the same command installs over what is there."""
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"])
    assert code == 0, out + err
    with_launcher(fake, tmp_path)
    (fake["sigma"] / "state.json").unlink()
    code, out, err = manager(tmp_path, *apply_args(fake), catalogue=fake["catalogue"])
    assert code == 0 and "rm -rf" not in out and "nothing to do" not in out, out + err


@needs_shell
def test_a_version_newer_than_the_catalogue_is_never_told_to_update(tmp_path, fake):
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"])
    assert code == 0, out + err
    stub = fake["home"] / "venv" / ("Scripts" if WINDOWS else "bin") / "brain-stub.ps1"
    here = stub.read_text(encoding="ascii")
    for version, newer in (("9.10.0", True), ("9.8.0", False)):
        stub.write_text(here.replace("9.9.9", version), encoding="ascii")
        said = [manager(tmp_path, *args, catalogue=fake["catalogue"])[1]
                for args in (apply_args(fake), ["-Status"], ["-Guide", "update"])]
        assert all(("newer than this Manager's catalogue" in out) == newer for out in said), said
        assert ("updating is the part's own command" in said[0]) != newer


@needs_shell
def test_a_brain_has_its_history_even_when_git_knows_nobody(tmp_path, fake):
    nobody = tmp_path / "nobody"
    nobody.write_text("[commit]\n\tgpgsign = false\n", encoding="utf-8")
    env = {"GIT_CONFIG_GLOBAL": str(nobody), "GIT_CONFIG_NOSYSTEM": "1"}
    code, out, err = manager(tmp_path, *apply_args(fake), "-Owner", "Ada Example", "-Apply",
                             catalogue=fake["catalogue"], env=env)
    assert code == 0, out + err
    assert "Ada Example <brain@localhost>" in out and "config user.email you@example.com" in out
    git = ["git", "-C", str(fake["brain"])]
    clean = {k: v for k, v in dict(os.environ, **env).items() if not k.startswith(("GIT_AUTHOR", "GIT_COMMITTER"))}

    def ask(*args):
        return subprocess.run([*git, *args], capture_output=True, text=True, env=clean, timeout=60).stdout.strip()

    assert ask("log", "--format=%s") == "my brain" and ask("config", "--local", "user.name") == "Ada Example"
    assert "user" not in nobody.read_text(encoding="utf-8"), "only the brain's own folder gets the name"


@needs_shell
@posix_only
def test_the_manager_names_the_powershell_it_brought(tmp_path):
    env = {"HOME": str(tmp_path)}
    assert "PowerShell, which" not in manager(tmp_path, "-Guide", "uninstall", env=env)[1]
    own = tmp_path / ".local" / "share" / "powershell"      # PowerShell keeps the person's own history there too
    brought = [own / "7.6.11", tmp_path / ".cache" / "sigma-manager"]
    for folder in brought:
        folder.mkdir(parents=True)
    (brought[0] / "pwsh").touch()
    (own / "PSReadLine").mkdir()
    out = manager(tmp_path, "-Guide", "uninstall", env=env)[1]
    assert all(str(folder) in out for folder in brought) and str(tmp_path / "sigma") in out
    assert "PSReadLine" not in out and f"{own}," not in out
