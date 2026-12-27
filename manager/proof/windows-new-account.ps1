<#
.SYNOPSIS
The Manager's proof on a real Windows: from a new local account to a working Brain.

.DESCRIPTION
The Linux proof (from-nothing.sh) runs in a bare container. Windows has none to give, and the Brain's installer adds
its bin folder to the user PATH in the registry, which an isolated home does not contain. So this proof runs in a new
local account of a real machine: an account that holds nothing of its owner's (no ~/.brain, no ~/.sigma, no clone,
no brain, no Python of its own), which is what a stranger's machine looks like to the Manager.

Two moments, two accounts:

  -Stage, from the owner's account: copies the Manager's files (manager.ps1, manager.texts.json, catalogue.json,
  this script and lifecycle.ps1) into a folder every interactive account reads and writes (default
  C:\Users\Public\Documents\sigma-manager-proof\manager), prints their sha256 and the two lines to run in the new account.
  It changes nothing else.

  Without -Stage, in the new account: says what the machine and the account hold, runs the Manager as a stranger
  would (the plan, then its apply), then reads back what was installed: the user PATH a new terminal sees and the
  brain command found on it, the Manager's state and log, the Brain's version, the person's own brain and its check,
  the settings moment, and a second apply, which must change nothing. Every line is its evidence, written to
  <To>\<date>-windows-<version>.log, for the owner's account to copy into proof/.

When the plan installs a prerequisite with winget, the apply runs on the console itself: winget asks its own
questions (a source's agreement) and Windows may ask for consent, which a captured run would hide. Its lines are then
not in the log; the Manager's own log (manager.log.jsonl: each step, its exit code and why it failed) is, in full.
When that apply stops on a prerequisite still missing, this script does what the Manager's message asks a person to
do: it reads the PATH again as a new terminal would, then runs the apply once more, and says so.

  powershell -NoProfile -ExecutionPolicy Bypass -File proof\windows-new-account.ps1 -Stage
  powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\Public\Documents\sigma-manager-proof\manager\proof\windows-new-account.ps1

Exit 0 only when the apply, the installed version, the brain command a new terminal finds, the brain's check and the
second apply all hold; 1 otherwise; 2 when it refuses (an account that is not new, a folder with no Manager).

.PARAMETER Stage
Copy the Manager's files into <To>\manager and print the line to run in the new account; run nothing else.
.PARAMETER To
The shared folder: where -Stage copies the Manager, and where the proof writes its log.
.PARAMETER Owner
The name the person's own brain is created for (the part's first run). Default: Ada Example.
.PARAMETER AccountHome
The folder the newness check reads, for the tests: when it names another folder than this account's home, the script
stops after the check (exit 2) and runs nothing.
#>
[CmdletBinding()]
param(
    [switch]$Stage,
    [string]$To = 'C:\Users\Public\Documents\sigma-manager-proof',
    [string]$Owner = 'Ada Example',
    [string]$AccountHome
)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding $false
[Console]::OutputEncoding = $utf8
$proofDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$trial = Split-Path -Parent $proofDir
$manager = Join-Path $trial 'manager.ps1'
$ps = (Get-Process -Id $PID).Path
$userHome = [Environment]::GetFolderPath('UserProfile')
$files = @('manager.ps1', 'manager.texts.json', 'catalogue.json', 'proof\windows-new-account.ps1', 'proof\lifecycle.ps1')

function Stop-Refused([string]$message) { [Console]::Error.WriteLine('refused: ' + $message); exit 2 }
function Get-Sha([string]$path) {
    # Not Get-FileHash: Windows PowerShell started from PowerShell 7 looks for it among the other's modules.
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($path))).Replace('-', '').ToLowerInvariant() } finally { $sha.Dispose() }
}
foreach ($rel in $files) { if (-not (Test-Path -LiteralPath (Join-Path $trial $rel))) { Stop-Refused "$rel is not in $trial" } }

# ---------------------------------------------------------------- -Stage, from the owner's account

if ($Stage) {
    $dest = Join-Path $To 'manager'
    if ([IO.Path]::GetFullPath($trial).TrimEnd('\') -eq [IO.Path]::GetFullPath($dest).TrimEnd('\')) { Stop-Refused "this is the staged copy already ($dest)" }
    [void](New-Item -ItemType Directory -Force -Path (Join-Path $dest 'proof'))
    foreach ($rel in $files) {
        Copy-Item -LiteralPath (Join-Path $trial $rel) -Destination (Join-Path $dest $rel) -Force
        [Console]::Out.WriteLine(('staged   {0,-32} sha256 {1}' -f $rel, (Get-Sha (Join-Path $dest $rel))))
    }
    [Console]::Out.WriteLine('')
    [Console]::Out.WriteLine('In the new account, in a PowerShell window, the install:')
    [Console]::Out.WriteLine('  powershell -NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $dest 'proof\windows-new-account.ps1') + '"')
    [Console]::Out.WriteLine('Once it says go, in a new PowerShell window of the same account, the update and the uninstall:')
    [Console]::Out.WriteLine('  powershell -NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $dest 'proof\lifecycle.ps1') + '" -Scenario all -To "' + $To + '"')
    exit 0
}

# ---------------------------------------------------------------- the proof, in the new account

# A new account holds none of these: an account that does is the owner's, and the proof would install into it.
$checked = if ($AccountHome) { $AccountHome } else { $userHome }
$held = @('.brain', '.sigma', 'brain', 'my-brain' | Where-Object { Test-Path -LiteralPath (Join-Path $checked $_) })
if ($held.Count -gt 0) { Stop-Refused ("this account is not new: its home holds " + ($held -join ', ') + " ($checked). Run this in a new local account, created for the proof") }
if ($AccountHome -and ([IO.Path]::GetFullPath($AccountHome).TrimEnd('\') -ne [IO.Path]::GetFullPath($userHome).TrimEnd('\'))) {
    Stop-Refused "-AccountHome names another folder than this account's home ($userHome): the check passed, and nothing runs"
}

$version = [string](@((Get-Content -LiteralPath (Join-Path $trial 'catalogue.json') -Raw -Encoding UTF8 | ConvertFrom-Json).distributions | Where-Object { $_.id -eq 'base' })[0].version)
[void](New-Item -ItemType Directory -Force -Path $To)
$stamp = Get-Date -Format 'yyyy-MM-dd'
$log = Join-Path $To ('{0}-windows-{1}.log' -f $stamp, [Environment]::OSVersion.Version.ToString(3))
if (Test-Path -LiteralPath $log) { $log = $log -replace '\.log$', ('-' + (Get-Date -Format 'HHmm') + '.log') }
$fail = New-Object 'System.Collections.Generic.List[string]'
$ownLog = Join-Path $(if ($env:SIGMA_HOME) { $env:SIGMA_HOME } else { Join-Path $userHome '.sigma' }) 'manager.log.jsonl'

function Log([string]$line) { [Console]::Out.WriteLine($line); [IO.File]::AppendAllText($log, $line + "`n", $utf8) }
function Note([string]$title) { Log ''; Log "== $title" }
function Invoke-Logged([string]$exe, [string[]]$argv, [string]$cwd, [int]$Tail = 0) {
    # A program run to its end, its lines in the log (the last $Tail only, when given), its exit code returned.
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    $lines = New-Object 'System.Collections.Generic.List[string]'
    $code = 127
    try {
        if ($cwd) { Push-Location -LiteralPath $cwd }
        try {
            $global:LASTEXITCODE = 0
            & $exe @argv 2>&1 | ForEach-Object {
                $s = if ($_ -is [Management.Automation.ErrorRecord]) { $_.Exception.Message } else { "$_" }
                if ($Tail -gt 0) { $lines.Add($s) } else { Log $s }
            }
            $code = $LASTEXITCODE
            if ($null -eq $code) { $code = 0 }
        } finally { if ($cwd) { Pop-Location } }
    } catch { Log $_.Exception.Message; $code = 127 }
    $ErrorActionPreference = $old
    if ($Tail -gt 0) { $lines | Select-Object -Last $Tail | ForEach-Object { Log $_ } }
    return [int]$code
}
function Invoke-Manager([string[]]$argv) { return (Invoke-Logged $ps (@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $manager) + $argv)) }
function Read-Path { $env:Path = ([Environment]::GetEnvironmentVariable('Path', 'Machine'), [Environment]::GetEnvironmentVariable('Path', 'User') -join ';') }
function Get-OwnLogCount { if (Test-Path -LiteralPath $ownLog) { return @(Get-Content -LiteralPath $ownLog -Encoding UTF8 | Where-Object { $_ }).Count } else { return 0 } }
function Show-Tool([string]$name) {
    $found = @(Get-Command $name -All -CommandType Application -ErrorAction SilentlyContinue | ForEach-Object { $_.Source })
    Log ('{0}: {1}' -f $name, $(if ($found.Count) { $found -join ' ; ' } else { 'none' }))
}

$run = @('-Preset', 'agent-pilot', '-Owner', $Owner, '-Lang', 'en')

Note 'the machine before'
$os = Get-CimInstance Win32_OperatingSystem
$admin = @([Security.Principal.WindowsIdentity]::GetCurrent().Groups | Where-Object { $_.Value -eq 'S-1-5-32-544' }).Count -gt 0
Log ('system: {0} {1} ({2}); user: {3}; in the Administrators group: {4}' -f $os.Caption, $os.Version, $env:PROCESSOR_ARCHITECTURE, $env:USERNAME, $(if ($admin) { 'yes' } else { 'no' }))
Log ('shell: Windows PowerShell {0} ({1})' -f $PSVersionTable.PSVersion, $ps)
foreach ($t in 'git', 'py', 'python', 'python3', 'winget', 'brain') { Show-Tool $t }
Log ('home: ' + ((Get-ChildItem -LiteralPath $userHome -Force -Name | Sort-Object) -join ' '))
Log ('user PATH: ' + [Environment]::GetEnvironmentVariable('Path', 'User'))
Log ('proven: the Manager staged in ' + $trial + ', catalogue engine ' + $version)
foreach ($rel in $files) { Log ('  {0,-32} sha256 {1}' -f $rel, (Get-Sha (Join-Path $trial $rel))) }

Note 'the plan'
$code = Invoke-Manager $run
Log "exit=$code"
# the steps that run winget make the apply interactive: read from the plan's own report, never guessed; a report
# that cannot be read counts as interactive, since a captured run would hide a question winget asks
$wingetSteps = -1
$old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
try {
    $last = & $ps -NoProfile -ExecutionPolicy Bypass -File $manager @run -Json 2>$null | Select-Object -Last 1
    $wingetSteps = @(($last | ConvertFrom-Json).steps | Where-Object { [string]$_.command -like 'winget *' }).Count
} catch { Log ('note: the plan as JSON could not be read (' + $_.Exception.Message + '): the apply runs on the console') }
$ErrorActionPreference = $old

Note 'the apply'
$before = Get-OwnLogCount
$retried = $false
if ($wingetSteps -ne 0) {
    if ($wingetSteps -gt 0) { Log "the plan installs $wingetSteps prerequisite(s) with winget: the apply runs on the console, where winget asks its own questions; its lines are not in this log, the Manager's own log below holds each step" }
    $global:LASTEXITCODE = 0
    & $ps -NoProfile -ExecutionPolicy Bypass -File $manager @run -Apply
    $code = $LASTEXITCODE
    Log "exit=$code"
    if ($code -ne 0) {
        $retried = $true
        Read-Path
        Log 'the apply stopped: as its message asks, a new terminal (the PATH read again from the registry), then the apply again'
        $global:LASTEXITCODE = 0
        & $ps -NoProfile -ExecutionPolicy Bypass -File $manager @run -Apply
        $code = $LASTEXITCODE
        Log "exit=$code"
    }
} else {
    $code = Invoke-Manager ($run + '-Apply')
    Log "exit=$code"
}
if ($code -ne 0) { $fail.Add("the apply exited $code") }

Note 'a new terminal: the PATH the registry gives, and the brain command on it'
Read-Path
Log ('user PATH: ' + [Environment]::GetEnvironmentVariable('Path', 'User'))
Show-Tool 'brain'
$onPath = @(Get-Command brain -CommandType Application -ErrorAction SilentlyContinue)
if ($onPath.Count) {
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    $global:LASTEXITCODE = 0
    $answer = ((& $onPath[0].Source --version 2>&1 | ForEach-Object { "$_" }) -join ' ').Trim()
    $ErrorActionPreference = $old
    Log "brain --version: $answer (exit $LASTEXITCODE)"
    if ($answer -ne "brain $version") { $fail.Add("a new terminal's brain answers '$answer', not 'brain $version'") }
} else { $fail.Add('a new terminal finds no brain command on its PATH') }

Note 'what the Manager wrote'
$statePath = Join-Path (Split-Path -Parent $ownLog) 'state.json'
if (Test-Path -LiteralPath $statePath) { Get-Content -LiteralPath $statePath -Encoding UTF8 | ForEach-Object { Log $_ } } else { Log 'no state.json'; $fail.Add('no state.json') }
$after = Get-OwnLogCount
Log "log lines: $after (this apply: $($after - $before))"
if (Test-Path -LiteralPath $ownLog) { Get-Content -LiteralPath $ownLog -Encoding UTF8 | Select-Object -Skip $before | ForEach-Object { Log $_ } }

Note 'the Brain'
$bin = Join-Path $userHome '.brain\venv\Scripts\brain.exe'
$code = Invoke-Logged $bin @('--version')
if ($code -ne 0) { $fail.Add("$bin --version exited $code") }
$mine = Join-Path $userHome 'my-brain'
Log ((Get-ChildItem -LiteralPath $mine -Force -Name -ErrorAction SilentlyContinue | Sort-Object) -join ' ')
if (Test-Path -LiteralPath $mine) {
    $code = Invoke-Logged $bin @('check') $mine -Tail 3
    Log "check exit=$code"
    if ($code -ne 0) { $fail.Add("brain check in $mine exited $code") }
    [void](Invoke-Logged $bin @('profile') $mine)
} else { $fail.Add("no brain in $mine") }

Note 'the settings moment'
$code = Invoke-Manager @('-Status', '-Lang', 'en')
Log "exit=$code"

Note 'a second apply changes nothing'
$before = Get-OwnLogCount
$code = Invoke-Manager ($run + '-Apply')
Log "exit=$code"
$after = Get-OwnLogCount
Log "log lines: $after (before: $before)"
if ($code -ne 0) { $fail.Add("the second apply exited $code") }
if ($after -ne $before) { $fail.Add("the second apply wrote $($after - $before) log line(s)") }

Note 'verdict'
if ($retried) { Log 'note: the first apply stopped on a prerequisite and a new terminal was needed (the Manager reads the PATH again after winget, and that did not suffice)' }
if ($fail.Count -eq 0) { Log 'go: from a new Windows account to a working Brain through the Manager' }
else { Log 'no-go'; foreach ($f in $fail) { Log "  - $f" } }
[Console]::Out.WriteLine('')
[Console]::Out.WriteLine("The log: $log")
[Console]::Out.WriteLine('Copy it, from your own account, into proof/.')
if ($fail.Count -eq 0) { exit 0 } else { exit 1 }
