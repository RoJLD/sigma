"""The Manager's proof after the install (manager/proof/lifecycle.{sh,ps1}): what can be
checked without a throwaway machine. The proof itself updates, uninstalls and purges a real Brain, so it runs only in a
container or a new Windows account; here its refusals, its list of known defects, and what the Manager does once the
part's own commands changed what it installed, against the fake part of test_sigma_manager.py.
"""

import os
import re
import shutil
import subprocess

from test_sigma_manager import (SHELL, TRIAL, WINDOWS, apply_args, fake, installs, log_lines,  # noqa: F401
                                manager, needs_shell, own_git, report)

import pytest

PROOF = TRIAL / "proof"
posix_only = pytest.mark.skipif(WINDOWS, reason="a home of the test's own needs HOME, which Windows does not read")


def test_the_proof_scripts_are_ascii_and_the_shell_one_has_no_cr():
    for name in ("lifecycle.ps1", "lifecycle.sh"):
        data = (PROOF / name).read_bytes()
        assert all(b < 127 and (b >= 32 or b in (9, 10, 13)) for b in data), name
    assert b"\r\n" not in (PROOF / "lifecycle.sh").read_bytes()


def test_each_known_defect_is_still_checked():
    """A name of the list that no expectation uses would excuse nothing and never leave it."""
    script = (PROOF / "lifecycle.ps1").read_text(encoding="ascii")
    block = script.split("$known = @{", 1)[1].split("\n}", 1)[0]
    named = set(re.findall(r"^    '([a-z-]+)'", block, re.M))
    used = set(re.findall(r"^ *(?:if .*|else .*)?Expect .*\) '([a-z-]+)'(?: })?$", script, re.M))
    assert named and named == used


def lifecycle(home, **env):
    cmd = [SHELL, "-NoProfile"] + (["-ExecutionPolicy", "Bypass"] if WINDOWS else [])
    cmd += ["-File", str(PROOF / "lifecycle.ps1")]
    base = {k: v for k, v in os.environ.items() if k not in ("BRAIN_HOME", "SIGMA_HOME", "CLAUDE_BRAIN_DIR")}
    r = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=120,
                       stdin=subprocess.DEVNULL, cwd=home, env=dict(base, HOME=str(home), **env))
    return r.returncode, r.stdout, r.stderr


@needs_shell
def test_the_proof_refuses_a_configured_account(tmp_path):
    code, out, err = lifecycle(tmp_path, BRAIN_HOME=str(tmp_path / "elsewhere"))
    assert code == 2 and "BRAIN_HOME is set" in err and not out, out + err


@needs_shell
@posix_only
def test_the_proof_refuses_a_home_the_manager_did_not_fill_and_a_persons_own_brain(tmp_path):
    code, out, err = lifecycle(tmp_path)
    assert code == 2 and "the Manager installed nothing here" in err and not out
    (tmp_path / ".sigma").mkdir()
    (tmp_path / ".sigma" / "state.json").write_text("{}", encoding="utf-8")
    (tmp_path / "my-brain").mkdir()
    config = tmp_path / "my-brain" / "config.json"
    config.write_text('{"owner": {"name": "Someone Real"}}', encoding="utf-8")
    code, out, err = lifecycle(tmp_path)
    assert code == 2 and "never touches a person's own" in err and not out
    assert sorted(p.name for p in (tmp_path / "my-brain").iterdir()) == ["config.json"]


@posix_only
@pytest.mark.parametrize("held", [".brain", ".sigma", "brain", "my-brain"])
def test_the_linux_proof_refuses_a_home_that_is_not_new(tmp_path, held):
    (tmp_path / held).mkdir()
    r = subprocess.run(["sh", str(PROOF / "lifecycle.sh")], capture_output=True, text=True, timeout=60,
                       env=dict(os.environ, HOME=str(tmp_path)))
    assert r.returncode == 2 and f"it holds {held} " in r.stderr
    assert [p.name for p in tmp_path.iterdir()] == [held]


# ---------------------------------------------------------------- the Manager, once the part changed by itself


def installed(tmp_path, fake):  # noqa: F811
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"])
    assert code == 0, out + err
    return fake["home"] / "venv" / ("Scripts" if WINDOWS else "bin")


@needs_shell
def test_an_install_puts_no_older_version_back_after_the_parts_own_update(tmp_path, fake):  # noqa: F811
    stub = installed(tmp_path, fake) / "brain-stub.ps1"
    stub.write_text(stub.read_text(encoding="ascii").replace("9.9.9", "9.10.0"), encoding="ascii")
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"])
    assert code == 0, out + err
    assert installs(fake) == 1 and len(log_lines(fake)) == 1
    code, doc, err = report(tmp_path, "-Status", catalogue=fake["catalogue"])
    assert next(p for p in doc["parts"] if p["id"] == "brain")["installed"] == "9.10.0"


@needs_shell
def test_an_uninstalled_part_is_seen_so_and_installs_again_beside_a_clone_worked_in(tmp_path, fake):  # noqa: F811
    """The uninstall leaves the clone: whoever works in it finds their branch and their file after the next install."""
    bin_dir = installed(tmp_path, fake)
    shutil.rmtree(bin_dir.parent)
    code, doc, err = report(tmp_path, "-Status", catalogue=fake["catalogue"])
    assert next(p for p in doc["parts"] if p["id"] == "brain")["installed"] is None, err
    env = dict(os.environ, **own_git(tmp_path))
    git = ["git", "-C", str(fake["clone"])]
    subprocess.run([*git, "switch", "-q", "-c", "mine"], check=True, env=env, timeout=60)
    (fake["clone"] / "mine.txt").write_text("my work\n", encoding="utf-8")
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"])
    assert code == 0, out + err
    assert installs(fake) == 2 and [x["ok"] for x in log_lines(fake)] == [True, True]
    head = subprocess.run([*git, "rev-parse", "--abbrev-ref", "HEAD"], capture_output=True, text=True, env=env,
                          timeout=60).stdout.strip()
    assert head == "mine" and (fake["clone"] / "mine.txt").read_text(encoding="utf-8") == "my work\n"
