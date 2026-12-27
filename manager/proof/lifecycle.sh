#!/bin/sh
# The Manager's proof after the install, on a bare Linux machine: install, then update, uninstall, install again and
# purge, or what goes wrong on the way (lifecycle.ps1 says which, and holds every expectation).
#
#   docker run --rm -v <this folder>:/m:ro ubuntu:24.04 sh /m/proof/lifecycle.sh [root|user] [cycle|failures|all] [FROM]
#
# root: as from-nothing.sh, an administrator with no git identity. user (the default): a new account with no
# administrator's rights and a git identity; this script then plays the administrator, and runs the one line the
# Manager prints for them, nothing else.
#
# all (root only): both, one after the other, as Windows runs them.
#
# FROM: the release to start from (0.12.0, say), when the catalogue already names the latest one: an update needs an
# older Brain. The Manager then runs from a copy of this folder whose catalogue names FROM.
#
# It installs and removes, so it refuses a home that is not new. Exit 0: go; 1: no-go; 2: refused.

set -u
who=${1:-user}
scenario=${2:-cycle}
here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
from=${3:-}

refuse() { echo "refused: $1" >&2; exit 2; }
case $who in root|user) ;; *) refuse "$who: root or user" ;; esac
case $scenario in cycle|failures|all) ;; *) refuse "$scenario: cycle, failures or all" ;; esac
case $from in *[!0-9.]*) refuse "$from: a release, as 0.12.0" ;; esac
for d in .brain .sigma brain my-brain; do
    if [ -e "$HOME/$d" ]; then refuse "this home is not new: it holds $d ($HOME). Run this in a throwaway container"; fi
done

if [ -n "$from" ]; then
    copy=$(mktemp -d) && cp "$here"/../manager.* "$here"/../catalogue.json "$copy/" && mkdir "$copy/proof" && cp "$here"/lifecycle.* "$copy/proof/" || exit 1
    now=$(sed -n 's/^ *"ref": "v\([0-9.]*\)".*/\1/p' "$copy/catalogue.json" | head -1)
    [ -n "$now" ] || refuse "the catalogue names no release"
    sed "s/$(printf %s "$now" | sed 's/\./\\./g')/$from/g" "$copy/catalogue.json" > "$copy/c" && mv "$copy/c" "$copy/catalogue.json" && chmod -R a+rX "$copy"
    echo "== the catalogue names $now; this proof starts from $from"
    here="$copy/proof"
fi
manager="$here/../manager.sh"

if [ "$who" = user ]; then
    [ "$(id -u)" = 0 ] || refuse "not root: this script creates the account it proves with, in a throwaway container"
    ! id ada >/dev/null 2>&1 || refuse "the account ada is already there: not a throwaway container"
    useradd -m -s /bin/sh ada || exit 1
    sudo() { "$@"; }    # the administrator's own shell: the printed line runs as it is
    tries=0
    while :; do
        tries=$((tries + 1))
        echo "== the Manager as a user with no rights (run $tries)"
        out=$(su ada -c "cd && sh '$manager' -Preset agent-pilot -Lang en -Apply" 2>&1); code=$?
        # the last run is the whole install: it is made below, by the account itself
        line=$(printf '%s\n' "$out" | sed -n 's/^ *\(sudo .*\)$/\1/p' | tail -1)
        [ "$code" = 2 ] && [ -n "$line" ] && [ "$tries" -lt 4 ] || break
        echo "the Manager stopped and printed the administrator's line: $line"
        (eval "$line") >/tmp/admin.log 2>&1 || { tail -20 /tmp/admin.log; echo "no-go: that line failed"; exit 1; }
    done
    printf '%s\n' "$out" | tail -12
    [ "$code" = 0 ] || { echo "no-go: the install exited $code"; exit 1; }
    su ada -c "git config --global user.name 'Ada Example' && git config --global user.email ada@example.invalid" || exit 1
    echo "== their own brain, created by a second run with a name"
    su ada -c "cd && sh '$manager' -Preset agent-pilot -Owner 'Ada Example' -Lang en -Apply" | tail -12
    exec su ada -c "cd && PATH=\$HOME/.local/bin:\$PATH POWERSHELL_TELEMETRY_OPTOUT=1 POWERSHELL_UPDATECHECK=Off pwsh -NoProfile -File '$here/lifecycle.ps1' -Scenario $scenario"
fi

sh "$manager" -Preset agent-pilot -Owner 'Ada Example' -Lang en -Apply | tail -12
[ -x "$HOME/.brain/venv/bin/brain" ] || { echo "no-go: the install left no brain command"; exit 1; }
export POWERSHELL_TELEMETRY_OPTOUT=1 POWERSHELL_UPDATECHECK=Off DOTNET_CLI_TELEMETRY_OPTOUT=1
PATH="$HOME/.local/bin:$PATH" exec pwsh -NoProfile -File "$here/lifecycle.ps1" -Scenario "$scenario"
