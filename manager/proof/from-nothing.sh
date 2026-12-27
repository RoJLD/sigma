#!/bin/sh
# The Manager's proof on a bare Linux machine: from nothing to a working Brain.
#
# Run inside a container that holds nothing but its base image, with the manager/ folder mounted read only at /m:
#
#   docker run --rm -v <this folder>:/m:ro ubuntu:24.04 sh /m/proof/from-nothing.sh
#
# It says what the machine holds, runs the Manager as a stranger would (the bootstrap, then the plan's apply), then
# reads back what was installed: the Manager's state and log, the Brain's version, the person's own brain, the
# settings moment, a second apply, which must change nothing, and the first day, with no agent. Every line is its
# evidence; exit 0 only when the first apply, the version, the brain's check, the second apply and the first day hold.

set -u
owner='Ada Example'
own=${SIGMA_HOME:-$HOME/.sigma}     # the Manager's own folder
fail=0
note() { printf '\n== %s\n' "$1"; }

note "the machine before"
. /etc/os-release
echo "system: $PRETTY_NAME ($(uname -m)); user: $(id -un) (uid $(id -u))"
for t in python3 git pwsh curl; do printf '%s: %s\n' "$t" "$(command -v "$t" || echo none)"; done
echo "home: $(ls -A "$HOME" | tr '\n' ' ')"

note "the plan, before anything is fetched (the bootstrap's own)"
sh /m/manager.sh -Preset agent-pilot -Owner "$owner" -Lang en
echo "exit=$?"

note "the apply"
sh /m/manager.sh -Preset agent-pilot -Owner "$owner" -Lang en -Apply
code=$?
echo "exit=$code"
[ "$code" = 0 ] || fail=1

note "what the Manager wrote"
cat "$own/state.json" 2>/dev/null || { echo "no state.json"; fail=1; }
echo "log lines: $(wc -l < "$own/manager.log.jsonl" 2>/dev/null || echo 0)"

note "the Brain"
"$HOME/.brain/venv/bin/brain" --version || fail=1
ls "$HOME/my-brain" 2>/dev/null | tr '\n' ' '; echo
# the check's own exit code, not the last command's of a pipe: a failed check fails the proof
if cd "$HOME/my-brain" 2>/dev/null; then
    out=$("$HOME/.brain/venv/bin/brain" check 2>&1); rc=$?
    printf '%s\n' "$out" | tail -3
    echo "check exit=$rc"
    [ "$rc" = 0 ] || fail=1
    "$HOME/.brain/venv/bin/brain" profile 2>&1 | head -6
    cd "$HOME" || exit 1
else
    echo "no brain in $HOME/my-brain"; fail=1
fi

note "the settings moment"
sh /m/manager.sh -Status -Lang en
echo "exit=$?"

note "a second apply changes nothing"
sh /m/manager.sh -Preset agent-pilot -Owner "$owner" -Lang en -Apply
code=$?
echo "exit=$code"
[ "$code" = 0 ] || fail=1
echo "log lines: $(wc -l < "$own/manager.log.jsonl" 2>/dev/null || echo 0)"

note "the first day: a rule written, given back by the hook a session runs, a gesture refused"
rule='Commit messages are one line and say why, not what.'
out=$(sh /m/manager.sh -FirstDay -Rule "$rule" -Lang en -Apply 2>&1); code=$?
printf '%s\n' "$out"
echo "exit=$code"
[ "$code" = 0 ] || fail=1
grep -qF -- "- $rule" "$HOME/my-brain/rules/global.md" || { echo "the rule is not in the brain"; fail=1; }
printf '%s\n' "$out" | grep -q 'what every new linked session gets' || { echo "the hook does not give the rule back"; fail=1; }
printf '%s\n' "$out" | grep -q 'refused before it runs' || { echo "the guard refused nothing"; fail=1; }
[ -z "$(git -C "$HOME/my-brain" status --porcelain)" ] || { echo "the brain has uncommitted changes"; fail=1; }

note "verdict"
if [ "$fail" = 0 ]; then echo "go: from nothing to a working Brain through the Manager"; else echo "no-go"; fi
exit "$fail"
