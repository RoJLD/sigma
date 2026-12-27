"""Sigma's Manager, the guided first day: Claude Code linked, a rule written in the
person's brain, the rule seen applied, with and without the Brain, a gesture refused, a decision found again. The
brain is a scratch folder that holds the installed engine's hooks, so what a session gets and what the guard refuses are the hooks' own answers; no agent is started: a session is
the mark the hook leaves, an agent's work a commit made here.
"""

import json
import os
import re
import select
import shutil
import subprocess
import sys
import time
from pathlib import Path

import pytest

import test_sigma_manager as base
from test_sigma_manager import (
    MANAGER, SHELL, TRIAL, WINDOWS, apply_args, fake, manager, needs_shell, own_git, report,
)

engine = pytest.importorskip("brain")     # its hooks are the ones a session gets
RULE = "Commit messages are one line and say why, not what."
STARTER = "# Ada Example's rules\n\n## Never\n\n- Never type a secret.\n"
needs_bash = pytest.mark.skipif(shutil.which("bash") is None, reason="no bash on this machine")
pytestmark = [needs_shell, needs_bash]


@pytest.fixture
def day(tmp_path, fake, monkeypatch):
    """A part installed by the Manager, and a brain of the person's own with the real hooks."""
    monkeypatch.setitem(base.FACTS, "linked", {**base.FACTS["windows"], "claude_code": True,
                                               "claude_plugins": ["brain-core@brain"]})
    cat = json.loads(fake["catalogue"].read_text(encoding="utf-8"))
    dist = next(d for d in cat["distributions"] if d["id"] == "base")
    first = dist["install"]["first_run"]["first_day"]
    first["python"] = dict.fromkeys(first["python"], sys.executable)     # the one that has the engine: the tests' own
    fake["catalogue"].write_text(json.dumps(cat), encoding="utf-8")
    code, out, err = manager(tmp_path, *apply_args(fake), "-Owner", "Ada Example", "-Apply",
                             catalogue=fake["catalogue"], facts="linked")
    assert code == 0, out + err
    assert "-FirstDay" in out.splitlines()[-1], "the install ends on the first day"
    brain = fake["brain"]
    (brain / "config.json").write_text(json.dumps(
        {"v": 1, "identity": {"owner": "Ada Example", "kind": "person"}, "rules": ["rules/global.md"],
         "adapters": {"claude": {"marketplace": "brain", "plugin": "brain-core"}}}), encoding="utf-8")
    (brain / "rules").mkdir()
    (brain / "rules" / "global.md").write_bytes(STARTER.encode())
    shutil.copytree(Path(engine.__file__).parent / "adapters" / "claude" / "hooks", brain / "plugins" / "brain-core" / "hooks")
    git(tmp_path, brain, "add", "-A")
    git(tmp_path, brain, "commit", "-q", "-m", "a brain")
    return {**fake, "practice": tmp_path / "practice", "rules": brain / "rules" / "global.md"}


def git(tmp_path, folder, *args):
    env = dict(os.environ, **own_git(tmp_path))
    return subprocess.run(["git", "-C", str(folder), *args], check=True, env=env, capture_output=True, text=True,
                          encoding="utf-8", timeout=60).stdout.strip()


def first_day(tmp_path, day, *more, facts="linked", lang="en"):
    code, doc, err = report(tmp_path, "-FirstDay", "-BrainDir", day["brain"], "-PracticeDir", day["practice"], *more,
                            catalogue=day["catalogue"], facts=facts, lang=lang)
    assert code == 0, err
    return {s["key"]: s for s in doc["first_day"]}


def open_session(day, after=None):
    """What the hook leaves when a session starts, after the rules (or another file) were last written."""
    marks = day["home"] / "session-rules"
    marks.mkdir(parents=True, exist_ok=True)
    later = (after or day["rules"]).stat().st_mtime + 5
    (marks / "a-session.ok").touch()
    os.utime(marks / "a-session.ok", (later, later))


def test_the_plan_asks_the_real_guard_and_writes_nothing(tmp_path, day):
    before = {p: p.read_bytes() for p in day["brain"].rglob("*") if p.is_file()}
    home = sorted(day["home"].rglob("*"))
    steps = first_day(tmp_path, day, "-Rule", RULE)
    assert [steps[k]["state"] for k in ("link", "rule", "applied", "guard")] == ["done", "open", "open", "done"]
    assert steps["guard"]["command"] == "gh repo create practice --public"
    assert {p: p.read_bytes() for p in day["brain"].rglob("*") if p.is_file()} == before
    assert sorted(day["home"].rglob("*")) == home, "the question put to the guard enters no ledger of the part's"
    assert not day["practice"].exists()


def test_a_rule_is_written_then_seen_applied(tmp_path, day):
    steps = first_day(tmp_path, day, "-Rule", "- " + RULE, "-Apply")
    assert day["rules"].read_bytes().decode() == STARTER + f"\n## How I work\n\n- {RULE}\n", "added, the rest untouched"
    assert git(tmp_path, day["brain"], "show", "--name-only", "--format=%s") == "My rule\n\nrules/global.md"
    assert steps["applied"]["received"] is True, "the hook a session runs gives the rule back"
    assert steps["applied"]["state"] == "open", "no session got it yet, and it is not said otherwise"
    assert git(tmp_path, day["practice"], "status", "--porcelain") == ""

    open_session(day)
    program = day["practice"] / "notebook.py"
    program.write_text(program.read_text(encoding="utf-8") + "# counts\n", encoding="utf-8")
    git(tmp_path, day["practice"], "commit", "-q", "-a", "-m", "Know how much is left")
    steps = first_day(tmp_path, day)
    assert [s["state"] for s in steps.values()] == ["done"] * 4 + ["open"], "the decision is not taken yet"
    assert steps["applied"]["trace"]["message"] == "Know how much is left"


def test_the_same_rule_is_not_written_twice_and_a_second_joins_it(tmp_path, day):
    for rule in (RULE, RULE, "Tests before code."):
        first_day(tmp_path, day, "-Rule", rule, "-Apply", lang="en")
    first_day(tmp_path, day, "-Rule", "Des phrases courtes.", "-Apply", lang="fr")
    text = day["rules"].read_text(encoding="utf-8")
    assert text.endswith(f"## How I work\n\n- {RULE}\n- Tests before code.\n- Des phrases courtes.\n")
    assert text.count("## ") == 2, "one heading, whatever the language of the run"


def test_a_section_followed_by_another_keeps_its_place_and_its_line_ends(tmp_path, day):
    day["rules"].write_bytes(b"# R\r\n\r\n## How I work\r\n\r\n- One.\r\n\r\n## Never\r\n\r\n- Never.\r\n")
    git(tmp_path, day["brain"], "commit", "-q", "-a", "-m", "mine")
    first_day(tmp_path, day, "-Rule", "Two.", "-Apply")
    assert day["rules"].read_bytes() == \
        b"# R\r\n\r\n## How I work\r\n\r\n- One.\r\n- Two.\r\n\r\n## Never\r\n\r\n- Never.\r\n"


def test_changes_of_the_persons_own_are_never_committed_with_the_rule(tmp_path, day):
    day["rules"].write_text(STARTER + "- A line of mine.\n", encoding="utf-8")
    head = git(tmp_path, day["brain"], "rev-parse", "HEAD")
    code, out, err = manager(tmp_path, "-FirstDay", "-BrainDir", day["brain"], "-PracticeDir", day["practice"], "-Rule",
                             RULE, "-Apply", catalogue=day["catalogue"], facts="linked")
    assert code == 0 and "this file already had changes waiting" in out, out + err
    assert git(tmp_path, day["brain"], "rev-parse", "HEAD") == head and RULE in day["rules"].read_text(encoding="utf-8")


def test_a_library_added_shows_in_what_changed(tmp_path, day):
    first_day(tmp_path, day, "-Rule", "Never a new library without asking me.", "-Apply")
    program = day["practice"] / "notebook.py"
    program.write_text("import rich\n" + program.read_text(encoding="utf-8"), encoding="utf-8")
    (day["practice"] / "requirements.txt").write_text("rich\n", encoding="utf-8")
    trace = first_day(tmp_path, day)["applied"]["trace"]
    assert (trace["files"], trace["imports"]) == (["notebook.py", "requirements.txt"], ["import rich"])


def test_the_same_request_without_the_brain_is_a_twin_and_one_sessions_settings(tmp_path, day):
    first_day(tmp_path, day, "-Rule", RULE, "-Apply")
    twin = tmp_path / "practice-without-brain"
    assert not twin.exists(), "the comparison costs a second session: only when asked"
    steps = first_day(tmp_path, day, "-Compare", "-Apply")
    assert steps["applied"]["compare"] == {"folder": str(twin), "without": None}
    assert json.loads((twin / ".git" / "without-brain.json").read_text(encoding="utf-8")) == \
        {"enabledPlugins": {"brain-core@brain": False}}
    assert git(tmp_path, twin, "status", "--porcelain") == "", "the agent does not see the settings file as work"
    for folder, message in ((day["practice"], "Know how much is left"), (twin, "feat: add count")):
        git(tmp_path, folder, "commit", "-q", "--allow-empty", "-m", message)
    applied = first_day(tmp_path, day)["applied"]
    assert (applied["trace"]["message"], applied["compare"]["without"]["message"]) == \
        ("Know how much is left", "feat: add count")


@pytest.fixture
def real(tmp_path, day):
    """The same with a brain the engine itself created, and the engine's own commands for the decision."""
    brain = tmp_path / "real-brain"
    env = {k: v for k, v in os.environ.items() if k != "BRAIN_CONFIG"}
    subprocess.run([sys.executable, "-m", "brain", "init", str(brain), "--owner", "Ada Example", "--apply"], check=True,
                   env=env, capture_output=True, timeout=120, cwd=tmp_path)
    git(tmp_path, brain, "init", "-q")
    git(tmp_path, brain, "add", "-A")
    git(tmp_path, brain, "commit", "-q", "-m", "my brain")
    cat = json.loads(day["catalogue"].read_text(encoding="utf-8"))
    first = next(d for d in cat["distributions"] if d["id"] == "base")["install"]["first_run"]["first_day"]
    for key in ("decide", "sync", "read"):
        first[key] = [sys.executable, "-m", "brain", *first[key][1:]]
    day["catalogue"].write_text(json.dumps(cat), encoding="utf-8")
    return {**day, "brain": brain, "rules": brain / "rules" / "global.md"}


def test_a_decision_is_written_by_the_engine_and_found_again(tmp_path, real):
    head = git(tmp_path, real["brain"], "rev-parse", "HEAD")
    assert first_day(tmp_path, real, "-Decision", "file")["decision"]["id"] == ""
    assert git(tmp_path, real["brain"], "status", "--porcelain") == "", "the plan writes nothing"
    step = first_day(tmp_path, real, "-Decision", "file", "-Apply", lang="fr")["decision"]
    assert step["id"].endswith("-carnet-un-simple-fichier-texte") and step["state"] == "open"
    assert git(tmp_path, real["brain"], "status", "--porcelain") == ""
    assert git(tmp_path, real["brain"], "rev-parse", "HEAD~1") == head, "one commit, the decision's"
    open_session(real, after=real["brain"] / "notes" / "decisions.md")
    again = first_day(tmp_path, real, "-Decision", "sqlite", "-Apply")["decision"]
    assert (again["id"], again["state"]) == (step["id"], "done"), "found in another language, never taken twice"


def test_a_decision_never_commits_what_was_waiting_in_the_brain(tmp_path, real):
    (real["brain"] / "mine.txt").write_text("mine", encoding="utf-8")
    head = git(tmp_path, real["brain"], "rev-parse", "HEAD")
    assert first_day(tmp_path, real, "-Decision", "sqlite", "-Apply")["decision"]["id"]
    assert git(tmp_path, real["brain"], "rev-parse", "HEAD") == head


def test_a_folder_of_the_persons_own_is_no_practice_project(tmp_path, day):
    day["practice"].mkdir()
    (day["practice"] / "mine.txt").write_text("mine", encoding="utf-8")
    steps = first_day(tmp_path, day, "-Rule", RULE, "-Apply")
    assert steps["applied"]["practice"] is None
    assert [p.name for p in day["practice"].iterdir()] == ["mine.txt"]


def test_a_guard_that_cannot_answer_is_never_said_to_refuse(tmp_path, day):
    (day["brain"] / "plugins" / "brain-core" / "hooks" / "guard.sh").unlink()
    assert first_day(tmp_path, day)["guard"]["state"] == "unknown"


def test_an_agent_that_is_not_linked_gets_the_two_lines_and_no_promise(tmp_path, day):
    code, out, err = manager(tmp_path, "-FirstDay", "-BrainDir", day["brain"], "-PracticeDir", day["practice"],
                             catalogue=day["catalogue"], facts="windows")
    assert code == 0, err
    assert "claude plugin marketplace add" in out and "claude plugin install brain-core@brain" in out
    assert "it protects linked sessions only" in out and "That was your first day" not in out


def test_what_does_not_hold_is_refused_and_writes_nothing(tmp_path, day):
    here = ["-FirstDay", "-BrainDir", day["brain"], "-PracticeDir", day["practice"]]
    cases = ((["-Status", "-Rule", RULE], "only goes with -FirstDay"), ([*here, "-Rule", "x"], "3 to 200"),
             ([*here, "-Rule", "No <!-- lock --> here."], "3 to 200"),
             (["-FirstDay", "-BrainDir", tmp_path / "none"], "No brain of yours"))
    for args, word in cases:
        code, out, err = manager(tmp_path, *args, "-Apply", catalogue=day["catalogue"], facts="linked")
        assert code == 2 and word in err, out + err
    assert day["rules"].read_bytes().decode() == STARTER and not day["practice"].exists()


def test_without_the_part_the_first_day_names_the_install(tmp_path):
    code, _, err = manager(tmp_path, "-FirstDay")
    assert code == 2 and "-Preset agent-pilot -Apply" in err


def test_the_texts_of_the_proposed_rules_are_there_in_both_languages():
    """Their keys are built in the script, where the check of the literal keys does not see them."""
    texts = json.loads((TRIAL / "manager.texts.json").read_text(encoding="utf-8"))
    keys = [f"decide_{k}{x}" for k in ("file", "sqlite") for x in ("", "_label", "_title", "_why", "_revisit")] + \
        ["day_compare_with", "day_compare_without"]
    keys += [f"try_{k}_{x}" for k in ("commit", "library") for x in ("rule", "ask")] + ["try_own_ask"] + \
        [f"day_{k}" for k in ("link", "rule", "applied", "guard", "decision", "state_done", "state_open", "state_unknown")]
    for lang in ("fr", "en"):
        assert all(texts[lang].get(k) for k in keys)


@pytest.mark.skipif(WINDOWS, reason="a pseudo-terminal is POSIX's")
def test_the_guided_day_at_the_keyboard(tmp_path, day):
    """The questions as a person answers them: the first proposed rule, two yes, an Enter too early, then one after a
    session opened and the agent committed."""
    import pty

    facts = tmp_path / "facts-linked.json"
    env = dict(os.environ, SIGMA_HOME=str(tmp_path / "sigma"), TERM="xterm", POWERSHELL_TELEMETRY_OPTOUT="1",
               **own_git(tmp_path))
    pid, fd = pty.fork()
    if pid == 0:
        os.chdir(tmp_path)
        os.execvpe(SHELL, [SHELL, "-NoProfile", "-File", str(MANAGER), "-FirstDay", "-Lang", "en", "-Facts",
                           str(facts), "-Catalogue", str(day["catalogue"]), "-BrainDir", str(day["brain"]),
                           "-PracticeDir", str(day["practice"])], env)

    def agent():
        open_session(day)
        git(tmp_path, day["practice"], "commit", "-q", "--allow-empty", "-m", "Know how much is left")

    seen = b""

    def until(word, timeout=60):
        nonlocal seen
        end = time.monotonic() + timeout
        while word.encode() not in seen:
            assert time.monotonic() < end, seen.decode(errors="replace")
            if select.select([fd], [], [], 0.5)[0]:
                try:
                    data = os.read(fd, 65536)
                except OSError:
                    data = b""
                assert data, seen.decode(errors="replace")
                for _ in range(data.count(b"\x1b[6n")):     # the shell asks the terminal where its cursor is
                    os.write(fd, b"\x1b[1;1R")
                seen += data
        shown, seen = seen.split(word.encode(), 1)
        return shown.decode(errors="replace")

    shown = ""
    try:
        for word, answer, act in (("My own", "1", None),
                                  ("Write it?", "y", None), ("Create this folder?", "y", None),
                                  ("agent is done", "", None), ("agent is done", "", agent),
                                  ("and compare?", "n", None), ("An SQLite database", "1", None),
                                  ("Write it?", "n", None)):
            shown += until(word)
            if act:
                act()
            os.write(fd, answer.encode() + b"\r")
        until("1 step(s) left")
    finally:
        os.close(fd)
        os.waitpid(pid, 0)
    assert "Know how much is left" in shown and re.search(r"Yours to judge\. Your rule: .*say why", shown)
    assert RULE in day["rules"].read_text(encoding="utf-8")
