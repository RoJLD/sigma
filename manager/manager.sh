#!/bin/sh
# Sigma Manager on Linux: the bootstrap of manager.ps1.
#
# The Manager is one PowerShell script, and a bare Linux machine has no PowerShell. This script needs only a POSIX
# shell: when pwsh is there it runs manager.ps1 with the same arguments; when it is not, it prints how PowerShell
# arrives (an archive from its vendor's releases into your home, its sha256 pinned here, no sudo), and fetches it
# only on --bootstrap or -Apply. It never runs sudo: system packages that are missing are one line for you, run by
# this script only when it already runs as root (a container).
#
#   sh manager.sh -Preset agent-pilot             the plan (with no pwsh yet: the bootstrap's plan)
#   sh manager.sh --bootstrap -Preset agent-pilot fetch PowerShell alone, then the Manager's plan
#   sh manager.sh -Preset agent-pilot -Apply      fetch PowerShell if needed, then run the plan
#
# Exit: manager.ps1's (0 done, 1 failed, 2 refused); 2 when the bootstrap needs a gesture of yours first.
# The version and the hashes are the ones the Brain's own preflight pins at v0.14.0 (the vendor's hashes.sha256).

set -u

pwsh_version=7.6.11
pwsh_sha256_x64=8c0150127a24e1d2058b725d205fde9c64217934f9ff7bb1b5e14ccc68a2d798
pwsh_sha256_arm64=92e565d57588b625d3f086b94101bc5b1250cc22d07f50b02b1f7313fee7ebb0

here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
home=${HOME:?HOME is not set}
local_bin="$home/.local/bin"
dest="$home/.local/share/powershell/$pwsh_version"
cache="$home/.cache/sigma-manager"

say() { printf '%-9s%s\n' "$1" "$2"; }
have() { command -v "$1" >/dev/null 2>&1; }

# --bootstrap is this script's own switch; everything else goes to manager.ps1 as it is
apply=no; bootstrap=no; n=$#; i=0
while [ "$i" -lt "$n" ]; do
    a=$1; shift; i=$((i + 1))
    case $a in
        --bootstrap) bootstrap=yes; continue ;;
        -Apply|-apply|--apply) apply=yes ;;
    esac
    set -- "$@" "$a"
done

# PowerShell reports its start and looks for its updates unless told not to: the Manager calls no other host.
export POWERSHELL_TELEMETRY_OPTOUT=1 POWERSHELL_UPDATECHECK=Off DOTNET_CLI_TELEMETRY_OPTOUT=1

pwsh=''
if have pwsh; then pwsh=$(command -v pwsh); elif [ -x "$local_bin/pwsh" ]; then pwsh="$local_bin/pwsh"; fi

if [ -z "$pwsh" ]; then
    kernel=$(uname -s); arch=$(uname -m); sum=''; pwsh_arch=''
    case $arch in
        x86_64|amd64) pwsh_arch=x64; sum=$pwsh_sha256_x64 ;;
        aarch64|arm64) pwsh_arch=arm64; sum=$pwsh_sha256_arm64 ;;
    esac
    musl=no
    if have ldd && ldd --version 2>&1 | grep -qi musl; then musl=yes; fi
    if [ "$kernel" != Linux ] || [ -z "$pwsh_arch" ] || [ "$musl" = yes ]; then
        say refused "no PowerShell here and no archive this bootstrap knows for $kernel $arch (musl: $musl): install PowerShell 7 yourself, then run this again"
        exit 2
    fi
    file="powershell-$pwsh_version-linux-$pwsh_arch.tar.gz"
    url="https://github.com/PowerShell/PowerShell/releases/download/v$pwsh_version/$file"

    # what the fetch and PowerShell itself need from the system
    pm=''
    for p in apt-get dnf; do if have "$p"; then pm=$p; break; fi; done
    icu=no
    for f in /usr/lib/*/libicuuc.so.* /usr/lib64/libicuuc.so.* /usr/lib/libicuuc.so.* /lib/*/libicuuc.so.*; do
        if [ -e "$f" ]; then icu=yes; break; fi
    done
    pkgs=''
    if ! have curl && ! have wget; then pkgs="$pkgs curl"; fi
    if [ ! -e /etc/ssl/certs/ca-certificates.crt ] && [ ! -e /etc/pki/tls/certs/ca-bundle.crt ]; then pkgs="$pkgs ca-certificates"; fi
    if ! have tar; then pkgs="$pkgs tar"; fi
    if [ "$icu" = no ]; then
        case $pm in apt-get) pkgs="$pkgs libicu-dev" ;; *) pkgs="$pkgs libicu" ;; esac
    fi
    pkgs=${pkgs# }
    case $pm in
        apt-get) pkg_line="apt-get update && apt-get install -y $pkgs" ;;
        dnf) pkg_line="dnf install -y $pkgs" ;;
        *) pkg_line='' ;;
    esac
    root=no
    if [ "$(id -u)" = 0 ]; then root=yes; fi

    say note "PowerShell is not on this machine, and the Manager is a PowerShell script: the bootstrap brings it first"
    step=0
    if [ -n "$pkgs" ]; then
        step=$((step + 1))
        if [ "$root" = yes ] && [ -n "$pkg_line" ]; then say plan "$step.  install  the system's packages ($pkgs): $pkg_line"
        elif [ -n "$pkg_line" ]; then say plan "$step.  yours    your gesture, one line as administrator: sudo sh -c '$pkg_line'"
        else say plan "$step.  yours    your gesture: install these with your system's package manager: $pkgs"; fi
    fi
    step=$((step + 1))
    say plan "$step.  fetch    PowerShell $pwsh_version into $dest (about 70 MB, sha256 $sum)"
    say '' "             $url"
    step=$((step + 1))
    say plan "$step.  link     $local_bin/pwsh"
    if [ "$apply" = no ] && [ "$bootstrap" = no ]; then
        echo
        echo "(plan only: nothing was changed; --bootstrap fetches PowerShell alone and then shows the Manager's plan, -Apply runs everything)"
        exit 0
    fi

    if [ -n "$pkgs" ]; then
        if [ "$root" = yes ] && [ -n "$pkg_line" ]; then
            say apply "the system's packages ($pkgs)"
            if ! DEBIAN_FRONTEND=noninteractive sh -c "$pkg_line" >"/tmp/sigma-manager-packages.log" 2>&1; then
                say failed "the package install failed: see /tmp/sigma-manager-packages.log"
                exit 1
            fi
        else
            echo
            if [ -n "$pkg_line" ]; then
                echo "stopped: run this line first, then run the Manager again:"
                echo "  sudo sh -c '$pkg_line'"
            else
                echo "stopped: install these with your system's package manager first, then run the Manager again: $pkgs"
            fi
            exit 2
        fi
    fi
    say apply "PowerShell $pwsh_version"
    mkdir -p "$dest" "$local_bin" "$cache" || exit 1
    if have curl; then curl -fsSL -o "$cache/$file" "$url" || { say failed "the download failed: $url"; exit 1; }
    else wget -q -O "$cache/$file" "$url" || { say failed "the download failed: $url"; exit 1; }; fi
    if ! printf '%s  %s\n' "$sum" "$cache/$file" | sha256sum -c - >/dev/null 2>&1; then
        say failed "the archive's sha256 is not the pinned one: nothing was unpacked ($cache/$file)"
        exit 1
    fi
    tar -xzf "$cache/$file" -C "$dest" || { say failed "the archive could not be unpacked"; exit 1; }
    rm -f "$cache/$file"; rmdir "$cache" 2>/dev/null
    chmod +x "$dest/pwsh" && ln -sf "$dest/pwsh" "$local_bin/pwsh" || exit 1
    pwsh="$local_bin/pwsh"
    say ok "PowerShell $pwsh_version ($pwsh)"
    echo
fi

PATH="$local_bin:$PATH"; export PATH
exec "$pwsh" -NoProfile -File "$here/manager.ps1" "$@"
