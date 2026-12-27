<#
.SYNOPSIS
The Manager's proof after the install: an update, an uninstall, an install again and a purge, on a throwaway machine.

.DESCRIPTION
from-nothing.sh (Linux) and windows-new-account.ps1 (Windows) prove the way in. This one starts where they end: a Brain
the Manager installed for "Ada Example", in a container or in a new local account. It runs the commands the Manager
prints (it runs none itself yet), as a person would, and reads back what each one did.

  -Scenario cycle      the update, what the Manager says after it, the uninstall, the install again, the purge
  -Scenario failures   an update with no network, one whose download stops, one killed half way; an install killed half
                       way; each must leave a Brain that answers, or be put right by the same command run again

  -Scenario all        failures, then the first version put back and a git identity given, then cycle: one account
                       proves both (what Windows runs, where an account is a gesture and a container is not there)

  Linux, in a container:        sh proof/lifecycle.sh (it installs first, then runs this script)
  Windows, in the new account:  powershell -NoProfile -ExecutionPolicy Bypass -File proof\lifecycle.ps1 -Scenario all -To <the shared folder>

An update needs a version behind the latest. When the install's proof put the latest one, this script takes it out,
sets that brain aside (my-brain-before-lifecycle) and has the Manager install -From, with a copy of its catalogue that
names it. The Manager keeps that copy to the end: a catalogue behind the engine is what a person has between an
engine's release and the Manager's next one.

It removes what it finds, so it refuses (exit 2) any account but the proof's: the Brain must be the Manager's, and its
owner "Ada Example".

Each line "ok" or "FAIL" is one expectation. The defects already reported are named in $known: they are still
checked, and said "known"; one that no longer happens is a FAIL too, so that its line leaves the list. Exit 0: every
expectation holds, known defects aside; 1: one does not; 2: refused. Written for Windows PowerShell 5.1 and PowerShell 7.

.PARAMETER Scenario
cycle (the default), failures or all.
.PARAMETER From
The version the update starts from (default 0.12.0): a published release, older than the latest.
.PARAMETER To
A folder for the log, <day>-lifecycle-<scenario>-<system>.log; with none, the lines are only printed.
#>
[CmdletBinding()]
param(
    [ValidateSet('cycle', 'failures', 'all')][string]$Scenario = 'cycle',
    [ValidatePattern('^\d+\.\d+\.\d+$')][string]$From = '0.12.0',
    [string]$To
)

$ErrorActionPreference = 'Stop'
$known = @{
    'plan-length'      = 'the engine: the plan of an update prints every changelog line in between (over a thousand)'
    'sync-uncommitted' = 'the engine: an update leaves the hooks it rendered uncommitted, and does not say so'
    'broken-venv'      = 'the engine''s installer: killed before pip is in its Python folder, it fails at every later run, and the Manager says to run it again'
}

$owner = 'Ada Example'
$onWindows = ([IO.Path]::DirectorySeparatorChar -eq '\')
$utf8 = New-Object Text.UTF8Encoding $false
[Console]::OutputEncoding = $utf8
$proofDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$manager = Join-Path (Split-Path -Parent $proofDir) 'manager.ps1'
$ps = (Get-Process -Id $PID).Path
$userHome = [Environment]::GetFolderPath('UserProfile')
$brainHome = Join-Path $userHome '.brain'
$mine = Join-Path $userHome 'my-brain'
$clone = Join-Path $userHome 'brain'
$sigma = Join-Path $userHome '.sigma'
$bin = if ($onWindows) { Join-Path $brainHome 'venv\Scripts\brain.exe' } else { Join-Path $brainHome 'venv/bin/brain' }
$older = Join-Path $userHome 'lifecycle-catalogue.json'
$log = $null
$failed = New-Object 'System.Collections.Generic.List[string]'
$seen = New-Object 'System.Collections.Generic.List[string]'

function Stop-Refused([string]$message) { [Console]::Error.WriteLine('refused: ' + $message); exit 2 }

# ---------------------------------------------------------------- never the owner's own account

foreach ($name in 'BRAIN_HOME', 'SIGMA_HOME', 'CLAUDE_BRAIN_DIR') {
    if ([Environment]::GetEnvironmentVariable($name)) { Stop-Refused "$name is set: this account is configured by someone, not the proof's" }
}
$statePath = Join-Path $sigma 'state.json'
if (-not (Test-Path -LiteralPath $statePath)) { Stop-Refused "no $statePath`: the Manager installed nothing here; run the install's proof first, in a throwaway account" }
$configPath = Join-Path $mine 'config.json'
if (-not (Test-Path -LiteralPath $configPath)) { Stop-Refused "no brain in $mine`: run the install's proof first, in a throwaway account" }
$config = [IO.File]::ReadAllText($configPath, $utf8)
if (-not $config.Contains('"' + $owner + '"')) { Stop-Refused "the brain in $mine is not the proof's ($owner): this script uninstalls, and never touches a person's own" }

# ---------------------------------------------------------------- helpers

if ($To) {
    [void](New-Item -ItemType Directory -Force -Path $To)
    $system = if ($onWindows) { 'windows' } else { 'linux' }
    $log = Join-Path $To ('{0}-lifecycle-{1}-{2}.log' -f (Get-Date -Format 'yyyy-MM-dd'), $Scenario, $system)
    if (Test-Path -LiteralPath $log) { $log = $log -replace '\.log$', ('-' + (Get-Date -Format 'HHmmss') + '.log') }
}
function Log([string]$line) { [Console]::Out.WriteLine($line); if ($log) { [IO.File]::AppendAllText($log, $line + "`n", $utf8) } }
function Note([string]$title) { Log ''; Log "== $title" }

function Run([string]$exe, [string[]]$argv, [string]$cwd = $mine, [int]$Show = 30) {
    # A program run to its end with no one to answer it: its exit code and its output, the last lines of it logged.
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    $lines = New-Object 'System.Collections.Generic.List[string]'
    $code = 127
    try {
        Push-Location -LiteralPath $cwd
        try {
            $global:LASTEXITCODE = 0
            $null | & $exe @argv 2>&1 | ForEach-Object { $lines.Add($(if ($_ -is [Management.Automation.ErrorRecord]) { $_.Exception.Message } else { "$_" })) }
            $code = [int]$LASTEXITCODE
        } finally { Pop-Location }
    } catch { $lines.Add($_.Exception.Message); $code = 127 }
    $ErrorActionPreference = $old
    Log ('$ ' + (Split-Path -Leaf $exe) + ' ' + (($argv | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '))
    if ($lines.Count -gt $Show) { Log ("  | ... ($($lines.Count - $Show) lines before)") }
    foreach ($l in @($lines | Select-Object -Last $Show)) { Log ('  | ' + $l) }
    Log "  exit=$code"
    return @{ code = $code; out = ($lines -join "`n"); count = $lines.Count }
}
function Run-Brain([string[]]$argv, [int]$Show = 30) {
    # The command a new terminal finds, as a person runs it; the engine's own once the uninstall took that one away.
    $exe = Find-Launcher
    return (Run $(if ($exe) { $exe } else { $bin }) $argv $mine $Show)
}
function Run-Manager([string[]]$argv, [int]$Show = 40) { return (Run $ps (@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $manager, '-Lang', 'en', '-Catalogue', $older) + $argv) $userHome $Show) }
function Run-Git([string[]]$argv) { return (Run 'git' $argv $mine 5) }

function Expect([string]$what, [bool]$holds, [string]$id = '') {
    # One expectation. With an id of $known, a failure is a known defect, and a success says the list is out of date.
    if ($id -and -not $known.ContainsKey($id)) { throw "no known defect named $id" }
    if ($holds -and -not $id) { Log "ok     $what" }
    elseif ($holds) { Log "FAIL   $what`: this holds now; take $id out of the known defects"; $failed.Add("$id is fixed: take it out of the list") }
    elseif ($id) { Log "known  $what [$id]"; if (-not $seen.Contains($id)) { $seen.Add($id) } }
    else { Log "FAIL   $what"; $failed.Add($what) }
}

function Get-Version { if (-not (Test-Path -LiteralPath $bin)) { return '' }; $m = [regex]::Match((Run $bin @('--version')).out, 'brain (\d+\.\d+\.\d+)'); return $m.Groups[1].Value }
function Get-Pin { return [regex]::Match([IO.File]::ReadAllText($configPath, $utf8), '"pin":\s*"([^"]+)"').Groups[1].Value }
function Get-OwnLog { $p = Join-Path $sigma 'manager.log.jsonl'; if (Test-Path -LiteralPath $p) { return @(Get-Content -LiteralPath $p | Where-Object { $_ }).Count } else { return 0 } }

function Get-Sha([string]$path) {
    # Not Get-FileHash: Windows PowerShell started from PowerShell 7 looks for it among the other's modules.
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($path))).Replace('-', '').ToLowerInvariant() } finally { $sha.Dispose() }
}

function Get-Prints([string]$folder, [string]$skip = '') {
    # Every file of a folder with its hash: what "nothing changed" is read from.
    $rows = @()
    if (Test-Path -LiteralPath $folder) {
        foreach ($f in @(Get-ChildItem -LiteralPath $folder -Recurse -Force -File | Sort-Object FullName)) {
            if ($skip -and $f.FullName -match $skip) { continue }
            $rows += $f.FullName.Substring($folder.Length) + ' ' + (Get-Sha $f.FullName)
        }
    }
    return ($rows -join "`n")
}
function Get-MyFiles { return (Get-Prints $mine '[\\/]\.git[\\/]') }
function Get-Ledger {
    # The machine's own records: each command adds its line, so what is kept is the start of what is there afterwards.
    $rows = @{}; $folder = Join-Path $brainHome 'ledger'
    if (Test-Path -LiteralPath $folder) { foreach ($f in @(Get-ChildItem -LiteralPath $folder -Recurse -Force -File)) { $rows[$f.FullName] = [IO.File]::ReadAllText($f.FullName, $utf8) } }
    return $rows
}
function Test-Kept([hashtable]$before) {
    $now = Get-Ledger
    foreach ($k in $before.Keys) { if (-not $now.ContainsKey($k) -or -not $now[$k].StartsWith($before[$k], [StringComparison]::Ordinal)) { return $false } }
    return ($before.Count -gt 0)
}

function Find-Launcher {
    # The brain command a new terminal finds: the PATH read again from the registry on Windows, ~/.local/bin elsewhere.
    if ($onWindows) {
        $dirs = ([Environment]::GetEnvironmentVariable('Path', 'Machine'), [Environment]::GetEnvironmentVariable('Path', 'User') -join ';').Split(';') | Where-Object { $_ }
        foreach ($d in $dirs) { foreach ($n in 'brain.exe', 'brain.cmd') { $p = Join-Path $d.Trim('"') $n; if (Test-Path -LiteralPath $p) { return $p } } }
        return ''
    }
    $p = Join-Path $userHome '.local/bin/brain'
    if (Test-Path -LiteralPath $p) { return $p } else { return '' }
}

function Invoke-Leftovers([string]$said) {
    # The commands an uninstall prints for what it could not remove itself, run as its reader would, once it has exited.
    # Only a removal inside the Brain's own folder is run: any other line is left to be read.
    $pattern = if ($onWindows) { "Remove-Item -Recurse -Force '([^']+)'" } else { "rm -rf '([^']+)'" }
    $n = 0
    foreach ($m in [regex]::Matches($said, $pattern)) {
        $path = $m.Groups[1].Value
        if (-not $path.StartsWith($brainHome)) { continue }
        Log ('by hand: ' + $m.Value); $n++
        if (-not (Test-Path -LiteralPath $path)) { continue }
        if ($onWindows) { Remove-Item -Recurse -Force -LiteralPath $path } else { & rm -rf $path }
    }
    return $n
}

function Stop-Midway([string]$exe, [string[]]$argv, [string]$watch, [string]$cwd, [int]$Wait = 2) {
    # The command started, then killed with its children once $watch exists: a window closed, a machine switched off.
    $out = [IO.Path]::GetTempFileName(); $err = [IO.Path]::GetTempFileName()
    $quoted = @($argv | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } })
    $p = Start-Process -FilePath $exe -ArgumentList $quoted -WorkingDirectory $cwd -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
    $null = $p.Handle
    $end = (Get-Date).AddSeconds(240)
    while (-not (Test-Path -LiteralPath $watch) -and -not $p.HasExited -and (Get-Date) -lt $end) { Start-Sleep -Milliseconds 50 }
    if ($Wait) { Start-Sleep -Seconds $Wait }
    $running = -not $p.HasExited
    if ($running) { if ($onWindows) { & taskkill /PID $p.Id /T /F 2>&1 | Out-Null } else { $p.Kill($true) }; $p.WaitForExit() }
    Log ('$ ' + (Split-Path -Leaf $exe) + ' ' + ($quoted -join ' ') + "   (killed $Wait s after $watch appeared: $running)")
    Remove-Item -LiteralPath $out, $err -Force -ErrorAction SilentlyContinue
    return ($running -and (Test-Path -LiteralPath $watch))
}

function With-Env([string[]]$pairs, [scriptblock]$body) {
    # NAME=value pairs set for one command, then put back: all read first (on Windows a name ignores case).
    $old = @(foreach ($p in $pairs) { $k = $p.Split('=')[0]; , @($k, [Environment]::GetEnvironmentVariable($k)) })
    foreach ($p in $pairs) { $k, $v = $p -split '=', 2; [Environment]::SetEnvironmentVariable($k, $v) }
    try { return (& $body) } finally { foreach ($o in $old) { [Environment]::SetEnvironmentVariable($o[0], $o[1]) } }
}

$run = @('-Preset', 'agent-pilot', '-Owner', $owner, '-Apply')

# ---------------------------------------------------------------- what is there

Note "the machine ($Scenario)"
Log ('system: ' + [Environment]::OSVersion.VersionString + '; shell: PowerShell ' + $PSVersionTable.PSVersion + '; user: ' + [Environment]::UserName)
$latest = Get-Version
$text = [IO.File]::ReadAllText((Join-Path (Split-Path -Parent $proofDir) 'catalogue.json'), $utf8)
$named = [string](@(($text | ConvertFrom-Json).distributions | Where-Object { $_.id -eq 'base' })[0].version)
[IO.File]::WriteAllText($older, $text.Replace('"' + $named + '"', '"' + $From + '"').Replace('v' + $named, 'v' + $From), $utf8)
if ($latest -ne $From) {
    Log "installed: brain $latest; put back to $From, to have an update to make"
    [void](Invoke-Leftovers (Run-Brain @('uninstall', '--purge', '--confirm-recovery', 'all', '--apply') 3).out)
    Rename-Item -LiteralPath $mine -NewName 'my-brain-before-lifecycle'
    [void](Run $ps (@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $manager, '-Lang', 'en', '-Catalogue', $older) + $run) $userHome 6)
}
$first = Get-Version
Expect "the update starts from $From" ($first -eq $From)
function Get-Identity { $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'; $e = "$(& git config user.email 2>$null)".Trim(); $ErrorActionPreference = $old; return $e }
$identity = Get-Identity
$hasClaude = [bool](Get-Command claude -ErrorAction SilentlyContinue)
Log ("installed: brain $first; git identity: " + $(if ($identity) { 'yes' } else { 'none' }) + '; Claude Code: ' + $(if ($hasClaude) { 'yes' } else { 'none' }))
Expect 'the Brain the Manager installed answers its version' ([bool]$first)
[IO.File]::WriteAllText((Join-Path $mine 'notes/my-own-note.md'), "# Mine`n`nWritten between the install and the update.`n", $utf8)
if ($identity) { [void](Run-Git @('add', 'notes/my-own-note.md')); [void](Run-Git @('commit', '-q', '-m', 'a note of mine')) }
$noteHash = Get-Sha (Join-Path $mine 'notes/my-own-note.md')
function Test-Note { $p = Join-Path $mine 'notes/my-own-note.md'; return ((Test-Path -LiteralPath $p) -and (Get-Sha $p) -eq $noteHash) }

if ($Scenario -ne 'cycle') {
    # ------------------------------------------------------------ what goes wrong

    Note 'an update with no network'
    $off = @('HTTPS_PROXY', 'https_proxy', 'HTTP_PROXY', 'http_proxy' | ForEach-Object { "$_=http://127.0.0.1:9" }) + 'NO_PROXY=' + 'no_proxy='
    $before = Get-MyFiles
    $r = With-Env $off { Run-Brain @('update', '--yes') 12 }
    Expect 'with no network, nothing is said to be installed' (-not ($r.out -match '(?m)^installed'))
    Expect "the Brain still answers $first" ((Get-Version) -eq $first)
    Expect 'my files are as they were' ((Get-MyFiles) -eq $before)
    $check = Run-Brain @('update', '--check') 3
    $target = [regex]::Match($check.out, 'v(\d+\.\d+\.\d+) is the latest tag').Groups[1].Value
    if (-not $target) { $target = [regex]::Match($check.out, 'latest tag of \S+ is v(\d+\.\d+\.\d+)').Groups[1].Value }
    Expect "there is a version to update to ($first to $target)" ($target -and $target -ne $first)
    $slot = Join-Path (Join-Path $brainHome 'venvs') "v$target"

    Note 'an update whose download stops'
    $r = With-Env @('PIP_INDEX_URL=http://127.0.0.1:9/simple', 'PIP_RETRIES=0') { Run-Brain @('update', '--yes') 12 }
    Expect 'the update says it failed' ($r.code -ne 0)
    Expect 'it says the version before is kept' ($r.out -match "kept\s+brain $([regex]::Escape($first))")
    Expect "the Brain still answers $first" ((Get-Version) -eq $first)
    Expect 'my files are as they were' ((Get-MyFiles) -eq $before)

    Note 'an update killed half way'
    if (Test-Path -LiteralPath $slot) { Log "note: the failed update left $slot"; if ($onWindows) { Remove-Item -Recurse -Force -LiteralPath $slot } else { & rm -rf $slot } }
    Expect 'the update was running when it was killed' (Stop-Midway $bin @('update', '--yes') $slot $mine)
    Expect "the Brain still answers $first" ((Get-Version) -eq $first)
    Expect 'my files are as they were' ((Get-MyFiles) -eq $before)
    Expect 'brain check passes' ((Run-Brain @('check') 14).code -eq 0)

    Note 'an install killed half way'
    $r = Run-Brain @('uninstall', '--apply') 4
    [void](Invoke-Leftovers $r.out)
    Expect 'the engine is gone' (-not (Test-Path -LiteralPath $bin))
    $argv = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $manager, '-Lang', 'en', '-Catalogue', $older) + $run
    $venv = Join-Path $brainHome 'venv'
    $python = if ($onWindows) { Join-Path $venv 'Scripts\python.exe' } else { Join-Path $venv 'bin/python' }
    $pip = if ($onWindows) { Join-Path $venv 'Scripts\pip.exe' } else { Join-Path $venv 'bin/pip' }
    Expect 'the install was running when it was killed, before pip was there' ((Stop-Midway $ps $argv $python $userHome 0) -and -not (Test-Path -LiteralPath $pip))
    $r = Run-Manager $run 12
    Expect 'the same command run again installs it' ($r.code -eq 0) 'broken-venv'
    if ($r.code -ne 0) { Log "by hand: $venv removed"; if ($onWindows) { Remove-Item -Recurse -Force -LiteralPath $venv } else { & rm -rf $venv } }
    else { [void](Invoke-Leftovers (Run-Brain @('uninstall', '--apply') 4).out) }
    Expect 'the next install was running when it was killed, once pip was there' (Stop-Midway $ps $argv $pip $userHome)
    $lines = Get-OwnLog
    $r = Run-Manager $run 12
    Expect 'the same command run again installs it, once pip was there' ($r.code -eq 0 -and (Get-Version) -eq $first)
    Expect 'the Manager logged that install' ((Get-OwnLog) -eq $lines + 1)

    Note 'the update killed half way, run again'
    $r = Run-Brain @('update', '--yes') 8
    Expect 'the same command run again updates it' ((Get-Version) -eq $target)
    if ($identity) { Expect 'the update exits 0' ($r.code -eq 0) }
    Expect 'my note is as I wrote it' (Test-Note)
}

if ($Scenario -eq 'all') {
    Note 'the first version put back, and a git identity given'
    if ($identity) { Stop-Refused 'all starts from an account with no git identity: run failures and cycle apart' }
    [void](Invoke-Leftovers (Run-Brain @('uninstall', '--apply') 4).out)
    # my brain asks for the release it was updated to, and an install gives it that one: its pin goes back first
    [IO.File]::WriteAllText($configPath, [IO.File]::ReadAllText($configPath, $utf8).Replace('"' + (Get-Pin) + '"', "`"v$first`""), $utf8)
    [void](Run-Manager $run 4)
    [void](Run-Git @('config', '--global', 'user.name', $owner))
    [void](Run-Git @('config', '--global', 'user.email', 'ada@example.invalid'))
    # the hooks go back with the engine: rendered again by it, then the first commit the install had left out
    [void](Run-Brain @('sync') 4)
    [void](Run-Git @('add', '-A'))
    [void](Run-Git @('commit', '-q', '-m', 'my brain'))
    $identity = Get-Identity
    Expect "the Brain answers $first again, my brain committed" ((Get-Version) -eq $first -and [bool]$identity -and -not (Run-Git @('status', '--porcelain')).out.Trim())
}

if ($Scenario -ne 'failures') {
    # ------------------------------------------------------------ the update

    if ($hasClaude) {
        Note 'Claude Code linked, by the two lines the Manager prints'
        Expect 'the marketplace is added' ((Run 'claude' @('plugin', 'marketplace', 'add', $mine) $mine 5).code -eq 0)
        Expect 'the plugin is installed' ((Run 'claude' @('plugin', 'install', 'brain-core@brain') $mine 5).code -eq 0)
        Expect 'the Manager sees the link' ((Run-Manager @('-Status') 20).out -match 'Claude Code is linked')
    }

    Note 'the plan of an update changes nothing'
    $before = Get-MyFiles
    $check = Run-Brain @('update', '--check') 12
    $target = [regex]::Match($check.out, 'v(\d+\.\d+\.\d+) is the latest tag').Groups[1].Value
    Expect "there is a version to update to ($first to $target)" ($target -and $target -ne $first)
    Expect "the plan can be read ($($check.count) lines, 200 at most)" ($check.count -le 200) 'plan-length'
    $r = Run-Brain @('update') 2
    Expect 'with no yes, nothing is installed' ((Get-Version) -eq $first)
    Expect 'my files are as they were' ((Get-MyFiles) -eq $before)

    Note 'the update'
    $r = Run-Brain @('update', '--yes') 8
    Expect "the Brain answers $target" ((Get-Version) -eq $target)
    $launcher = Find-Launcher
    Expect "a new terminal's brain answers $target" ($launcher -and (Run $launcher @('--version')).out.Contains("brain $target"))
    if ($identity) {
        Expect 'the update exits 0' ($r.code -eq 0)
        Expect "the pin of my brain is v$target, committed" ((Get-Pin) -eq "v$target" -and -not (Run-Git @('status', '--porcelain', 'config.json')).out.Trim())
        Expect 'nothing of my brain is left uncommitted' (-not (Run-Git @('status', '--porcelain')).out.Trim()) 'sync-uncommitted'
    } else {
        Expect "the update exits 0 and the pin of my brain is v$target" ($r.code -eq 0 -and (Get-Pin) -eq "v$target")
    }
    Expect 'my note is as I wrote it' (Test-Note)
    $r = Run-Brain @('check') 14
    Expect 'brain check passes' ($r.code -eq 0)
    Expect "the version before is kept beside it ($first)" (Test-Path -LiteralPath (Join-Path (Join-Path $brainHome 'venvs') "v$first"))
    if ($identity) {
        $before = Get-MyFiles
        $r = Run-Brain @('update', '--yes') 3
        Expect 'a second update has nothing to do' ($r.code -eq 0 -and $r.out -match 'is up to date' -and (Get-MyFiles) -eq $before)
    }

    Note 'the Manager after the update'
    $r = Run-Manager @('-Status') 20
    Expect "its settings show $target" ($r.out -match "installed $([regex]::Escape($target))")
    Expect 'they name the uninstall and the folder it leaves' ($r.out -match 'brain uninstall' -and $r.out.Contains($clone))
    $before = Get-MyFiles; $lines = Get-OwnLog
    $u = Run-Manager @('-Guide', 'update')
    Expect 'its guide to update gives the command, and runs nothing' ($u.code -eq 0 -and $u.out -match 'brain update' -and (Get-Version) -eq $target)
    $guide = Run-Manager @('-Guide', 'uninstall') 60
    Expect 'its guide to uninstall gives the command, the folders that stay, and runs nothing' ($guide.code -eq 0 -and $guide.out -match 'brain uninstall' -and $guide.out.Contains($clone) -and $guide.out.Contains($mine) -and (Get-Version) -eq $target -and (Get-MyFiles) -eq $before -and (Get-OwnLog) -eq $lines)
    $status = $r.out + "`n" + $guide.out
    $lines = Get-OwnLog
    $r = Run-Manager $run 12
    Expect 'its install puts no older version back' ($r.code -eq 0 -and (Get-Version) -eq $target -and (Get-OwnLog) -eq $lines)
    Expect 'it does not ask to update a Brain newer than its catalogue' (-not ($r.out -match 'updating is'))

    # ------------------------------------------------------------ the uninstall

    Note 'the plan of the uninstall changes nothing'
    $before = Get-MyFiles; $ledger = Get-Ledger
    $r = Run-Brain @('uninstall')
    Expect 'the plan says it is one' ($r.code -eq 0 -and $r.out -match 'plan only')
    Expect 'the command is still there' ([bool](Find-Launcher) -and (Get-Version) -eq $target)

    Note 'the uninstall'
    $r = Run-Brain @('uninstall', '--apply')
    Expect 'it exits 0' ($r.code -eq 0)
    Expect 'a new terminal finds no brain command' (-not (Find-Launcher))
    if ($onWindows) { Expect 'the user PATH no longer names its folder' (-not ([Environment]::GetEnvironmentVariable('Path', 'User') -like "*$(Join-Path $brainHome 'bin')*")) }
    if ($hasClaude) {
        $p = Run 'claude' @('plugin', 'list', '--json') $userHome 5
        $q = Run 'claude' @('plugin', 'marketplace', 'list', '--json') $userHome 5
        Expect 'Claude Code no longer lists the plugin nor its marketplace' ($p.code -eq 0 -and $q.code -eq 0 -and -not $p.out.Contains('brain-core@brain') -and -not $q.out.Contains('"brain"'))
    }
    if (Test-Path -LiteralPath $bin) {
        $m = Run-Manager $run 12
        Expect 'before its last lines, the Manager does not say "nothing to do"' (-not ($m.out -match 'already installed|is installed and'))
    }
    Expect 'what it cannot remove itself, it names with a command' ((Invoke-Leftovers $r.out) -gt 0 -or -not (Test-Path -LiteralPath $bin))
    Expect 'the engine is gone' (-not (Test-Path -LiteralPath (Join-Path $brainHome 'venv')) -and -not (Test-Path -LiteralPath (Join-Path $brainHome 'venvs')))
    Expect 'my brain is untouched' ((Get-MyFiles) -eq $before -and (Test-Note))
    Expect 'the machine''s own records are kept' (Test-Kept $ledger)
    Expect 'the Manager no longer says it is installed' (-not ((Run-Manager @('-Status') 6).out -match 'installed \d'))

    # ------------------------------------------------------------ the install again

    Note 'the install again, on the brain that was kept'
    $before = Get-MyFiles
    $r = Run-Manager $run 12
    Expect 'the Manager installs it again' ($r.code -eq 0)
    $back = Get-Version
    Expect "a Brain answers ($back), the one my brain is pinned to" ($back -and "v$back" -eq (Get-Pin))
    Expect 'my brain is untouched' ((Get-MyFiles) -eq $before -and (Test-Note))
    if ($back) { Expect 'brain check passes' ((Run-Brain @('check') 14).code -eq 0) }

    # ------------------------------------------------------------ the purge

    Note 'the purge holds what nothing else keeps'
    $ledger = Get-Ledger
    $r = Run-Brain @('uninstall', '--purge', '--apply')
    Expect 'the records are held until their copy is confirmed' ($r.out -match '(?m)^held\s.*ledger' -and (Test-Kept $ledger))

    Note 'the purge, confirmed'
    $r = Run-Brain @('uninstall', '--purge', '--confirm-recovery', 'all', '--apply')
    Expect 'it exits 0' ($r.code -eq 0)
    [void](Invoke-Leftovers $r.out)
    Expect "nothing is left in $brainHome" (-not (Test-Path -LiteralPath $brainHome))
    Expect 'my brain is untouched' ((Get-MyFiles) -eq $before -and (Test-Note))

    Note 'what is left in the home'
    $left = @($sigma, (Join-Path $userHome '.local/share/powershell'), (Join-Path $userHome '.cache/sigma-manager') | Where-Object { Test-Path -LiteralPath $_ })
    foreach ($p in @($clone, $mine) + $left) { if (Test-Path -LiteralPath $p) { Log "left   $p" } }
    $said = $status + "`n" + $r.out + "`n" + (Run-Manager @('-Status') 6).out
    $named = @($left | Where-Object { -not $said.Contains($_) }).Count -eq 0
    Expect 'the Manager names what it leaves itself' $named
}

Note 'verdict'
foreach ($id in $seen) { Log "known  $id`: $($known[$id])" }
if ($failed.Count -eq 0) { Log ("go: $Scenario" + $(if ($seen.Count) { ", $($seen.Count) known defect(s) aside" } else { '' })) }
else { Log 'no-go'; foreach ($f in $failed) { Log "  - $f" } }
if ($log) { [Console]::Out.WriteLine("The log: $log") }
if ($failed.Count -eq 0) { exit 0 } else { exit 1 }
