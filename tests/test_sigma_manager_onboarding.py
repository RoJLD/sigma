"""Sigma's Manager, its onboarding: the setup code, several profiles of one person, « Mes infos », the guides and what
is asked later. Run as test_sigma_manager.py runs it, with its helpers.
"""

import json
import re
import shutil
import subprocess

import pytest

from test_sigma_manager import (
    CATALOGUE, ENGINE, LINK, MANAGER, SHELL, TRIAL, WINDOWS, apply_args, catalogue, fake, manager, needs_shell, producer,
    report,
)

# ---------------------------------------------------------------- the setup code


FUNCTIONS = ("P", "Find-ById", "Get-PublicPresets", "New-Setup", "Get-SetupKey", "Get-Code", "Read-Code")


def run_functions(tmp_path, body):
    """The script's own functions alone, read out of it, with the code's tables: what body prints."""
    script = tmp_path / "functions.ps1"
    names = ", ".join(f"'{n}'" for n in FUNCTIONS)
    script.write_text(f"""$ast = [Management.Automation.Language.Parser]::ParseFile('{MANAGER}', [ref]$null, [ref]$null)
foreach ($name in {names}) {{
    $f = $ast.Find({{ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name }}, $true)
    . ([scriptblock]::Create($f.Extent.Text))
}}
foreach ($line in [IO.File]::ReadAllLines('{MANAGER}')) {{ if ($line -match '^\\$code[A-Z]') {{ . ([scriptblock]::Create($line)) }} }}
$cat = [IO.File]::ReadAllText('{CATALOGUE}', [Text.Encoding]::UTF8) | ConvertFrom-Json
{body}
""", encoding="ascii")
    cmd = [SHELL, "-NoProfile"] + (["-ExecutionPolicy", "Bypass"] if WINDOWS else []) + ["-File", str(script)]
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=600, stdin=subprocess.DEVNULL)
    assert r.returncode == 0 and not r.stderr, r.stderr
    return r.stdout.split()


EVERY_SETUP = """$sets = foreach ($p in 'home-desk', 'agent-pilot', 'workshop', 'homelab', 'small-team') {
    foreach ($a in $codeAgents) { foreach ($m in $codeMachines) { foreach ($l in $codeLevels) { foreach ($k in 0..80) {
        $with = @(); $without = @(); $rest = $k
        foreach ($id in 'brain', 'hub', 'apps', 'mesh') { if ($rest % 3 -eq 1) { $with += $id } elseif ($rest % 3 -eq 2) { $without += $id }; $rest = [int][math]::Floor($rest / 3) }
        New-Setup $p $a $m $with $without $l } } } } }
"""


@needs_shell
def test_every_setup_has_its_own_code_and_reads_back_the_same(tmp_path):
    out = run_functions(tmp_path, EVERY_SETUP + """$seen = New-Object 'System.Collections.Generic.HashSet[string]'; $bad = 0
foreach ($s in $sets) { $c = Get-Code $cat $s; [void]$seen.Add($c); $r = Read-Code $cat $c
    if ($c -notmatch '^[0-9A-Z]{4}-[0-9A-Z]{2}$' -or -not $r.ok -or (Get-SetupKey $r.setup) -ne (Get-SetupKey $s)) { $bad++ } }
"$(@($sets).Count) $($seen.Count) $bad"
""")
    assert out == ["10935", "10935", "0"]


@needs_shell
def test_one_wrong_character_or_two_swapped_are_refused(tmp_path):
    """A sample of the codes, every single wrong character of each, and every swap among the first four."""
    out = run_functions(tmp_path, EVERY_SETUP + """$tried = 0; $passed = 0
for ($i = 0; $i -lt $sets.Count; $i += 547) {
    $c = (Get-Code $cat $sets[$i]).Replace('-', '')
    for ($at = 0; $at -lt 6; $at++) { foreach ($x in $codeAlphabet.ToCharArray()) { if ($x -ne $c[$at]) {
        $tried++; if ((Read-Code $cat ($c.Substring(0, $at) + $x + $c.Substring($at + 1))).ok) { $passed++ } } } }
    for ($at = 0; $at -lt 3; $at++) { if ($c[$at] -ne $c[$at + 1]) {
        $tried++; if ((Read-Code $cat ($c.Substring(0, $at) + $c[$at + 1] + $c[$at] + $c.Substring($at + 2))).ok) { $passed++ } } }
}
"$tried $passed"
""")
    assert int(out[0]) > 3000 and out[1] == "0"


@needs_shell
def test_a_later_version_and_an_unknown_number_are_refused_by_name(tmp_path):
    """Version 2 in six characters, version 2 in eight, a preset number the catalogue lacks, and a lower-case code
    with an O for a zero, which reads."""
    out = run_functions(tmp_path, """function Raw([int]$v) { $k = $v % 1021; $o = ''; foreach ($n in 32768, 1024, 32, 1) { $o += $codeAlphabet[[int][math]::Floor($v / $n) % 32] }; $o + $codeAlphabet[[int][math]::Floor($k / 32)] + $codeAlphabet[$k % 32] }
(Read-Code $cat (Raw (2 * 131072 + 5))).why; (Read-Code $cat '8ABCDEFG').why
(Read-Code $cat (Raw (131072 + 50 * 2187))).why; (Read-Code $cat 'ABC').why; (Read-Code $cat 'ABUD-EF').why
$c = Get-Code $cat (New-Setup 'home-desk' 'cloud' 'one' @() @() '')
$c; (Read-Code $cat $c.ToLowerInvariant().Replace('0', 'o')).ok
$cat.presets | Where-Object { $_.id -eq 'home-desk' } | ForEach-Object { $_.number = 40 }
(Get-Code $cat (New-Setup 'home-desk' 'cloud' 'one' @() @() '')) -ne $c
""")
    assert out[:5] == ["version", "version", "unknown", "length", "alphabet"] and out[6:] == ["True", "True"]


def test_the_numbers_a_code_holds_never_move():
    """A code written on paper outlives a catalogue: a number is given once. This list only grows."""
    cat = catalogue()
    assert {b["id"]: b.get("number") for b in cat["bricks"]} == {"brain": 1, "hub": 2, "apps": 3, "mesh": 4, "lab": None}
    assert {p["id"]: p["number"] for p in cat["presets"] if p.get("audience") == "public"} == {
        "home-desk": 1, "agent-pilot": 2, "workshop": 3, "homelab": 4, "small-team": 5}
    produce = producer()
    parts = json.loads((TRIAL / "catalogue" / "parts.json").read_text(encoding="utf-8"))
    for change, word in ((lambda p: p["parts"][1].update(number=1), "share a number"),
                         (lambda p: p["presets"][1].update(number=0), "whole number"),
                         (lambda p: p["parts"][1].pop("number"), "no number"),
                         (lambda p: p["parts"][1].update(of="house"), "of is")):
        broken = json.loads(json.dumps(parts))
        change(broken)
        with pytest.raises(produce.Refused, match=word):
            produce.join(ENGINE, broken, "2026-01-02T00:00:00Z")


@needs_shell
def test_a_code_carries_the_setup_to_another_machine_and_no_identity(tmp_path, fake):
    one, two = {"SIGMA_HOME": str(tmp_path / "one")}, {"SIGMA_HOME": str(tmp_path / "two")}
    code, out, err = manager(tmp_path, "-Invite", env=one)
    assert code == 2 and "no setup is kept" in err
    args = ("-Preset", "workshop", "-Machines", "some", "-With", "apps", "-Without", "hub", "-Tier", "lite",
            "-EngineDir", fake["clone"], "-BrainDir", fake["brain"], "-Owner", "Ada Example", "-Apply")
    code, first, err = report(tmp_path, *args, catalogue=fake["catalogue"], env=one)
    assert code == 0, err
    code, invite, err = report(tmp_path, "-Invite", catalogue=fake["catalogue"], env=one)
    assert invite["code"] == first["code"] and "Ada" not in json.dumps(invite)
    shutil.rmtree(fake["home"] / "venv")                                        # the second machine has no Brain yet
    join = ("-Code", invite["code"].lower(), "-EngineDir", tmp_path / "clone2", "-BrainDir", tmp_path / "brain2")
    code, plan, err = report(tmp_path, *join, catalogue=fake["catalogue"], env=two)
    assert code == 0 and plan["mode"] == "plan" and not (tmp_path / "two").exists(), err
    assert (plan["sum"], plan["who"]) == (first["sum"], first["who"])
    yours = [s["command"] for s in plan["steps"] if s["kind"] == "yours"]
    assert yours[0] == "gh auth login" and LINK in yours and "brain vault device init" in yours
    assert not any("--interactive" in c for c in yours), "the brain comes from the first machine, not from a wizard"
    code, out, err = manager(tmp_path, *join, "-Apply", catalogue=fake["catalogue"], env=two)
    assert code == 0 and re.search(r"\d+ steps done by the Manager, 8 gestures of yours", out), out + err
    # the same command run again finds the same profile: no second one
    code, out, err = manager(tmp_path, *join, "-Apply", catalogue=fake["catalogue"], env=two)
    assert code == 0 and not (tmp_path / "two" / "profiles").exists(), out + err
    code, out, err = manager(tmp_path, "-Code", invite["code"], "-Preset", "homelab", env=two)
    assert code == 2 and "without -Preset" in err


# ---------------------------------------------------------------- several profiles of one person


def states(tmp_path):
    root = tmp_path / "sigma"
    return [json.loads(p.read_text(encoding="utf-8")) for p in
            [root / "state.json", *sorted(root.glob("profiles/*/state.json"))]]


@needs_shell
def test_a_state_written_before_the_profiles_is_kept_where_it_is(tmp_path):
    """Nothing migrates: the first profile stays in state.json; its next write gives it an id and keeps its parts."""
    old = {"schema": "sigma.manager.state/v1", "updated": "2026-12-11T10:00:00Z", "manager": "0.1.0",
           "preset": "agent-pilot", "agents": "cloud", "machines": "one", "a_later_key": 1,
           "parts": {"brain": {"version": "0.11.0", "installed_at": "2026-12-11T10:00:00Z", "dir": "x"}}}
    (tmp_path / "sigma").mkdir()
    path = tmp_path / "sigma" / "state.json"
    path.write_text(json.dumps(old), encoding="utf-8")
    code, doc, err = report(tmp_path, "-Status")
    assert code == 0 and doc["machine"]["profiles"][0]["name"] == "Agent pilot", err
    assert json.loads(path.read_text(encoding="utf-8")) == old, "-Status writes nothing"
    code, out, err = manager(tmp_path, "-ProfileName", "main", "-Label", "home", "-Apply")
    assert code == 0, out + err
    (new,) = states(tmp_path)
    assert new["profile"]["label"] == "home" and re.fullmatch("p-[0-9a-f]{12}", new["profile"]["id"])
    assert new["parts"] == old["parts"] and new["preset"] == "agent-pilot"


@needs_shell
def test_a_second_profile_only_adds_and_the_sum_is_computed(tmp_path):
    def run(*args):
        code, doc, err = report(tmp_path, *args)
        assert code == 0, err
        return doc
    run("-Preset", "home-desk", "-Apply")
    doc = run("-ProfileName", "work", "-Preset", "homelab", "-Agents", "none")
    assert doc["machine_sum"] == ["hub", "apps", "mesh"] and len(states(tmp_path)) == 1, "a plan writes nothing"
    run("-ProfileName", "work", "-Preset", "homelab", "-Agents", "none", "-Apply")
    run("-ProfileName", "Garden club", "-Preset", "home-desk", "-Without", "hub", "-Apply")
    assert len(states(tmp_path)) == 3 and all("sum" not in s for s in states(tmp_path)), "the union is never stored"
    # the same command again changes nothing, whatever the letters' case
    before = states(tmp_path)
    run("-ProfileName", "WORK", "-Preset", "homelab", "-Agents", "none", "-Apply")
    assert states(tmp_path) == before
    machine = run("-Status")["machine"]
    assert {r["id"]: r["wanted_by"] for r in machine["sum"]} == {
        "hub": ["Home desk"], "apps": ["Home desk", "Garden club"], "mesh": ["work"]}
    code, out, err = manager(tmp_path, "-Status")
    assert "a profile is not a wall" in out and "keeps no list of your machines" in out
    # leaving: the setup stops counting, and nothing else moves
    plan = run("-LeaveProfile", "work")
    assert plan["of_the_machine"] == ["mesh"] and plan["offered"] == [] and states(tmp_path) == before
    run("-LeaveProfile", "work", "-Apply")
    assert [r["id"] for r in run("-Status")["machine"]["sum"]] == ["hub", "apps"] and len(states(tmp_path)) == 3
    assert run("-LeaveProfile", "work", "-Apply")["change"] == ""
    run("-ReturnProfile", "work", "-Apply")
    assert [r["id"] for r in run("-Status")["machine"]["sum"]] == ["hub", "apps", "mesh"]
    log = (tmp_path / "sigma" / "manager.log.jsonl").read_text(encoding="utf-8")
    assert [json.loads(x)["change"] for x in log.splitlines()] == ["new", "new", "new", "left", "back"]
    assert "Garden" not in log, "the log names a profile by its id"


@needs_shell
def test_a_part_nobody_wants_is_offered_and_never_uninstalled(tmp_path, fake):
    for args in (["-Preset", "home-desk"], ["-ProfileName", "work", "-Preset", "agent-pilot", "-EngineDir", fake["clone"],
                                            "-BrainDir", fake["brain"]]):
        code, out, err = manager(tmp_path, *args, "-Apply", catalogue=fake["catalogue"])
        assert code == 0, out + err
    code, doc, err = report(tmp_path, "-LeaveProfile", "work", "-Apply", catalogue=fake["catalogue"])
    assert code == 0 and doc["offered"] == ["brain"], err
    code, doc, err = report(tmp_path, "-Status", catalogue=fake["catalogue"])
    brain = next(p for p in doc["parts"] if p["id"] == "brain")
    assert brain["installed"] == "9.9.9" and brain["by_manager"] is True


@needs_shell
def test_profile_refusals_and_files_of_a_later_version(tmp_path):
    code, _, err = manager(tmp_path, "-LeaveProfile", "work")
    assert code == 2 and "no profile is called work" in err
    for args, word in ((["-Status", "-Later"], "one moment at a time"), (["-Label", "x"], "give both"),
                       (["-ProfileName", "x" * 25, "-Preset", "home-desk"], "cannot be a profile's name"),
                       (["-InfoName", "Ada"], "goes with -Infos")):
        code, _, err = manager(tmp_path, *args)
        assert code == 2 and word in err, (args, err)
    (tmp_path / "sigma").mkdir()
    path = tmp_path / "sigma" / "state.json"
    for text, word in (('{"schema": "sigma.manager.state/v2"}', "sigma.manager.state/v2"), ("{ cut off", "cannot be read")):
        path.write_text(text, encoding="utf-8")
        code, _, err = manager(tmp_path, "-Preset", "home-desk", "-Apply")
        assert code == 2 and word in err and path.read_text(encoding="utf-8") == text, err


# ---------------------------------------------------------------- how to reach you


@needs_shell
def test_the_infos_are_optional_local_and_say_word_for_word_what_is_written(tmp_path):
    path = tmp_path / "sigma" / "infos.json"
    args = ("-Infos", "-InfoName", "Ada Example", "-InfoMail", "ada@example.invalid", "-InfoPhone", "+33 6 00 00 00 00",
            "-Channel", "ntfy", "-NotifyFor", "all")
    code, out, err = manager(tmp_path, *args)
    # Windows PowerShell writes two spaces after a colon
    assert code == 0 and '"mail": "ada@example.invalid"' in out.replace(":  ", ": ") and not path.exists(), out + err
    code, out, err = manager(tmp_path, *args, "-Apply")
    assert code == 0 and "brain notify setup ntfy" in out and "BRAIN_NTFY_TOPIC" in out, out + err
    assert json.loads(path.read_text(encoding="utf-8")) == {
        "schema": "sigma.infos/v1", "name": "Ada Example", "mail": "ada@example.invalid", "phone": "+33 6 00 00 00 00",
        "notify": {"channel": "ntfy", "about": "all"}}
    if not WINDOWS:
        assert path.stat().st_mode & 0o077 == 0, "this account alone reads it"
    # an agent reads which lines are filled, never what they hold; the other files hold none of it
    code, out, err = manager(tmp_path, "-Infos", "-Json")
    assert "ada@" not in out and json.loads(out)["infos"]["fields"] == ["name", "mail", "phone", "notify"]
    code, out, err = manager(tmp_path, "-Preset", "home-desk", "-Apply")
    code, invite, err = manager(tmp_path, "-Invite")
    others = "".join(p.read_text(encoding="utf-8") for p in (tmp_path / "sigma").rglob("*") if p.is_file() and p != path)
    assert "Ada" not in others + invite and "+33" not in others + invite
    # a line taken out, then the whole file
    code, out, err = manager(tmp_path, "-Infos", "-Channel", "none", "-NotifyFor", "alerts", "-Apply")
    assert "notify" not in json.loads(path.read_text(encoding="utf-8")), out + err
    code, out, err = manager(tmp_path, "-Infos", "-Erase")
    assert path.exists() and "plan only" in out
    code, out, err = manager(tmp_path, "-Infos", "-Erase", "-Apply")
    assert code == 0 and not path.exists()


@needs_shell
def test_the_infos_refuse_what_does_not_hold_and_write_nothing_when_skipped(tmp_path):
    for args, word in ((["-InfoMail", "ada@"], "something is missing"), (["-InfoPhone", "call me"], "phone number")):
        code, _, err = manager(tmp_path, "-Infos", *args, "-Apply")
        assert code == 2 and word in err
    code, out, err = manager(tmp_path, "-Infos", "-Apply")
    assert code == 0 and "nothing is noted" in out and not (tmp_path / "sigma").exists(), out + err


# ---------------------------------------------------------------- the guides and what is asked later


@needs_shell
def test_the_guides_name_every_gesture_and_run_none(tmp_path, fake):
    code, out, err = manager(tmp_path, "-Guide", "uninstall", catalogue=fake["catalogue"])
    assert code == 0 and "nothing is installed here" in out, err
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"])
    assert code == 0, out + err
    before = sorted(str(p) for p in tmp_path.rglob("*") if ".git" not in p.parts)
    code, doc, err = report(tmp_path, "-Guide", "update", catalogue=fake["catalogue"])
    (part,) = doc["parts"]
    assert [s["command"] for s in part["steps"]] == ["brain update --check", "brain update", "brain doctor", "", ""]
    code, doc, err = report(tmp_path, "-Guide", "uninstall", "-BrainDir", fake["brain"], catalogue=fake["catalogue"])
    (part,) = doc["parts"]
    assert [s["command"] for s in part["steps"]] == ["brain uninstall", "brain uninstall --apply", ""]
    assert str(fake["clone"]) in part["steps"][-1]["text"] and part["wanted_by"] == ["Agent pilot"]
    assert "<stores>" in part["steps_with_traces"][1]["command"], "no confirmation is typed for the person"
    code, out, err = manager(tmp_path, "-Guide", "uninstall", "-BrainDir", fake["brain"], catalogue=fake["catalogue"])
    assert str(fake["brain"]) in out and "never from an agent's session" in out and "nothing was run" in out
    after = sorted(str(p) for p in tmp_path.rglob("*") if ".git" not in p.parts)
    assert [p for p in after if "facts-" not in p] == [p for p in before if "facts-" not in p]


@needs_shell
def test_what_is_asked_later_says_who_keeps_it_and_never_guesses_a_state(tmp_path, fake):
    code, out, err = manager(tmp_path, *apply_args(fake), "-Apply", catalogue=fake["catalogue"])
    assert code == 0, out + err
    code, doc, err = report(tmp_path, "-Later", catalogue=fake["catalogue"])
    rows = {r["key"]: r for r in doc["later"]}
    assert rows["device"]["state"] == "see", "the stub answers nothing to brain vault status: no state is claimed"
    assert rows["mesh"]["state"] == "planned" and rows["infos"]["state"] == "open"
    texts = json.loads((TRIAL / "manager.texts.json").read_text(encoding="utf-8"))
    base = next(d for d in catalogue()["distributions"] if d["id"] == "base")
    keys = [f"later_{w}_{r['key']}" for r in base["later"] for w in ("when", "what", "kept")]
    keys += [f"guide_{r['key']}" for sheet in base["sheets"].values() for r in sheet]
    keys += [f"join_{r['key']}" for r in base["install"]["first_run"]["join"] if r["key"] != "connect"]
    keys += [f"code_{w}" for w in ("length", "alphabet", "check", "version", "unknown")]
    assert not [k for k in keys if k not in texts["en"]], "the catalogue names a line the texts lack"
