<#
.SYNOPSIS
Sigma Manager, first slice: who you are, your machine, the plan, then
the apply, for the parts of Sigma the catalogue beside this script says are available. ASCII only: its French and
English texts are manager.texts.json, and the parts, presets and installers are catalogue.json (catalogue/v1).

.DESCRIPTION
One gesture: a plan by default, which changes nothing and writes nothing; -Apply runs it. It holds no copy of a
part's install logic: it clones the part at the catalogue's signed release and runs the part's own installer (its
plan, then its apply), then checks that the installed command answers. Update, verify and uninstall are the part's
own commands, printed by -Status and -Guide and not run here until the shared lifecycle contract exists. A step that
fails says which failure it is (the network, a consent not given, a hash, a version...) and what to do.

  manager.ps1                                  the questions, asked in the terminal, then the plan
  manager.ps1 -Preset agent-pilot              the plan for a preset (agents: cloud, machines: one)
  manager.ps1 -Preset agent-pilot -Apply       run it
  manager.ps1 -Status                          what is installed here, your machine and your profiles
  manager.ps1 -Guide update                    the gestures that update a part (or -Guide uninstall), in order
  manager.ps1 -Invite                          the setup code to type on another machine
  manager.ps1 -Code XXXX-XX                    on the other machine: the plan for the same setup
  manager.ps1 -ProfileName work -Preset small-team   another profile of yours: the plan only adds
  manager.ps1 -LeaveProfile work               the plan to take it out of the sum (-ReturnProfile puts it back)
  manager.ps1 -Infos                           how to reach you: optional, kept in a file of this machine
  manager.ps1 -FirstDay                        after the install: write a rule and see it applied
  manager.ps1 -Later                           what is asked later, when, and which part keeps it

Exit 0 when done or when there is nothing to do, 1 when a step failed, 2 when it refused (an unknown preset, a
missing prerequisite that is yours to install, a later catalogue). Works under Windows PowerShell 5.1 and under
PowerShell 7 (Linux: manager.sh brings it).

.PARAMETER Preset
A public preset of the catalogue, a starting point (each part can be added or removed afterwards): home-desk, agent-pilot, workshop, homelab, small-team.
.PARAMETER Agents
Do you pilot AI agents: cloud (online models are fine), local (local models only) or none. Default: cloud.
.PARAMETER Machines
On how many machines: one, some or server. Default: one.
.PARAMETER With
Parts added to the sum (repeatable, or separated by commas).
.PARAMETER Without
Parts left out of the sum.
.PARAMETER Tier
The Brain's starting level (the engine's own word is its profile): default, or lite (no cockpit, for a server).
Default: lite where there is no screen.
.PARAMETER Owner
Your name: with it the plan also creates your own brain (the part's first run). Without it, that step is yours.
.PARAMETER BrainDir
Where your own brain goes (default: the catalogue's, my-brain in your home).
.PARAMETER EngineDir
Where the part's repository is cloned (default: the catalogue's, brain in your home).
.PARAMETER Apply
Run the plan. Without it nothing is changed.
.PARAMETER Status
The settings moment: each part, its state, what is installed, the part's own commands.
.PARAMETER Guide
update or uninstall: the person's gestures for each installed part, in order, with the part's own commands. Runs none.
.PARAMETER Invite
The setup code of a profile, computed again each time: no secret and no identity in it.
.PARAMETER Code
A setup code printed on another machine: it stands for -Preset, -Agents, -Machines, -With, -Without and -Tier.
.PARAMETER ProfileName
Which profile of yours this run is about: its name, its id, or main for the first one. A new name makes a new profile.
.PARAMETER Label
A new name for the profile -ProfileName names (alone), at most 24 characters.
.PARAMETER LeaveProfile
Take this profile out of the machine's sum. Nothing is uninstalled and nothing is deleted.
.PARAMETER ReturnProfile
Put it back.
.PARAMETER Later
What is asked later, each line with its state and the part that keeps it. Read only.
.PARAMETER FirstDay
The guided first day, after the install: Claude Code linked, a first rule written, the rule seen applied, a gesture
refused, a decision found again by a new session. The same command picks up where you are.
.PARAMETER Rule
With -FirstDay: your rule, in place of the question. Written with -Apply.
.PARAMETER Compare
With -FirstDay: a second practice project, where your agent works without the Brain on the same request.
.PARAMETER Decision
With -FirstDay: the decision of the day, file or sqlite, in place of the question. Written with -Apply.
.PARAMETER PracticeDir
With -FirstDay: where the practice project goes (default: carnet, or notebook in English, in your home).
.PARAMETER Infos
Your name and how to reach you: optional, one file of this machine (infos.json). Asked in the terminal, or given with
the five parameters below; an empty value takes a line out.
.PARAMETER InfoName
Your name, as you want to read it.
.PARAMETER InfoMail
An e-mail address, for notifications by e-mail.
.PARAMETER InfoPhone
A phone number, kept for later notifications: nothing uses it today.
.PARAMETER Channel
How you want to be told: none, ntfy, telegram or mail.
.PARAMETER NotifyFor
What for: alerts, or all (the alerts and what waits on you).
.PARAMETER Erase
With -Infos: delete the file.
.PARAMETER Json
One JSON document on the standard output instead of the lines.
.PARAMETER Catalogue
The catalogue to read (default: catalogue.json beside this script).
.PARAMETER Lang
fr or en (default: the system's language).
.PARAMETER Facts
The machine's facts read from a JSON file instead of the probe (a plan for another machine; the tests).
#>
[CmdletBinding()]
param(
    [string]$Preset,
    [ValidateSet('cloud', 'local', 'none')][string]$Agents,
    [ValidateSet('one', 'some', 'server')][string]$Machines,
    [string[]]$With,
    [string[]]$Without,
    [ValidateSet('default', 'lite')][string]$Tier,
    [string]$Owner,
    [string]$BrainDir,
    [string]$EngineDir,
    [switch]$Apply,
    [switch]$Status,
    [ValidateSet('update', 'uninstall')][string]$Guide,
    [switch]$Invite,
    [string]$Code,
    [string]$ProfileName,
    [string]$Label,
    [string]$LeaveProfile,
    [string]$ReturnProfile,
    [switch]$Later,
    [switch]$FirstDay,
    [string]$Rule,
    [string]$PracticeDir,
    [switch]$Compare,
    [ValidateSet('file', 'sqlite')][string]$Decision,
    [switch]$Infos,
    [string]$InfoName,
    [string]$InfoMail,
    [string]$InfoPhone,
    [ValidateSet('none', 'ntfy', 'telegram', 'mail')][string]$Channel,
    [ValidateSet('alerts', 'all')][string]$NotifyFor,
    [switch]$Erase,
    [switch]$Json,
    [string]$Catalogue,
    [ValidateSet('fr', 'en')][string]$Lang,
    [string]$Facts
)

$ErrorActionPreference = 'Stop'
$ManagerVersion = '0.3.2'
$given = $PSBoundParameters
$inv = [Globalization.CultureInfo]::InvariantCulture
$utf8 = New-Object Text.UTF8Encoding $false
$localMail = 'brain@localhost'     # a brain's history when git knows nobody here: no address of anyone's
$onWindows = ([IO.Path]::DirectorySeparatorChar -eq '\')
$userHome = [Environment]::GetFolderPath('UserProfile')
$sigmaHome = if ($env:SIGMA_HOME) { $env:SIGMA_HOME } else { Join-Path $userHome '.sigma' }
$shellExe = (Get-Process -Id $PID).Path
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $Lang) { $Lang = if ([Globalization.CultureInfo]::CurrentUICulture.Name -like 'fr*') { 'fr' } else { 'en' } }
$oldEncoding = [Console]::OutputEncoding
[Console]::OutputEncoding = $utf8
# A package manager run by the Manager (as root, in a container) must never stop on a question nobody sees.
if (-not $onWindows -and -not $env:DEBIAN_FRONTEND) { $env:DEBIAN_FRONTEND = 'noninteractive' }
# A relative path is the person's: read against the folder they are in, which a .NET call does not know.
function Resolve-Given([string]$path) { if ($path) { return $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($path) } else { return $path } }
$Catalogue = Resolve-Given $Catalogue; $Facts = Resolve-Given $Facts
$EngineDir = Resolve-Given $EngineDir; $BrainDir = Resolve-Given $BrainDir; $PracticeDir = Resolve-Given $PracticeDir

# ---------------------------------------------------------------- helpers

function P($o, [string]$name, $default = $null) {
    # A property of an object read from JSON, or the default: never an error on a key a document does not hold.
    if ($null -eq $o) { return $default }
    if ($o -is [Collections.IDictionary]) { if ($o.Contains($name) -and $null -ne $o[$name]) { return $o[$name] } else { return $default } }
    $m = $o.PSObject.Properties[$name]
    if ($null -eq $m -or $null -eq $m.Value) { return $default }
    return $m.Value
}

function Read-JsonFile([string]$path) {
    $full = [IO.Path]::GetFullPath($path)
    return ([IO.File]::ReadAllText($full, [Text.Encoding]::UTF8) | ConvertFrom-Json)
}

$allTexts = Read-JsonFile (Join-Path $here 'manager.texts.json')
$texts = P $allTexts $Lang
function T([string]$key) {
    $fmt = P $texts $key $key
    if ($args.Count -gt 0) { return [string]::Format($inv, $fmt, [object[]]$args) }
    return $fmt
}

function Out-Line([string]$text) { if (-not $Json) { [Console]::Out.WriteLine($text) } }
function Say([string]$tag, [string]$text) { Out-Line ([string]::Format($inv, '{0,-9}{1}', $tag, $text)) }
function Get-Labels($o) { return (P (P $o 'labels') $Lang (P (P $o 'labels') 'en')) }
function Now { return (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ', $inv) }
function Quote-Arg([string]$a) { if ($a -match '[\s"]' -or $a -eq '') { return '"' + $a.Replace('"', '\"') + '"' } else { return $a } }
function Format-Command([string[]]$argv) { return (($argv | ForEach-Object { Quote-Arg $_ }) -join ' ') }

function Stop-Refused([string]$message) {
    # A refusal: said on the error stream, exit 2, nothing written.
    if ($Json) { [Console]::Out.WriteLine((([ordered]@{ schema = 'sigma.manager.report/v1'; manager = $ManagerVersion; ok = $false; refused = $message }) | ConvertTo-Json -Depth 4 -Compress)) }
    else { [Console]::Error.WriteLine('refused: ' + $message) }
    [Console]::OutputEncoding = $oldEncoding
    exit 2
}

function Invoke-Native([string]$exe, [string[]]$argv, [string]$cwd, [switch]$Show) {
    # A program run to its end: its output as text (an error line as its message), its exit code; 127 when it does
    # not start. With -Show its lines are printed as they come, indented.
    $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    $lines = New-Object 'System.Collections.Generic.List[string]'
    $code = 127
    try {
        if ($cwd) { Push-Location -LiteralPath $cwd }
        try {
            $global:LASTEXITCODE = 0
            & $exe @argv 2>&1 | ForEach-Object {
                $s = if ($_ -is [Management.Automation.ErrorRecord]) { $_.Exception.Message } else { "$_" }
                $lines.Add($s)
                if ($Show) { Out-Line ('         | ' + $s) }
            }
            $code = $LASTEXITCODE
            if ($null -eq $code) { $code = 0 }
        } finally { if ($cwd) { Pop-Location } }
    } catch { $lines.Add($_.Exception.Message); $code = 127 }
    $ErrorActionPreference = $old
    return @{ code = [int]$code; out = ($lines -join "`n") }
}

function Find-Version([string]$exe, [string[]]$argv, [string]$pattern) {
    if (-not (Get-Command $exe -ErrorAction SilentlyContinue)) { return $null }
    $r = Invoke-Native $exe $argv
    if ($r.code -ne 0) { return $null }
    $m = [regex]::Match($r.out, $pattern)
    if ($m.Success) { return $m.Groups[1].Value }
    return $null
}

function Test-Min([string]$have, [string]$min) {
    if (-not $min) { return $true }
    $a = @($have.Split('.') | ForEach-Object { [int]($_ -replace '\D.*$', '0') }) + 0, 0, 0
    $b = @($min.Split('.') | ForEach-Object { [int]$_ }) + 0, 0, 0
    for ($i = 0; $i -lt 3; $i++) { if ($a[$i] -gt $b[$i]) { return $true }; if ($a[$i] -lt $b[$i]) { return $false } }
    return $true
}

function Get-Tail([string]$text, [int]$count = 5) {
    # The last lines of a program's output that say something: what a failure shows of it.
    $all = @($text -split "`r?`n" | Where-Object { $_.Trim() })
    return ((@($all | Select-Object -Last $count) | ForEach-Object { $_.TrimEnd() }) -join "`n")
}

function Invoke-Git([string[]]$argv, [string]$cwd) {
    # git with its messages in English, so that a failure can be told from another whatever the system's language.
    $old = $env:LC_ALL
    try { $env:LC_ALL = 'C'; return (Invoke-Native $argv[0] @($argv | Select-Object -Skip 1) $cwd) } finally { $env:LC_ALL = $old }
}

# ---------------------------------------------------------------- which failure it is

function Find-Cause([string]$text) {
    # The failures that can be told from a program's own words (git, pip, a package manager); '' when none is known.
    if ($text -match 'No space left on device|not enough space on the disk|There is not enough space') { return 'disk' }
    if ($text -match 'DO NOT MATCH THE HASHES') { return 'hashes' }
    if ($text -match 'SSL certificate|certificate verify failed|CERTIFICATE_VERIFY_FAILED|unable to get local issuer') { return 'certificate' }
    if ($text -match 'Could not resolve host|Could not resolve proxy|Failed to connect|Connection (was )?(reset|refused|timed out|aborted)|Operation timed out|Temporary failure (in name resolution|resolving)|getaddrinfo failed|Max retries exceeded|NewConnectionError|RPC failed|early EOF|unable to access .https?://') { return 'network' }
    if ($text -match 'invalid reference:|did not match any file\(s\) known to git') { return 'release_missing' }
    if ($text -match 'being used by another process|WinError (5|32)\b|Access is denied|Permission denied') { return 'in_use' }
    return ''
}

function Get-WingetCause([int]$code) {
    # winget's documented exit codes (its returnCodes.md), and Windows' own "cancelled by the user" (1223).
    switch ([string]::Format($inv, '0x{0:X8}', $code)) {
        '0x00000000' { return 'new_window' }
        '0x8A15002B' { return 'new_window' }     # already there, nothing newer to install
        '0x8A15010D' { return 'new_window' }     # already installed
        '0x8A15010C' { return 'consent' }        # cancelled by the user
        '0x000004C7' { return 'consent' }        # 1223, a consent refused
        '0x800704C7' { return 'consent' }        # the same, as an HRESULT
        '0x8A150019' { return 'consent' }        # administrator privileges required
        '0x8A15010F' { return 'policy' }
        '0x8A150008' { return 'network' }
        '0x8A150107' { return 'network' }
        '0x8A15002E' { return 'network' }
        '0x8A150105' { return 'disk' }
        '0x8A150109' { return 'reboot' }
        '0x8A15010A' { return 'reboot' }
        '0x8A15010B' { return 'reboot' }
        default { return 'winget' }
    }
}

function New-Failure([int]$rc, [string]$why, [string]$cause, $data = @()) {
    # A step that failed: its code, what the program said, which failure it is and the words its texts need.
    return @{ ok = $false; rc = $rc; why = $why; cause = $cause; data = @($data) }
}

# ---------------------------------------------------------------- the machine

function Find-Python {
    # The first Python that answers its version: its command, its version, and whether it can make a venv.
    $candidates = if ($onWindows) { @(, @('py', '-3')) + @(, @('python')) + @(, @('python3')) } else { @(, @('python3')) + @(, @('python')) }
    foreach ($c in $candidates) {
        $rest = @($c | Select-Object -Skip 1)
        $v = Find-Version $c[0] ($rest + '--version') 'Python (\d+\.\d+(?:\.\d+)?)'
        if ($v) {
            $venv = (Invoke-Native $c[0] ($rest + @('-c', 'import venv, ensurepip'))).code -eq 0
            return @{ version = $v; command = ($c -join ' '); venv = $venv }
        }
    }
    return $null
}

function Get-ClaudeCode {
    # Claude Code on this machine: whether its command is here and the plugins it lists (read only, its own command);
    # plugins is null when it cannot say.
    if (-not (Get-Command 'claude' -ErrorAction SilentlyContinue)) { return @{ here = $false; plugins = $null } }
    $r = Invoke-Native 'claude' @('plugin', 'list', '--json')
    if ($r.code -ne 0) { return @{ here = $true; plugins = $null } }
    try { $rows = $r.out | ConvertFrom-Json } catch { return @{ here = $true; plugins = $null } }
    return @{ here = $true; plugins = [string[]]@(@($rows) | ForEach-Object { P $_ 'id' } | Where-Object { $_ }) }
}

function Get-Probe {
    # What is on this machine: read only. The names are the machine status document's where it has one.
    $f = [ordered]@{}
    $f.os = if ($onWindows) { 'windows' } elseif (Test-Path '/System/Library/CoreServices') { 'macos' } else { 'linux' }
    $arch = if ($onWindows) { "$env:PROCESSOR_ARCHITECTURE" } else { (Invoke-Native 'uname' @('-m')).out.Trim() }
    $f.arch = switch -Regex ($arch.ToLowerInvariant()) { '^(amd64|x86_64)$' { 'amd64'; break } '^(arm64|aarch64)$' { 'arm64'; break } default { $arch.ToLowerInvariant() } }
    $f.cpu_cores = [Environment]::ProcessorCount
    $mem = $null
    try {
        if ($onWindows) { $mem = [double](Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).TotalPhysicalMemory / 1GB }
        elseif (Test-Path '/proc/meminfo') { $m = [regex]::Match([IO.File]::ReadAllText('/proc/meminfo'), 'MemTotal:\s+(\d+) kB'); if ($m.Success) { $mem = [double]$m.Groups[1].Value / 1MB } }
    } catch { $mem = $null }
    $f.memory_gb = if ($null -ne $mem) { [math]::Round($mem, 1) } else { $null }
    $disk = $null
    try { $disk = [double](New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($userHome))).AvailableFreeSpace / 1GB } catch { $disk = $null }
    $f.disk_free_gb = if ($null -ne $disk) { [math]::Round($disk, 0) } else { $null }
    $gpu = $null
    try { if ($onWindows) { $gpu = (@(Get-CimInstance Win32_VideoController -ErrorAction Stop | ForEach-Object { $_.Name }) -join ', ') } } catch { $gpu = $null }
    $f.gpu = $gpu
    $f.display = if ($onWindows) { $true } else { [bool]($env:DISPLAY -or $env:WAYLAND_DISPLAY) }
    $f.root = if ($onWindows) { $false } else { (Invoke-Native 'id' @('-u')).out.Trim() -eq '0' }
    $f.git = Find-Version 'git' @('--version') 'git version (\d+\.\d+(?:\.\d+)?)'
    $py = Find-Python
    $f.git_identity = if ($f.git) { [bool](Invoke-Native 'git' @('config', 'user.email')).out.Trim() } else { $null }
    $f.python = if ($py) { $py.version } else { $null }
    $f.python_command = if ($py) { $py.command } else { $null }
    $f.python_venv = if ($py) { [bool]$py.venv } else { $false }
    $f.winget = if ($onWindows) { Find-Version 'winget' @('--version') 'v?(\d+\.\d+(?:\.\d+)?)' } else { $null }
    $pkg = $null
    if (-not $onWindows) { foreach ($m in 'apt-get', 'dnf', 'apk') { if (Get-Command $m -ErrorAction SilentlyContinue) { $pkg = $m; break } } }
    $f.pkg = $pkg
    $rt = $null
    foreach ($m in 'docker', 'podman') { if (Get-Command $m -ErrorAction SilentlyContinue) { $rt = $m; break } }
    $f.container_runtime = $rt
    $claude = Get-ClaudeCode
    $f.claude_code = $claude.here
    $f.claude_plugins = $claude.plugins
    $f.shell = 'powershell ' + $PSVersionTable.PSVersion.ToString()
    return $f
}

function Read-Facts([string]$path) {
    $o = Read-JsonFile $path
    $f = [ordered]@{}
    foreach ($p in $o.PSObject.Properties) { $f[$p.Name] = $p.Value }
    return $f
}

function Format-Machine($f) {
    $bits = @("$($f.os) $($f.arch)")
    if ($null -ne $f.memory_gb) { $bits += [string]::Format($inv, '{0:0.#} GB memory', $f.memory_gb) }
    if ($null -ne $f.disk_free_gb) { $bits += [string]::Format($inv, '{0:0} GB free', $f.disk_free_gb) }
    $tools = @()
    foreach ($t in 'git', 'python', 'winget') { if ($f[$t]) { $tools += "$t $($f[$t])" } elseif ($t -ne 'winget' -or $f.os -eq 'windows') { $tools += "$t -" } }
    if ($f.pkg) { $tools += $f.pkg }
    return (($bits -join ', ') + '; ' + ($tools -join ', '))
}

# ---------------------------------------------------------------- the catalogue and the sum

function Read-Catalogue([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) { Stop-Refused (T 'refuse_not_catalogue' $path) }
    try { $c = Read-JsonFile $path } catch { Stop-Refused (T 'refuse_not_catalogue' $path) }
    $schema = [string](P $c 'schema' '')
    if ($schema -ne 'catalogue/v1') {
        if ($schema -like 'catalogue/v*') { Stop-Refused (T 'refuse_catalogue' $schema) }
        Stop-Refused (T 'refuse_not_catalogue' $path)
    }
    return $c
}

function Find-ById($list, [string]$id) { foreach ($x in @($list)) { if ((P $x 'id') -eq $id) { return $x } }; return $null }
function Get-PublicPresets($cat) { return @(@(P $cat 'presets' @()) | Where-Object { (P $_ 'audience') -eq 'public' }) }

function Resolve-Sum($cat, [string]$presetId, [string]$agentsAnswer, [string]$machinesAnswer, [string[]]$add, [string[]]$drop) {
    # The sum: a pure mapping from the answers to the parts, the same as the public page's questionnaire.
    $parts = @(P $cat 'bricks' @())
    $ids = @($parts | ForEach-Object { P $_ 'id' })
    $p = Find-ById (Get-PublicPresets $cat) $presetId
    if ($null -eq $p) { Stop-Refused (T 'refuse_preset' $presetId ((Get-PublicPresets $cat | ForEach-Object { P $_ 'id' }) -join ', ')) }
    $agents = ($agentsAnswer -ne 'none')
    $shown = $p
    $fallback = P $p 'without_agents'
    if (-not $agents -and $fallback) { $shown = Find-ById (Get-PublicPresets $cat) $fallback }
    $terms = New-Object 'System.Collections.Generic.List[string]'
    foreach ($x in @(P $shown 'parts' @())) { if (-not $terms.Contains($x)) { $terms.Add($x) } }
    if ($agents) { foreach ($x in @(P $shown 'parts_with_agents' @())) { if (-not $terms.Contains($x)) { $terms.Add($x) } } }
    if ($machinesAnswer -ne 'one') { foreach ($x in @(P (P $cat 'rules') 'several_machines_add' @())) { if (-not $terms.Contains($x)) { $terms.Add($x) } } }
    $byHand = $false
    foreach ($x in @($add)) {
        if (-not $x) { continue }
        if ($ids -notcontains $x) { Stop-Refused (T 'refuse_part' $x ($ids -join ', ')) }
        if ((P (Find-ById $parts $x) 'state') -eq 'private') { Stop-Refused (T 'refuse_private' $x) }
        if (-not $terms.Contains($x)) { $terms.Add($x); if ($x -eq 'brain' -and -not $agents) { $byHand = $true } }
    }
    foreach ($x in @($drop)) {
        if (-not $x) { continue }
        if ($ids -notcontains $x) { Stop-Refused (T 'refuse_part' $x ($ids -join ', ')) }
        [void]$terms.Remove($x)
    }
    $order = @(P (P $cat 'rules') 'order' $ids)
    $sorted = @($order | Where-Object { $terms.Contains($_) }) + @($terms | Where-Object { $order -notcontains $_ })
    $notes = @()
    $hasBrain = $sorted -contains 'brain'
    if (-not $agents -and ($fallback -or (P $p 'team')) -and -not $hasBrain) { $notes += 'note_no_agents' }
    if ($agentsAnswer -eq 'local' -and $hasBrain) { $notes += 'note_local' }
    if ($sorted.Count -eq 1 -and (P (Find-ById $parts $sorted[0]) 'state') -eq 'planned') { $notes += 'note_mesh_only' }
    $team = [bool](P $p 'team') -and $hasBrain
    if ($team) { $notes += 'note_team' }
    if ($byHand) { $notes += 'note_by_hand' }
    return @{ preset = $p; shown = $shown; terms = $sorted; notes = $notes; team = $team }
}

# ---------------------------------------------------------------- the plan

function Expand-Text([string]$s, $vars) {
    $isPath = $s -match '\{(dir|part_home|target|home|bin)\}'
    foreach ($k in $vars.Keys) { $s = $s.Replace('{' + $k + '}', [string]$vars[$k]) }
    if ($isPath -and $onWindows) { $s = $s.Replace('/', '\') }
    return $s
}
function Expand-Argv($list, $vars) { return @(@($list) | ForEach-Object { Expand-Text ([string]$_) $vars }) }

function Get-PartContext($cat, $part, [string]$tierName, [string]$ownerName) {
    # Everything the catalogue says about installing one part, with its placeholders filled for this machine.
    $dist = Find-ById (P $cat 'distributions' @()) (P $part 'distribution' '')
    $install = P $dist 'install'
    if ($null -eq $dist -or $null -eq $install) { return $null }
    $vars = [ordered]@{ home = $userHome; shell = $shellExe; version = [string](P $dist 'version' ''); profile = $tierName; owner = $ownerName }
    $homeSpec = P $install 'home'
    $envName = P $homeSpec 'env'
    $fromEnv = if ($envName) { [Environment]::GetEnvironmentVariable($envName) } else { $null }
    $vars.part_home = if ($fromEnv) { $fromEnv } else { Expand-Text ([string](P $homeSpec 'default' '{home}')) $vars }
    $vars.dir = if ($EngineDir) { [IO.Path]::GetFullPath($EngineDir) } else { Join-Path $userHome ([string](P $install 'dir' (P $part 'id'))) }
    $os = if ($onWindows) { 'windows' } else { 'posix' }
    $vars.bin = Expand-Text ([string](P (P $install 'bin') $os '')) $vars
    $first = P $install 'first_run'
    $vars.target = if ($BrainDir) { [IO.Path]::GetFullPath($BrainDir) } elseif ($first) { Expand-Text ([string](P $first 'target' '{home}/my-brain')) $vars } else { '' }
    return @{ dist = $dist; install = $install; vars = $vars; first = $first; ref = [string](P $install 'ref') }
}

function Test-Newer([string]$a, [string]$b) { return ($a -ne $b -and [bool]$b -and (Test-Min $a $b)) }

function Get-Unfinished($ctx) {
    # The program's folders still on the disk while no terminal finds its command any more: an uninstall whose last
    # line was not run (a program cannot remove the folder it runs from), or an install cut off. Empty otherwise.
    $launcher = P $ctx.install 'launcher'
    if (-not $launcher -or -not (Test-Path -LiteralPath $ctx.vars.bin)) { return }
    if ($onWindows) {
        $folder = Expand-Text ([string](P $launcher 'windows_path')) $ctx.vars
        $dirs = @(([Environment]::GetEnvironmentVariable('Path', 'Machine'), [Environment]::GetEnvironmentVariable('Path', 'User') -join ';').Split(';') | ForEach-Object { $_.Trim('" ').TrimEnd('\') })
        if ($dirs -contains $folder.TrimEnd('\')) { return }
    } else {
        if (Test-Path -LiteralPath (Expand-Text ([string](P $launcher 'posix')) $ctx.vars)) { return }
        if (Get-Command ([IO.Path]::GetFileName($ctx.vars.bin)) -CommandType Application -ErrorAction SilentlyContinue) { return }
    }
    return @(@(P $ctx.install 'program' @()) | ForEach-Object { Expand-Text ([string]$_) $ctx.vars } | Where-Object { Test-Path -LiteralPath $_ })
}

function Get-RemoveLine([string[]]$paths) {
    $quoted = @($paths | ForEach-Object { "'" + $_ + "'" })
    if ($onWindows) { return 'Remove-Item -Recurse -Force ' + ($quoted -join ', ') } else { return 'rm -rf ' + ($quoted -join ' ') }
}

function Get-BrainRoot($ctx) {
    # The folder of the person's own brain, as the part itself finds it: its variable, else its pointer. '' for none.
    $spec = P $ctx.install 'pinned'
    if (-not $spec) { return '' }
    $root = [Environment]::GetEnvironmentVariable([string](P $spec 'env'))
    if ($root) { return $root }
    $pointer = Expand-Text ([string](P $spec 'pointer')) $ctx.vars
    if (-not (Test-Path -LiteralPath $pointer)) { return '' }
    try { return [string](P (Read-JsonFile $pointer) 'root') } catch { return '' }
}

function Get-Pinned($ctx) {
    # The release the person's own brain asks for, when one is already here: the part's installer installs that one,
    # not the catalogue's. Nothing when there is no brain, or when what it asks for is no plain release.
    $spec = P $ctx.install 'pinned'
    $root = Get-BrainRoot $ctx
    if (-not $root) { return '' }
    try {
        $file = Join-Path $root ([string](P $spec 'file'))
        if (-not (Test-Path -LiteralPath $file)) { return '' }
        $value = Read-JsonFile $file
        foreach ($k in ([string](P $spec 'key')).Split('.')) { $value = P $value $k }
    } catch { return '' }
    if ("$value" -match '^v\d+\.\d+\.\d+$') { return "$value" }
    return ''
}

function Get-Installed($ctx) {
    # The version the part's own command answers, or nothing: read only.
    if (@(Get-Unfinished $ctx).Count) { return $null }
    $verify = P $ctx.install 'verify'
    $run = Expand-Argv (P $verify 'run' @()) $ctx.vars
    if ($run.Count -eq 0 -or -not (Test-Path -LiteralPath $run[0])) { return $null }
    $r = Invoke-Native $run[0] @($run | Select-Object -Skip 1)
    if ($r.code -ne 0) { return $null }
    $m = [regex]::Match($r.out, '(\d+\.\d+(?:\.\d+)?[^\s]*)')
    if ($m.Success) { return $m.Groups[1].Value }
    return $null
}

function Test-Linked($connect, $facts) {
    # The part's plugin is among those Claude Code lists (its name, whatever else a row says).
    return @(P $facts 'claude_plugins' @()) -contains [string](P $connect 'plugin')
}

function Get-ConnectSteps([string]$id, $ctx, $facts) {
    # What links Claude Code to the person's own brain: their gesture (it changes Claude Code's settings), shown in
    # the plan and again at the end; without it no session gets the brain's rules.
    $connect = P $ctx.first 'connect'
    if (-not $connect) { return }
    if (Test-Linked $connect $facts) { New-Step $id 'ok' (T 'linked') 'info'; return }
    if ((P $facts 'claude_code') -eq $false) { New-Step $id 'note' (T 'link_no_claude') 'info' }
    $commands = @(P $connect 'commands' @()); $n = 0
    foreach ($cmd in $commands) {
        $n++
        New-Step $id 'yours' (T 'link_step' $n $commands.Count) 'yours' (Expand-Argv $cmd $ctx.vars) '' @{ link = $true }
    }
}

function Get-JoinSteps([string]$id, $ctx, $facts) {
    # A machine that joins with a setup code: what is left to the person there, named once, in order, as one sheet.
    foreach ($row in @(P $ctx.first 'join' @())) {
        $key = [string](P $row 'key')
        if ($key -eq 'connect') { Get-ConnectSteps $id $ctx $facts; continue }
        New-Step $id 'yours' (T "join_$key") 'yours' (Expand-Argv (P $row 'run' @()) $ctx.vars) '' @{ sheet = $true }
    }
}

function New-Step([string]$part, [string]$kind, [string]$text, [string]$act, $argv = $null, [string]$cwd = '', $extra = $null) {
    return @{ part = $part; kind = $kind; text = $text; act = $act; argv = $argv; cwd = $cwd; extra = $extra }
}

function Get-PartPlan($cat, $part, $facts, [string]$tierName, [string]$ownerName, [bool]$team, [bool]$joining) {
    $id = [string](P $part 'id'); $name = [string](P (Get-Labels $part) 'name' $id)
    $ctx = Get-PartContext $cat $part $tierName $ownerName
    $steps = New-Object 'System.Collections.Generic.List[object]'
    if ($null -eq $ctx) { return @{ ctx = $null; steps = $steps; action = 'later'; installed = $null } }
    $version = [string]$ctx.vars.version
    $installed = Get-Installed $ctx
    $install = $ctx.install; $vars = $ctx.vars
    $action = 'install'
    if ($installed -eq $version) {
        $steps.Add((New-Step $id 'ok' (T 'already' $name $version) 'info'))
        $action = 'none'
    } elseif ($installed) {
        $update = Format-Command @(P (P $ctx.dist 'commands') 'update' @())
        $newer = Test-Newer $installed $version
        $steps.Add((New-Step $id 'ok' $(if ($newer) { T 'newer_version' $name $installed $version } else { T 'other_version' $name $installed $version $update }) 'info'))
        $action = 'none'
    } else {
        # an uninstall this Manager's part did not finish is finished first, by the person: nothing is removed here
        $rest = @(Get-Unfinished $ctx)
        if ($rest.Count -and (Get-Record @(Read-Profiles) $id)) { $steps.Add((New-Step $id 'yours' (T 'unfinished' $name) 'stop' $null '' @{ show = (Get-RemoveLine $rest) })) }
        # a brain that is already here names its release: that one comes back, never another without a word
        $pin = Get-Pinned $ctx
        if ($pin -and $pin -ne $ctx.ref) {
            $steps.Add((New-Step $id 'note' (T 'pinned' $pin $ctx.ref) 'info'))
            $ctx.ref = $pin; $version = $pin.Substring(1); $vars.version = $version
        }
        # 1. what the part needs on the machine
        $missing = @()
        foreach ($need in @(P $install 'needs' @())) {
            $tool = [string](P $need 'tool'); $min = [string](P $need 'min' '')
            $have = $facts[$tool]
            $label = if ($min) { T 'need_min' $tool $min } else { $tool }
            $ok = [bool]$have -and (Test-Min ([string]$have) $min)
            if ($ok -and $tool -eq 'python' -and $facts.Contains('python_venv') -and -not $facts['python_venv']) { $ok = $false }
            if ($ok) { $steps.Add((New-Step $id 'need' (T 'found' $label $have) 'info')) } else { $missing += $need }
        }
        if ($missing.Count -gt 0) {
            if ($facts.os -eq 'windows' -and $facts.winget) {
                foreach ($need in $missing) {
                    $pkgId = [string](P $need 'winget')
                    $wingetArgv = @('winget', 'install', '--id', $pkgId, '-e')
                    # winget asks its own questions on the console: with -Json nobody can see or answer them
                    if ($Json) { $steps.Add((New-Step $id 'yours' (T 'yours_winget' $pkgId) 'stop' $null '' @{ show = (Format-Command $wingetArgv) })) }
                    else { $steps.Add((New-Step $id 'install' (T 'install_winget' $pkgId) 'winget' $wingetArgv '' @{ tool = [string](P $need 'tool'); min = [string](P $need 'min' '') })) }
                }
            } elseif ($facts.os -ne 'windows' -and $facts.pkg) {
                $pkgs = @()
                foreach ($need in $missing) { $pkgs += @(P (P $need 'packages') $facts.pkg @()) }
                # a list of commands, each a list of words: built one command at a time (an array of one array unrolls)
                $line = @()
                if ($facts.pkg -eq 'apt-get') { $line += , ([string[]]@('apt-get', 'update')); $line += , ([string[]](@('apt-get', 'install', '-y') + $pkgs)) }
                elseif ($facts.pkg -eq 'dnf') { $line += , ([string[]](@('dnf', 'install', '-y') + $pkgs)) }
                elseif ($facts.pkg -eq 'apk') { $line += , ([string[]](@('apk', 'add') + $pkgs)) }
                if ($facts.root) { foreach ($cmd in $line) { $steps.Add((New-Step $id 'install' (T 'install_pkg' ($pkgs -join ' ')) 'show' $cmd)) } }
                else { $steps.Add((New-Step $id 'yours' (T 'yours_pkg') 'stop' $null '' @{ show = 'sudo ' + (($line | ForEach-Object { Format-Command $_ }) -join ' && sudo ') })) }
            } else {
                $steps.Add((New-Step $id 'yours' (T 'yours_manual' (($missing | ForEach-Object { P $_ 'tool' }) -join ', ')) 'stop'))
            }
        }
        # 2. the part at its signed release, then its own installer
        $repo = [string](P $install 'repo'); $ref = $ctx.ref
        $dir = [string]$vars.dir
        if (Test-Path -LiteralPath $dir) {
            $steps.Add((New-Step $id 'fetch' (T 'fetch_update' $name $ref) 'fetch' @('git', '-C', $dir, 'fetch', '--tags', '-q', 'origin') '' @{ repo = $repo; dir = $dir }))
        } else {
            $steps.Add((New-Step $id 'fetch' (T 'fetch' $name $ref) 'run' @('git', 'clone', '-q', $repo, $dir)))
        }
        $steps.Add((New-Step $id 'fetch' (T 'signature') 'run' @('git', '-C', $dir, 'switch', '-q', '--detach', $ref)))
        $tierArgs = @(P (P $install 'profiles') $tierName @())
        $planArgv = (Expand-Argv (P $install 'plan' @()) $vars) + $tierArgs
        $applyArgv = (Expand-Argv (P $install 'apply' @()) $vars) + $tierArgs
        # the installer runs from a folder the catalogue names (the clone by default), never from the caller's own:
        # an installer may read the folder it is started in (the Brain's adopts one that holds a config.json)
        $installCwd = Expand-Text ([string](P $install 'cwd' '{dir}')) $vars
        $steps.Add((New-Step $id 'plan' (T 'part_plan') 'show' $planArgv $installCwd))
        $steps.Add((New-Step $id 'install' (T 'part_apply' $tierName) 'show' $applyArgv $installCwd))
        if (P $install 'restore_default_branch') { $steps.Add((New-Step $id 'restore' (T 'restore') 'run' @('git', '-C', $dir, 'switch', '-q', '-'))) }
        $verify = P $install 'verify'
        $expect = Expand-Text ([string](P $verify 'expect' '')) $vars
        $steps.Add((New-Step $id 'verify' (T 'verify' $expect) 'verify' (Expand-Argv (P $verify 'run' @()) $vars) '' @{ expect = $expect; update = (Format-Command @(P (P $ctx.dist 'commands') 'update' @())) }))
    }
    # 3. the part's first run: your own brain
    $first = $ctx.first
    if ($first) {
        $target = [string]$vars.target
        $teamArgs = if ($team) { @(P $first 'team' @()) } else { @() }
        $sheet = $joining -and -not $ownerName -and -not (Test-Path -LiteralPath (Join-Path $target 'config.json'))
        if ($sheet) {
            foreach ($s in @(Get-JoinSteps $id $ctx $facts)) { $steps.Add($s) }
        } elseif ($ownerName -and (Test-Path -LiteralPath (Join-Path $target 'config.json'))) {
            $steps.Add((New-Step $id 'ok' (T 'first_exists' $target) 'info'))
        } elseif ($ownerName) {
            $steps.Add((New-Step $id 'plan' (T 'first_run' $target) 'show' ((Expand-Argv (P $first 'plan' @()) $vars) + $teamArgs) '' @{ first_run = $true }))
            $steps.Add((New-Step $id 'install' (T 'first_run' $target) 'show' ((Expand-Argv (P $first 'apply' @()) $vars) + $teamArgs) '' @{ first_run = $true }))
            if ((P $first 'needs_git_identity') -and (P $facts 'git_identity') -eq $false) { $steps.Add((New-Step $id 'note' (T 'local_identity' $ownerName $localMail $target) 'info')) }
            $then = @(); foreach ($cmd in @(P $first 'then' @())) { $then += , (Expand-Argv $cmd $vars) }
            $steps.Add((New-Step $id 'verify' (T 'first_then') 'then' $null $target @{ commands = $then; identity = [bool](P $first 'needs_git_identity'); owner = $ownerName }))
            if ($action -eq 'none') { $action = 'first_run' }
        } elseif ($action -eq 'install') {
            $yoursVars = [ordered]@{}; foreach ($k in $vars.Keys) { $yoursVars[$k] = $vars[$k] }
            $yoursVars.owner = if ($Lang -eq 'fr') { 'Votre nom' } else { 'Your Name' }
            $steps.Add((New-Step $id 'yours' (T 'first_yours') 'yours' ((Expand-Argv (P $first 'yours' @()) $yoursVars) + $teamArgs)))
        }
        # 4. Claude Code linked to it: with no brain there and none on its way, there is nothing to link
        if (-not $sheet -and ($action -ne 'none' -or (Test-Path -LiteralPath (Join-Path $target 'config.json')))) {
            foreach ($s in @(Get-ConnectSteps $id $ctx $facts)) { $steps.Add($s) }
        }
    }
    return @{ ctx = $ctx; steps = $steps; action = $action; installed = $installed }
}

# ---------------------------------------------------------------- the apply

function Set-LocalIdentity([string]$dir, [string]$name) {
    # A name for the history of one folder, when git knows nobody here. Nothing, or the failure.
    foreach ($pair in @(@('user.name', $name), @('user.email', $localMail))) {
        $r = Invoke-Native 'git' (@('config', '--local') + $pair) $dir
        if ($r.code -ne 0) { return (New-Failure $r.code (Get-Tail $r.out) 'after' @('git config')) }
    }
}

function Invoke-Step($step, $facts) {
    # One step run: @{ ok; rc; why }. A step of kind info or yours runs nothing.
    switch ($step.act) {
        'info' { return @{ ok = $true; rc = 0; why = '' } }
        'yours' { return @{ ok = $true; rc = 0; why = '' } }
        'stop' { return @{ ok = $false; rc = 2; why = $step.text; refused = $true } }
        'run' {
            $r = Invoke-Git $step.argv $step.cwd
            if ($r.code -eq 0) { return @{ ok = $true; rc = 0; why = '' } }
            return (New-Failure $r.code $r.out (Find-Cause $r.out))
        }
        'show' {
            $r = Invoke-Native $step.argv[0] @($step.argv | Select-Object -Skip 1) $step.cwd -Show
            if ($r.code -eq 0) { return @{ ok = $true; rc = 0; why = '' } }
            $cause = Find-Cause $r.out
            if (-not $cause) { $cause = if ($step.extra -and $step.extra.first_run) { 'first_run' } else { 'installer' } }
            return (New-Failure $r.code ("exit $($r.code)`n" + (Get-Tail $r.out)) $cause @($r.code))
        }
        'fetch' {
            $remote = Invoke-Native 'git' @('-C', $step.extra.dir, 'remote', 'get-url', 'origin')
            $a = $remote.out.Trim().TrimEnd('/') -replace '\.git$', ''; $b = ([string]$step.extra.repo).TrimEnd('/') -replace '\.git$', ''
            if ($remote.code -ne 0 -or $a.Replace('\', '/') -ne $b.Replace('\', '/')) { return @{ ok = $false; rc = 2; why = (T 'refuse_clone' $step.extra.dir $step.extra.repo); refused = $true } }
            $r = Invoke-Git $step.argv ''
            if ($r.code -eq 0) { return @{ ok = $true; rc = 0; why = '' } }
            return (New-Failure $r.code $r.out (Find-Cause $r.out))
        }
        'winget' {
            # winget asks its own questions (a source's agreement, a consent): it runs on the console itself, its
            # output never captured, so the person sees them and answers
            $r = @{ code = 127 }
            try { $proc = Start-Process -FilePath $step.argv[0] -ArgumentList @($step.argv | Select-Object -Skip 1) -NoNewWindow -Wait -PassThru; $r.code = [int]$proc.ExitCode } catch { $r.code = 127 }
            # winget changed the PATH of new windows only: read it again for this one, then look for the tool
            $env:Path = ([Environment]::GetEnvironmentVariable('Path', 'Machine'), [Environment]::GetEnvironmentVariable('Path', 'User') -join ';')
            $tool = $step.extra.tool
            $have = if ($tool -eq 'python') { $py = Find-Python; if ($py) { $py.version } else { $null } } else { Find-Version $tool @('--version') '(\d+\.\d+(?:\.\d+)?)' }
            if ($have -and (Test-Min ([string]$have) $step.extra.min)) { $facts[$tool] = $have; return @{ ok = $true; rc = 0; why = '' } }
            $hex = [string]::Format($inv, '0x{0:X8}', $r.code)
            return (New-Failure $(if ($r.code -ne 0) { $r.code } else { 1 }) "winget: $hex" (Get-WingetCause $r.code) @($tool, $hex))
        }
        'verify' {
            $exe = [string]$step.argv[0]; $expect = [string]$step.extra.expect
            if (-not (Test-Path -LiteralPath $exe)) { return (New-Failure 1 "${exe}: not found" 'not_found' @($exe)) }
            $r = Invoke-Native $exe @($step.argv | Select-Object -Skip 1)
            if ($r.code -ne 0) { return (New-Failure $r.code ("exit $($r.code)`n" + (Get-Tail $r.out)) 'no_answer' @($exe)) }
            if ($r.out.Contains($expect)) { return @{ ok = $true; rc = 0; why = '' } }
            return (New-Failure 1 $r.out.Trim() 'version' @($expect, (Get-Tail $r.out 1), $exe, [string]$step.extra.update))
        }
        'then' {
            $identity = (Invoke-Native 'git' @('config', 'user.email')).out.Trim()
            foreach ($cmd in $step.extra.commands) {
                if ($step.extra.identity -and -not $identity -and $cmd[0] -eq 'git' -and $cmd -contains 'commit') {
                    # git does not know the person: this folder alone gets a name for its history, or neither this
                    # commit nor those of the part's own updates could be made
                    Say 'note' (T 'local_identity' $step.extra.owner $localMail $step.cwd)
                    $bad = Set-LocalIdentity $step.cwd $step.extra.owner
                    if ($bad) { return $bad }
                }
                $r = Invoke-Native $cmd[0] @($cmd | Select-Object -Skip 1) $step.cwd -Show
                if ($r.code -ne 0) { return (New-Failure $r.code ((Format-Command $cmd) + ": exit $($r.code)`n" + (Get-Tail $r.out)) 'after' @((Format-Command $cmd))) }
            }
            return @{ ok = $true; rc = 0; why = '' }
        }
    }
    return @{ ok = $false; rc = 1; why = "unknown step $($step.act)" }
}

function Write-Failure($failed) {
    # Which failure it was, in plain words, then what the program said, then what to do. A failure nobody named keeps
    # the program's words alone.
    $r = $failed.result; $cause = [string]$r.cause; $data = @($r.data)
    $said = [string]$r.why
    if ($cause) { Out-Line (T 'failed' $failed.step.n $failed.step.kind (T "why_$cause" @data)) }
    else { Out-Line (T 'failed' $failed.step.n $failed.step.kind $said) }
    if ($cause -and $said) { foreach ($line in ($said -split "`r?`n")) { Out-Line ('         | ' + $line) } }
    if ($cause) { Say 'todo' (T "fix_$cause" @data) }
    if ($cause -ne 'version') { Say 'todo' (T 'run_again') }
}

# ---------------------------------------------------------------- the profiles: one state file each, the sum computed

function New-Setup([string]$presetId, [string]$agentsAnswer, [string]$machinesAnswer, $add, $drop, [string]$levelName) {
    # One profile's choices, and nothing of a person: the preset, the two answers, the parts added or left out by
    # hand (left out wins), the Brain's level when it was chosen ('' when the machine decides).
    $out = [string[]]@(@($drop) | Where-Object { $_ } | Select-Object -Unique)
    $in = [string[]]@(@($add) | Where-Object { $_ -and $out -notcontains $_ } | Select-Object -Unique)
    return @{ preset = $presetId; agents = $agentsAnswer; machines = $machinesAnswer; with = $in; without = $out; level = $levelName }
}

function Get-SetupKey($setup) {
    return ((@($setup.preset, $setup.agents, $setup.machines, ((@($setup.with) | Sort-Object) -join ','), ((@($setup.without) | Sort-Object) -join ','), $setup.level)) -join '|')
}

function Read-Versioned([string]$path, [string]$schema) {
    # A file of the Manager: a later version, or one that cannot be read, is refused by name and never written over.
    try { $o = Read-JsonFile $path } catch { Stop-Refused (T 'refuse_unreadable' $path) }
    $have = [string](P $o 'schema' '')
    if ($have -ne $schema) { Stop-Refused (T 'refuse_state' $path $have $schema) }
    return $o
}

function ConvertTo-Stamp($value) { if ($value -is [datetime]) { return $value.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ', $inv) } else { return [string]$value } }

function Read-Profiles {
    # The profiles of this account, the first one first: state.json, then profiles/<id>/state.json by their date.
    $files = @()
    $first = Join-Path $sigmaHome 'state.json'
    if (Test-Path -LiteralPath $first) { $files += @{ path = $first; main = $true } }
    $dir = Join-Path $sigmaHome 'profiles'
    if (Test-Path -LiteralPath $dir) {
        foreach ($d in @(Get-ChildItem -LiteralPath $dir -Directory | Sort-Object Name)) {
            $f = Join-Path $d.FullName 'state.json'
            if (Test-Path -LiteralPath $f) { $files += @{ path = $f; main = $false } }
        }
    }
    $rows = @(foreach ($x in $files) {
            $o = Read-Versioned $x.path 'sigma.manager.state/v1'
            $me = P $o 'profile'
            $id = [string](P $me 'id' $(if ($x.main) { 'main' } else { Split-Path -Leaf (Split-Path -Parent $x.path) }))
            $setup = New-Setup ([string](P $o 'preset' '')) ([string](P $o 'agents' 'cloud')) ([string](P $o 'machines' 'one')) @(P $o 'with' @()) @(P $o 'without' @()) ([string](P $o 'level' ''))
            @{ id = $id; main = $x.main; path = $x.path; label = [string](P $me 'label' ''); added = (ConvertTo-Stamp (P $me 'added' '')); left = (ConvertTo-Stamp (P $me 'left' '')); setup = $setup; state = $o }
        })
    return @(@($rows | Where-Object { $_.main }) + @($rows | Where-Object { -not $_.main } | Sort-Object { $_.added }, { $_.id }))
}

function Get-Terms($cat, $setup) {
    # A stored profile's parts. What a later catalogue no longer holds counts for nothing; it never stops the others.
    if ($null -eq (Find-ById (Get-PublicPresets $cat) $setup.preset)) { return @() }
    $known = @(@(P $cat 'bricks' @()) | Where-Object { (P $_ 'state') -ne 'private' } | ForEach-Object { P $_ 'id' })
    $sum = Resolve-Sum $cat $setup.preset $setup.agents $setup.machines @($setup.with | Where-Object { $known -contains $_ }) @($setup.without | Where-Object { $known -contains $_ })
    return @($sum.terms)
}

function Get-Union($cat, $list) {
    # The machine's sum: what the counting profiles ask for, computed at each run and never stored.
    $all = @(foreach ($p in @($list)) { if ($p -and -not $p.left) { Get-Terms $cat $p.setup } })
    return @(@(P (P $cat 'rules') 'order' @()) | Where-Object { $all -contains $_ })
}

function Get-ProfileName($cat, $p) {
    if ($p.label) { return $p.label }
    $preset = Find-ById (Get-PublicPresets $cat) $p.setup.preset
    return [string](P (Get-Labels $preset) 'name' $p.id)
}

function Find-Profile($cat, $list, [string]$name) {
    # By its id, its name, main for the first one, or the name shown for a profile nobody named.
    foreach ($p in $list) { if ($p.id -eq $name -or $p.label -eq $name) { return $p } }
    foreach ($p in $list) { if (($p.main -and $name -eq 'main') -or (-not $p.label -and (Get-ProfileName $cat $p) -eq $name)) { return $p } }
    return $null
}

function Get-Known($cat, [string]$name) {
    $list = @(Read-Profiles)
    $p = Find-Profile $cat $list $name
    if (-not $p) { Stop-Refused (T 'refuse_profile' $name $(if ($list.Count) { (@($list | ForEach-Object { Get-ProfileName $cat $_ })) -join ', ' } else { T 'none' })) }
    return $p
}

function Assert-Label([string]$name) {
    if (-not $name.Trim() -or $name.Length -gt 24 -or $name -match '[\x00-\x1f\x7f]' -or $name -eq 'main') { Stop-Refused (T 'refuse_label' $name) }
}

function Select-Target($cat, $list, $wanted, $setup, [bool]$fromCode) {
    # Which profile this run is about, and what changes for it: '' (nothing), new, setup or back. A code read where
    # a profile exists proposes a new one, unless one already holds that very setup (the same command run again).
    $p = $wanted
    if (-not $p -and -not $ProfileName) {
        if ($fromCode) { foreach ($x in $list) { if ((Get-SetupKey $x.setup) -eq (Get-SetupKey $setup)) { $p = $x; break } } }
        else { $p = @($list | Where-Object { $_.main }) | Select-Object -First 1 }
    }
    if ($p) {
        $change = if ($p.left) { 'back' } elseif ((Get-SetupKey $p.setup) -ne (Get-SetupKey $setup)) { 'setup' } else { '' }
        return @{ id = $p.id; main = $p.main; path = $p.path; label = $p.label; added = $p.added; left = ''; setup = $setup; state = $p.state; change = $change }
    }
    if ($ProfileName) { Assert-Label $ProfileName }
    $id = 'p-' + [guid]::NewGuid().ToString('N').Substring(0, 12)
    $first = @($list | Where-Object { $_.main }).Count -eq 0
    $path = if ($first) { Join-Path $sigmaHome 'state.json' } else { Join-Path (Join-Path (Join-Path $sigmaHome 'profiles') $id) 'state.json' }
    return @{ id = $id; main = $first; path = $path; label = $ProfileName; added = ''; left = ''; setup = $setup; state = $null; change = 'new' }
}

function Write-File([string]$path, [string]$text) {
    # Written beside, then put in place: a run cut off leaves the file as it was.
    $full = [IO.Path]::GetFullPath($path)
    [void](New-Item -ItemType Directory -Force -Path (Split-Path -Parent $full))
    $new = $full + '.new'
    [IO.File]::WriteAllText($new, '', $utf8)
    # readable by this account alone; on Windows the home's own rights already say so
    if (-not $onWindows) { [void](Invoke-Native 'chmod' @('600', $new)) }
    [IO.File]::WriteAllText($new, $text, $utf8)
    Move-Item -LiteralPath $new -Destination $full -Force
}

function Save-Profile($p, $setup, $partsDone) {
    if (-not $p.added) { $p.added = Now }
    if ($p.id -eq 'main') { $p.id = 'p-' + [guid]::NewGuid().ToString('N').Substring(0, 12) }
    $me = [ordered]@{ id = $p.id; label = $p.label; added = $p.added }
    if ($p.left) { $me.left = $p.left }
    $state = [ordered]@{ schema = 'sigma.manager.state/v1'; updated = (Now); manager = $ManagerVersion; profile = $me; preset = $setup.preset; agents = $setup.agents; machines = $setup.machines
        with = [string[]]@($setup.with); without = [string[]]@($setup.without); level = $setup.level; parts = [ordered]@{} }
    $old = P $p.state 'parts'
    if ($old) { foreach ($x in $old.PSObject.Properties) { $state.parts[$x.Name] = $x.Value } }
    foreach ($k in $partsDone.Keys) { $state.parts[$k] = $partsDone[$k] }
    Write-File $p.path (($state | ConvertTo-Json -Depth 6) + "`n")
}

function Get-Record($list, [string]$id) {
    # What the Manager recorded of a part it installed, whichever profile it was for.
    foreach ($p in @($list)) { $r = P (P $p.state 'parts') $id; if ($r) { return $r } }
    return $null
}

# ---------------------------------------------------------------- the setup code (version 1): printed and read here only

$withoutFile = '.git/without-brain.json'     # in the second practice project: one session's settings, the Brain's plugin off
$codeAlphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ'     # no I, L, O or U: what is read aloud is typed back
$codeAgents = @('cloud', 'local', 'none'); $codeMachines = @('one', 'some', 'server'); $codeLevels = @('', 'default', 'lite')
$codeVersion = 1; $codeSlots = 4                        # the part numbers version 1 can hold: 1 to 4
# Six characters. Four hold 20 bits: 3 of version, 17 of choices (the preset's number, the answers, the level, then
# one of three values per part number). Two hold the rest of those 20 bits by the prime 1021, which no single wrong
# character and no swap of two neighbours among the first four leaves unchanged.

function Get-Code($cat, $setup) {
    # The code of a setup, or '' when version 1 cannot hold it.
    $preset = Find-ById (Get-PublicPresets $cat) $setup.preset
    $v = [int](P $preset 'number' 0)
    if ($v -lt 1 -or $v -gt 58) { return '' }
    $v = (($v * 3 + [array]::IndexOf($codeAgents, $setup.agents)) * 3 + [array]::IndexOf($codeMachines, $setup.machines)) * 3 + [array]::IndexOf($codeLevels, $setup.level)
    $picks = @(0) * $codeSlots
    foreach ($side in @(@{ ids = $setup.with; value = 1 }, @{ ids = $setup.without; value = 2 })) {
        foreach ($id in @($side.ids | Where-Object { $_ })) {
            $part = Find-ById (P $cat 'bricks' @()) $id
            if ((P $part 'state') -eq 'private') { continue }
            $n = [int](P $part 'number' 0)
            if ($n -lt 1 -or $n -gt $codeSlots) { return '' }
            $picks[$n - 1] = $side.value
        }
    }
    foreach ($x in $picks) { $v = $v * 3 + $x }
    $v += $codeVersion * 131072
    $check = $v % 1021
    $out = ''
    foreach ($power in 32768, 1024, 32, 1) { $out += $codeAlphabet[[int][math]::Floor($v / $power) % 32] }
    return $out + '-' + $codeAlphabet[[int][math]::Floor($check / 32)] + $codeAlphabet[$check % 32]
}

function Read-Code($cat, [string]$text) {
    # The setup a code stands for: @{ ok; setup }, or which refusal it is: length, alphabet, check, version, unknown.
    $x = ($text.ToUpperInvariant().Replace('O', '0') -replace '[IL]', '1') -replace '[^0-9A-Z]', ''
    $digits = @($x.ToCharArray() | ForEach-Object { $codeAlphabet.IndexOf($_) })
    if ($digits -contains -1) { return @{ ok = $false; why = 'alphabet'; data = $text } }
    if ($digits.Count -gt 6 -and [math]::Floor($digits[0] / 4) -gt $codeVersion) { return @{ ok = $false; why = 'version'; data = [int][math]::Floor($digits[0] / 4) } }
    if ($digits.Count -ne 6) { return @{ ok = $false; why = 'length'; data = $text } }
    $v = 0; foreach ($d in $digits[0..3]) { $v = $v * 32 + $d }
    if ($v % 1021 -ne $digits[4] * 32 + $digits[5]) { return @{ ok = $false; why = 'check'; data = $text } }
    $version = [int][math]::Floor($v / 131072); $v = $v % 131072
    if ($version -ne $codeVersion) { return @{ ok = $false; why = 'version'; data = $version } }
    $with = @(); $without = @(); $bad = $false
    for ($n = $codeSlots; $n -ge 1; $n--) {
        $pick = $v % 3; $v = [int][math]::Floor($v / 3)
        if ($pick -eq 0) { continue }
        $part = @(@(P $cat 'bricks' @()) | Where-Object { [int](P $_ 'number' 0) -eq $n -and (P $_ 'state') -ne 'private' }) | Select-Object -First 1
        if (-not $part) { $bad = $true } elseif ($pick -eq 1) { $with = @([string](P $part 'id')) + $with } else { $without = @([string](P $part 'id')) + $without }
    }
    $level = $codeLevels[$v % 3]; $v = [int][math]::Floor($v / 3)
    $machine = $codeMachines[$v % 3]; $v = [int][math]::Floor($v / 3)
    $agent = $codeAgents[$v % 3]; $number = [int][math]::Floor($v / 3)
    $preset = @(Get-PublicPresets $cat | Where-Object { [int](P $_ 'number' 0) -eq $number }) | Select-Object -First 1
    if ($bad -or -not $preset) { return @{ ok = $false; why = 'unknown'; data = $text } }
    return @{ ok = $true; setup = (New-Setup ([string](P $preset 'id')) $agent $machine $with $without $level) }
}

function Add-Log($entry) {
    [void](New-Item -ItemType Directory -Force -Path $sigmaHome)
    [IO.File]::AppendAllText([IO.Path]::GetFullPath((Join-Path $sigmaHome 'manager.log.jsonl')), (($entry | ConvertTo-Json -Depth 6 -Compress) + "`n"), $utf8)
}

# ---------------------------------------------------------------- your machine, your profiles

function Write-Report($o) {
    if (-not $Json) { return }
    $doc = [ordered]@{ schema = 'sigma.manager.report/v1'; manager = $ManagerVersion }
    foreach ($k in $o.Keys) { $doc[$k] = $o[$k] }
    [Console]::Out.WriteLine(($doc | ConvertTo-Json -Depth 8 -Compress))
}

function Test-Interactive {
    if ($Json -or -not [Environment]::UserInteractive) { return $false }
    try { return -not [Console]::IsInputRedirected } catch { return $false }
}

function Get-ProfileRow($cat, $p) {
    return [ordered]@{ id = $p.id; label = $p.label; name = (Get-ProfileName $cat $p); preset = $p.setup.preset; counts = (-not $p.left); sum = @(Get-Terms $cat $p.setup); code = (Get-Code $cat $p.setup) }
}

function Get-ManagerCommand([string]$rest) {
    $sh = if ($onWindows) { 'powershell -NoProfile -ExecutionPolicy Bypass -File manager.ps1 ' } else { 'sh manager.sh ' }
    return $sh + $rest
}

function Write-Machine($cat, $list) {
    # The view of your machines: this one's card, read from the parts; its profiles; who wants each part. Nothing is asked,
    # and no list of machines or of people is kept.
    $anchor = $null; $name = [Environment]::MachineName
    foreach ($part in @(P $cat 'bricks' @())) {
        $ctx = Get-PartContext $cat $part 'default' ''
        if (-not $ctx) { continue }
        $file = Join-Path $ctx.vars.part_home 'machine.json'
        if (Test-Path -LiteralPath $file) { try { $m = Read-JsonFile $file; $anchor = P $m 'anchor'; $name = [string](P $m 'name' $name) } catch { $anchor = $null } }
    }
    Say 'here' $(if ($anchor) { T 'card_anchor' $name ([string]$anchor).Substring(0, [math]::Min(12, ([string]$anchor).Length)) } else { T 'card_name' $name })
    $rows = @(foreach ($p in $list) { Get-ProfileRow $cat $p })
    foreach ($r in $rows) {
        $what = if ($r.sum.Count) { $r.sum -join ' + ' } else { T 'sum_empty' }
        Say 'profile' ((T $(if ($r.counts) { 'card_profile' } else { 'card_left' }) $r.name $r.preset $what) + $(if ($r.code) { '   ' + (T 'card_code' $r.code) } else { '' }))
    }
    $wanted = @()
    $counting = @($list | Where-Object { -not $_.left })
    if ($counting.Count) {
        foreach ($id in @(Get-Union $cat $counting)) {
            $who = @($counting | Where-Object { @(Get-Terms $cat $_.setup) -contains $id } | ForEach-Object { Get-ProfileName $cat $_ })
            $wanted += [ordered]@{ id = $id; wanted_by = $who }
            Say 'wanted' (T 'card_wanted' $id ($who -join ', '))
        }
    }
    if (@($list).Count -gt 1) { Say 'note' (T 'not_a_wall') }
    Say 'next' (T 'card_next' (Get-ManagerCommand '-Invite'))
    return [ordered]@{ name = $name; anchor = $anchor; profiles = $rows; sum = $wanted }
}

function Invoke-Invite($cat) {
    # The code of one profile (the first one that counts when none is named) and the line to type on the other machine.
    $list = @(Read-Profiles)
    if (-not $list.Count) { Stop-Refused (T 'refuse_no_setup') }
    $p = if ($ProfileName) { Get-Known $cat $ProfileName } else { @(@($list | Where-Object { -not $_.left }) + $list)[0] }
    $code = Get-Code $cat $p.setup
    if (-not $code) { Stop-Refused (T 'code_cannot') }
    Say 'code' (T 'code_of' $code (Get-ProfileName $cat $p))
    Say 'holds' (T 'code_holds')
    Say 'never' (T 'code_never')
    Say 'there' (T 'code_there' (Get-ManagerCommand "-Code $code"))
    Write-Report ([ordered]@{ mode = 'invite'; ok = $true; code = $code; profile = (Get-ProfileRow $cat $p) })
}

function Invoke-Rename($cat) {
    if (-not $ProfileName) { Stop-Refused (T 'refuse_label_alone') }
    $p = Get-Known $cat $ProfileName
    Assert-Label $Label
    foreach ($x in @(Read-Profiles)) { if ($x.id -ne $p.id -and (Get-ProfileName $cat $x) -eq $Label) { Stop-Refused (T 'refuse_label_taken' $Label) } }
    Say 'profile' (T 'profile_named' (Get-ProfileName $cat $p) $Label)
    if ($Apply) { $p.label = $Label; Save-Profile $p $p.setup ([ordered]@{}); Out-Line (T 'kept') } else { Out-Line (T 'keep_only') }
    Write-Report ([ordered]@{ mode = $(if ($Apply) { 'apply' } else { 'plan' }); ok = $true; profile = (Get-ProfileRow $cat $p) })
}

function Invoke-Move($cat) {
    # Out of the sum, or back into it. Leaving is the first of three separate gestures: the other two are shown.
    $leaving = [bool]$LeaveProfile
    $p = Get-Known $cat $(if ($leaving) { $LeaveProfile } else { $ReturnProfile })
    $list = @(Read-Profiles); $name = Get-ProfileName $cat $p
    $already = $leaving -eq [bool]$p.left
    $rest = @($list | Where-Object { $_.id -ne $p.id -and -not $_.left })
    $offered = @(); $machine = @()
    if ($already) { Say 'ok' (T $(if ($leaving) { 'leave_already' } else { 'back_already' }) $name) }
    elseif (-not $leaving) { Say 'profile' (T 'profile_back' $name) }
    if ($leaving) {
        $after = @(Get-Union $cat $rest)
        if (-not $already) { Say '1.' (T 'leave_1' $name) }
        foreach ($id in @(Get-Terms $cat $p.setup)) {
            $part = Find-ById (P $cat 'bricks' @()) $id
            if ($after -contains $id) { Say 'stays' (T 'leave_kept' $id ((@($rest | Where-Object { @(Get-Terms $cat $_.setup) -contains $id } | ForEach-Object { Get-ProfileName $cat $_ })) -join ', ')); continue }
            if ((P $part 'of') -eq 'machine') { $machine += $id; Say 'stays' (T 'leave_machine' $id); continue }
            $ctx = Get-PartContext $cat $part 'default' ''
            if ($ctx -and (Get-Installed $ctx)) { $offered += $id; Say '2.' (T 'leave_2' $id (Get-ManagerCommand '-Guide uninstall')) }
        }
        if (-not $offered.Count) { Say '2.' (T 'leave_2_none') }
        Say '3.' (T 'leave_3')
    }
    $change = if ($leaving) { 'left' } else { 'back' }
    if (-not $already) {
        if ($Apply) {
            $p.left = if ($leaving) { Now } else { '' }
            Save-Profile $p $p.setup ([ordered]@{})
            Add-Log ([ordered]@{ schema = 'sigma.manager.log/v1'; at = (Now); finished = (Now); manager = $ManagerVersion; verb = 'profile'; mode = 'apply'; part = $null; profile = $p.id; change = $change; ok = $true; steps = @() })
            Out-Line (T 'kept')
        } else { Out-Line (T 'keep_only') }
    }
    Write-Report ([ordered]@{ mode = $(if ($Apply) { 'apply' } else { 'plan' }); ok = $true; change = $(if ($already) { '' } else { $change }); profile = (Get-ProfileRow $cat $p); offered = $offered; of_the_machine = $machine })
}

# ---------------------------------------------------------------- the guides: the person's gestures, never run here

function Get-InstalledParts($cat) {
    foreach ($part in @(P $cat 'bricks' @())) {
        $ctx = Get-PartContext $cat $part 'default' ''
        if (-not $ctx) { continue }
        $v = Get-Installed $ctx
        if ($v) { @{ part = $part; ctx = $ctx; version = $v; id = [string](P $part 'id'); name = [string](P (Get-Labels $part) 'name') } }
    }
}

function Write-Sheet($x, [string]$sheet, [string]$clone) {
    # One numbered sheet of the catalogue: what to do, then the part's own command.
    $n = 0
    foreach ($row in @(P (P $x.ctx.dist 'sheets') $sheet @())) {
        $key = [string](P $row 'key')
        if ($key -eq 'clone' -and -not (Test-Path -LiteralPath (Join-Path $clone '.git'))) { continue }
        $n++
        $cmd = if (P $row 'run') { Format-Command (Expand-Argv (P $row 'run') $x.ctx.vars) } else { '' }
        $text = T "guide_$key" $clone
        Say "$n." $text
        if ($cmd) { Out-Line ('           ' + $cmd) }
        [ordered]@{ n = $n; key = $key; text = $text; command = $cmd }
    }
}

function Get-UnfinishedParts($cat) {
    foreach ($part in @(P $cat 'bricks' @())) {
        $ctx = Get-PartContext $cat $part 'default' ''
        if (-not $ctx) { continue }
        $rest = @(Get-Unfinished $ctx)
        if ($rest.Count) { @{ id = [string](P $part 'id'); name = [string](P (Get-Labels $part) 'name'); line = (Get-RemoveLine $rest) } }
    }
}

function Write-ManagerStays {
    # What the Manager itself leaves: its folder, and on Linux the PowerShell its bootstrap brought.
    Say 'stays' (T 'guide_stays_manager' $sigmaHome)
    if ($onWindows) { return }
    # its version's folder alone: PowerShell keeps a person's own history and modules beside it
    $brought = @(Get-ChildItem -LiteralPath (Join-Path $userHome '.local/share/powershell') -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'pwsh') } | ForEach-Object { $_.FullName })
    $cache = Join-Path $userHome '.cache/sigma-manager'
    if (Test-Path -LiteralPath $cache) { $brought += $cache }
    if ($brought.Count) { Say 'stays' (T 'guide_stays_shell' ($brought -join ', ')) }
}

function Invoke-Guide($cat, [string]$verb) {
    $list = @(Read-Profiles); $rows = @()
    foreach ($x in @(Get-InstalledParts $cat)) {
        $clone = [string](P (Get-Record $list $x.id) 'dir' $x.ctx.vars.dir)
        $row = [ordered]@{ id = $x.id; installed = $x.version; catalogue = [string]$x.ctx.vars.version }
        Say 'part' (T $(if ($verb -eq 'update' -and (Test-Newer $x.version $x.ctx.vars.version)) { 'guide_update_newer' } else { "guide_$verb" }) $x.name $x.version $x.ctx.vars.version)
        Say 'where' (T 'guide_terminal')
        if ($verb -eq 'update') {
            $row.steps = @(Write-Sheet $x 'update' $clone)
            Say 'safe' (T 'guide_update_safe')
            $back = P (P $x.ctx.dist 'guides') 'rollback'
            if ($back) { $row.rollback_guide = $back; Say 'back' (T 'rollback_guide' $back) }
        } else {
            $row.wanted_by = @($list | Where-Object { -not $_.left -and @(Get-Terms $cat $_.setup) -contains $x.id } | ForEach-Object { Get-ProfileName $cat $_ })
            if ($row.wanted_by.Count) { Say 'note' (T 'guide_wanted' ($row.wanted_by -join ', ')) }
            Out-Line ''; Out-Line (T 'guide_choice_program')
            $row.steps = @(Write-Sheet $x 'uninstall' $clone)
            Out-Line ''; Out-Line (T 'guide_choice_traces')
            $row.steps_with_traces = @(Write-Sheet $x 'uninstall_traces' $clone)
            Out-Line ''
            Say 'stays' (T 'guide_stays_brain' $x.ctx.vars.target)
            Say 'stays' (T 'guide_stays_tools')
            Write-ManagerStays
            Say 'return' (T 'guide_return' $x.ctx.vars.target)
        }
        $rows += $row
        Out-Line ''
    }
    $halves = @(Get-UnfinishedParts $cat)
    foreach ($h in $halves) { Say 'todo' (T 'unfinished' $h.name); Out-Line ('           ' + $h.line); $rows += [ordered]@{ id = $h.id; installed = $null; unfinished = $h.line } }
    if ($verb -eq 'uninstall' -and -not @($rows | Where-Object { $_.installed }).Count) { Write-ManagerStays }
    Out-Line (T $(if ($rows.Count) { 'guide_ran_nothing' } else { 'guide_nothing' }))
    Write-Report ([ordered]@{ mode = 'guide'; ok = $true; verb = $verb; parts = $rows })
}

# ---------------------------------------------------------------- what is asked later

function Test-Done($found, [string]$what) {
    # The state a part's own answer gives for one line; $null when it cannot say.
    if ($null -eq $found) { return $null }
    switch ($what) {
        'device' { return [bool](P $found 'device') }
        'recovery' { return @(@(P $found 'recipients' @()) | Where-Object { (P $_ 'kind') -eq 'recovery' }).Count -gt 0 }
        'seats' { return @(@(P $found 'seats' @()) | Where-Object { $_ }).Count -gt 0 }
    }
    return $null
}

function Invoke-Later($cat) {
    $rows = @(); $answers = @{}
    $list = @(Read-Profiles)
    $infosFile = Join-Path $sigmaHome 'infos.json'
    $own = @(
        @{ key = 'infos'; state = $(if (Test-Path -LiteralPath $infosFile) { 'done' } else { 'open' }); command = (Get-ManagerCommand '-Infos') },
        @{ key = 'profile'; state = $(if ($list.Count -gt 1) { 'done' } else { 'open' }); command = (Get-ManagerCommand '-ProfileName <name> -Preset <preset>') },
        @{ key = 'machine'; state = 'open'; command = (Get-ManagerCommand '-Invite') })
    $all = @($own)
    foreach ($x in @(Get-InstalledParts $cat)) {
        foreach ($row in @(P $x.ctx.dist 'later' @())) {
            $state = 'see'
            $read = P $row 'read'
            if ($read) {
                $argv = Expand-Argv $read $x.ctx.vars; $k = $argv -join ' '
                if (-not $answers.ContainsKey($k)) {
                    $cwd = if (Test-Path -LiteralPath (Join-Path $x.ctx.vars.target 'config.json')) { [string]$x.ctx.vars.target } else { '' }
                    $r = Invoke-Native $argv[0] @($argv | Select-Object -Skip 1) $cwd
                    $answers[$k] = $null
                    if ($r.code -eq 0) { try { $answers[$k] = $r.out | ConvertFrom-Json } catch { $answers[$k] = $null } }
                }
                $done = Test-Done $answers[$k] ([string](P $row 'done'))
                if ($null -ne $done) { $state = if ($done) { 'done' } else { 'open' } }
            }
            $all += @{ key = [string](P $row 'key'); state = $state; command = (Format-Command (Expand-Argv (P $row 'run' @()) $x.ctx.vars)) }
        }
    }
    $all += @{ key = 'mesh'; state = 'planned'; command = '' }
    $all += @{ key = 'hardware'; state = 'planned'; command = '' }
    Out-Line (T 'later_head'); Out-Line ''
    foreach ($r in $all) {
        $rows += [ordered]@{ key = $r.key; state = $r.state; when = (T "later_when_$($r.key)"); what = (T "later_what_$($r.key)"); kept_by = (T "later_kept_$($r.key)"); command = $r.command }
        Say (T "state_$($r.state)") ($rows[-1].when + $(if ($Lang -eq 'fr') { ' : ' } else { ': ' }) + $rows[-1].what)
        Out-Line ('           ' + $rows[-1].kept_by)
        if ($r.command) { Out-Line ('           ' + $r.command) }
    }
    Out-Line ''; Out-Line (T 'accounts_head')
    foreach ($k in 'git', 'agent', 'second') { Say '-' (T "accounts_$k") }
    Out-Line ''; Out-Line (T 'phrase_head')
    foreach ($k in 'random', 'place', 'paper') { Say '-' (T "phrase_$k") }
    Out-Line ''; Out-Line (T 'never_head')
    foreach ($k in 'password', 'account', 'key', 'sent') { Say '-' (T "never_$k") }
    Write-Report ([ordered]@{ mode = 'later'; ok = $true; later = $rows })
}

# ---------------------------------------------------------------- -Infos, how to reach you: optional, one file of this machine

$infoNames = @('InfoName', 'InfoMail', 'InfoPhone', 'Channel', 'NotifyFor')
function Test-Mail([string]$x) { return $x -match '^[^\s@]+@[^\s@]+\.[^\s@]+$' -and $x.Length -le 120 }
function Test-Phone([string]$x) { return $x -match '^\+?[0-9][0-9 ().-]{2,29}$' }
function Test-Name([string]$x) { return $x.Length -le 120 -and $x -notmatch '[\x00-\x1f\x7f]' }

function Read-Field([string]$question, [string]$current, [scriptblock]$check, [string]$wrong) {
    # One optional question: empty keeps what is there, - takes it out, a wrong answer is asked again.
    while ($true) {
        $x = (Read-Host ($question + $(if ($current) { " [$current]" } else { '' }))).Trim()
        if (-not $x) { return $current }
        if ($x -eq '-') { return '' }
        if (& $check $x) { return $x }
        Out-Line (T $wrong)
    }
}

function Invoke-Infos($cat, [bool]$interactive) {
    $path = Join-Path $sigmaHome 'infos.json'
    $exists = Test-Path -LiteralPath $path
    $old = if ($exists) { Read-Versioned $path 'sigma.infos/v1' } else { $null }
    $asking = @($infoNames | Where-Object { $given.ContainsKey($_) }).Count -gt 0
    $doWrite = [bool]$Apply
    if ($Erase) {
        if ($asking) { Stop-Refused (T 'refuse_erase_and') }
        if ($exists -and $doWrite) { Remove-Item -LiteralPath $path -Force }
        Out-Line (T $(if (-not $exists) { 'infos_none' } elseif ($doWrite) { 'infos_erased' } else { 'infos_erase_plan' }) $path)
        Write-Report ([ordered]@{ mode = $(if ($doWrite) { 'apply' } else { 'plan' }); ok = $true; infos = [ordered]@{ path = $path; fields = @() } })
        return
    }
    $was = P $old 'notify'
    $v = @{ name = [string](P $old 'name' ''); mail = [string](P $old 'mail' ''); phone = [string](P $old 'phone' ''); channel = [string](P $was 'channel' 'none'); about = [string](P $was 'about' 'alerts') }
    foreach ($k in 'head', 'local', 'skip') { Out-Line (T "infos_$k") }
    Out-Line ''
    if ($asking) {
        if ($given.ContainsKey('InfoName')) { $v.name = $InfoName.Trim() }
        if ($given.ContainsKey('InfoMail')) { $v.mail = $InfoMail.Trim() }
        if ($given.ContainsKey('InfoPhone')) { $v.phone = $InfoPhone.Trim() }
        if ($given.ContainsKey('Channel')) { $v.channel = $Channel }
        if ($given.ContainsKey('NotifyFor')) { $v.about = $NotifyFor }
        if (-not (Test-Name $v.name)) { Stop-Refused (T 'infos_bad_name') }
        if ($v.mail -and -not (Test-Mail $v.mail)) { Stop-Refused (T 'infos_bad_mail') }
        if ($v.phone -and -not (Test-Phone $v.phone)) { Stop-Refused (T 'infos_bad_phone') }
    } elseif ($interactive) {
        $asking = $true
        Out-Line (T 'infos_how')
        $v.name = Read-Field (T 'q_info_name') $v.name { param($x) Test-Name $x } 'infos_bad_name'
        $v.mail = Read-Field (T 'q_info_mail') $v.mail { param($x) Test-Mail $x } 'infos_bad_mail'
        $v.phone = Read-Field (T 'q_info_phone') $v.phone { param($x) Test-Phone $x } 'infos_bad_phone'
        $channels = @('none', 'ntfy', 'telegram', 'mail')
        $v.channel = $channels[(Read-Choice (T 'q_info_channel') @($channels | ForEach-Object { T "channel_$_" }) ([array]::IndexOf($channels, $v.channel)))]
        if ($v.channel -ne 'none') { $v.about = @('alerts', 'all')[(Read-Choice (T 'q_info_about') @((T 'about_alerts'), (T 'about_all')) ([array]::IndexOf(@('alerts', 'all'), $v.about)))] }
        Out-Line ''
    }
    $doc = [ordered]@{ schema = 'sigma.infos/v1' }
    foreach ($k in 'name', 'mail', 'phone') { if ($v[$k]) { $doc[$k] = $v[$k] } }
    if ($v.channel -ne 'none') { $doc.notify = [ordered]@{ channel = $v.channel; about = $v.about } }
    $fields = @($doc.Keys | Where-Object { $_ -ne 'schema' })
    $text = ($doc | ConvertTo-Json -Depth 4)
    $written = $false
    if (-not $fields.Count) { Out-Line (T $(if ($exists) { 'infos_emptied' } else { 'infos_nothing' }) $path) }
    else {
        Say 'file' (T $(if ($asking) { 'infos_file' } else { 'infos_there' }) $path)
        foreach ($line in ($text -split "`r?`n")) { Out-Line ('           ' + $line) }
    }
    if ($asking -and ($fields.Count -or $exists)) {
        if ($interactive -and -not $doWrite) { $doWrite = (Read-Host (T 'q_info_write')) -match '^(y|o)' }
        if ($doWrite) {
            if ($fields.Count) { Write-File $path ($text + "`n") } else { Remove-Item -LiteralPath $path -Force }
            $written = $true
            Out-Line (T $(if ($fields.Count) { 'infos_written' } else { 'infos_erased' }) $path)
        } else { Out-Line (T 'keep_only') }
    }
    $next = @()
    if ($v.channel -ne 'none') {
        if ($v.channel -eq 'mail' -and -not $v.mail) { Say 'note' (T 'infos_mail_missing') }
        foreach ($d in @(P $cat 'distributions' @())) {
            $c = P (P $d 'contact') $v.channel
            if (-not $c) { continue }
            $next += Format-Command @(P $c 'run')
            Say 'yours' ((T 'infos_secret') + ' : ' + $next[-1])
            Say 'note' (T 'infos_names' (@(P $c 'names') -join ', '))
        }
    }
    # an agent reads this report: which lines are filled, never what they hold
    Write-Report ([ordered]@{ mode = $(if ($written) { 'apply' } else { 'plan' }); ok = $true; infos = [ordered]@{ path = $path; fields = $fields; channel = $v.channel; written = $written }; yours = $next })
}

# ---------------------------------------------------------------- the questions, when no preset was given

function Read-Choice([string]$question, [string[]]$labels, [int]$default = 0) {
    Out-Line ''
    Out-Line $question
    for ($i = 0; $i -lt $labels.Count; $i++) { Out-Line ([string]::Format($inv, '  {0}. {1}', $i + 1, $labels[$i])) }
    while ($true) {
        $answer = Read-Host (T 'pick' ($default + 1))
        if (-not $answer) { return $default }
        $n = 0
        if ([int]::TryParse($answer, [ref]$n) -and $n -ge 1 -and $n -le $labels.Count) { return $n - 1 }
    }
}

# ---------------------------------------------------------------- the first day: a rule written, then seen applied

function Find-Bash {
    # The bash the part's hooks run in. On Windows it is Git's, found from git itself: the one on the PATH may be
    # another system's (WSL), which does not see the same paths. '' when there is none.
    if (-not $onWindows) { return [string](P (Get-Command 'bash' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1) 'Source' '') }
    if (-not (Get-Command 'git' -ErrorAction SilentlyContinue)) { return '' }
    $dir = (Invoke-Native 'git' @('--exec-path')).out.Trim().Replace('/', '\')
    while ($dir) {
        foreach ($x in 'bin\bash.exe', 'usr\bin\bash.exe') { $exe = Join-Path $dir $x; if (Test-Path -LiteralPath $exe) { return $exe } }
        $dir = Split-Path -Parent $dir
    }
    return ''
}

function Invoke-Hook($day, $ctx, $hook, $payload, [switch]$Apart) {
    # What one of the part's own hooks answers to an event, as an agent's session would get it: @{ answer; why }. No
    # session is started and no command of the event is run. With -Apart the hook gets an empty home of its own, thrown
    # away after: a question of the Manager's must not enter the part's ledger as an agent's refusal.
    $bash = Find-Bash
    if (-not $bash) { return @{ answer = $null; why = (T 'day_no_bash') } }
    $argv = @(Expand-Argv $hook $ctx.vars)
    if (-not (Test-Path -LiteralPath $argv[0])) { return @{ answer = $null; why = $argv[0] } }
    $work = Join-Path ([IO.Path]::GetTempPath()) ('sigma-' + [guid]::NewGuid().ToString('N'))
    [void](New-Item -ItemType Directory -Path $work)
    $file = Join-Path $work 'event.json'
    [IO.File]::WriteAllText($file, ($payload | ConvertTo-Json -Depth 4 -Compress), $utf8)
    # by the environment, never on the command line: a path with a space or a quote reaches the hook as it is
    $set = @{ SIGMA_HOOK = $argv[0]; SIGMA_HOOK_ARG = $argv[1]; SIGMA_HOOK_EVENT = $file; BRAIN_SELFTIME = '0'; BRAIN_CONFIG = (Join-Path $ctx.vars.target 'config.json') }
    if ($Apart) { $set.BRAIN_HOME = $work; $set.BRAIN_PYTHON = Expand-Text ([string](P (P $day 'python') $(if ($onWindows) { 'windows' } else { 'posix' }))) $ctx.vars }
    $old = @{}
    foreach ($k in $set.Keys) { $old[$k] = [Environment]::GetEnvironmentVariable($k); [Environment]::SetEnvironmentVariable($k, $set[$k]) }
    try { $r = Invoke-Native $bash @('-p', '-c', 'set -f; IFS=; exec bash -p $SIGMA_HOOK $SIGMA_HOOK_ARG < $SIGMA_HOOK_EVENT') $userHome }
    finally {
        foreach ($k in $old.Keys) { [Environment]::SetEnvironmentVariable($k, $old[$k]) }
        Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
    }
    $line = @($r.out -split "`r?`n" | Where-Object { $_.StartsWith('{') }) | Select-Object -Last 1
    if ($line) { try { return @{ answer = (P ($line | ConvertFrom-Json) 'hookSpecificOutput'); why = '' } } catch { $line = $null } }
    $said = Get-Tail $r.out 2
    return @{ answer = $null; why = $(if ($said) { $said } else { T 'day_silent' }) }
}

function Read-Rules([string]$path) {
    # The person's own rules: the bullets under their heading ("How I work"), in either language, and where the next one goes.
    $text = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
    $eol = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
    $heads = @('fr', 'en' | ForEach-Object { '## ' + (P (P $allTexts $_) 'day_heading') })
    $lines = @($text.TrimEnd() -split "`r?`n"); $rules = @(); $after = -1; $in = $false; $head = ''
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '^#{1,2} ') { $in = $heads -contains $lines[$i].TrimEnd(); if ($in) { $after = $i; $head = $lines[$i].TrimEnd().Substring(3) } }
        elseif ($in -and $lines[$i].Trim()) { $after = $i; if ($lines[$i] -match '^- (.+)$') { $rules += $Matches[1].Trim() } }
    }
    return @{ path = $path; lines = $lines; eol = $eol; rules = $rules; after = $after; head = $(if ($head) { $head } else { T 'day_heading' }) }
}

function Add-Rule($file, [string]$rule) {
    # One line more in the rules file, everything else as it was.
    $lines = $file.lines
    if ($file.after -lt 0) { $new = $lines + @('', "## $($file.head)", '', "- $rule") }
    else {
        $gap = if ($lines[$file.after].StartsWith('## ')) { @('') } else { @() }
        $new = @($lines[0..$file.after]) + $gap + @("- $rule") + @($lines | Select-Object -Skip ($file.after + 1))
    }
    [IO.File]::WriteAllText($file.path, (($new -join $file.eol) + $file.eol), $utf8)
}

function Test-Rule([string]$x) { return $x.Length -ge 3 -and $x.Length -le 200 -and $x -notmatch '[\x00-\x1f\x7f]' -and -not $x.Contains('<!--') }

function Save-Rule([string]$root, [string]$path, [string]$ownerName, [string]$waiting) {
    # The rule in the brain's history: this file alone, and only when nothing of the person's was waiting in it.
    if ($waiting) { return $waiting }
    $commit = @('commit', '-q', '-m', (T 'day_rule_commit'), '--', $path)
    if (-not (Invoke-Native 'git' @('config', 'user.email') $root).out.Trim()) { $why = Set-LocalIdentity $root $ownerName; if ($why) { return $why.why } }
    $r = Invoke-Native 'git' $commit $root
    if ($r.code -ne 0) { return (Get-Tail $r.out 1) }
    return ''
}

function Test-Practice([string]$dir) {
    # A folder this Manager made: it says so in its own git configuration, nowhere else.
    if (-not (Test-Path -LiteralPath (Join-Path $dir '.git'))) { return $false }
    return (Invoke-Native 'git' @('config', '--local', '--get', 'sigma.practice') $dir).out.Trim() -eq 'true'
}

function New-Practice([string]$dir, [string]$ownerName) {
    # The practice project: a list and the program that shows it, in a git repository with one commit. '' or why not.
    try {
        [void](New-Item -ItemType Directory -Force -Path $dir)
        [IO.File]::WriteAllText((Join-Path $dir (T 'practice_program')), (T 'practice_code'), $utf8)
        [IO.File]::WriteAllText((Join-Path $dir (T 'practice_list')), (T 'practice_tasks'), $utf8)
    } catch { return $_.Exception.Message }
    foreach ($argv in @(@('init', '-q'), @('config', '--local', 'sigma.practice', 'true'), @('add', '-A'))) {
        $r = Invoke-Native 'git' $argv $dir
        if ($r.code -ne 0) { return (Get-Tail $r.out 1) }
    }
    if (-not (Invoke-Native 'git' @('config', 'user.email') $dir).out.Trim()) { $why = Set-LocalIdentity $dir $ownerName; if ($why) { return $why.why } }
    $r = Invoke-Native 'git' @('commit', '-q', '-m', (T 'practice_commit')) $dir
    if ($r.code -ne 0) { return (Get-Tail $r.out 1) }
    return ''
}

function Get-Try([string]$rule) {
    # What to ask the agent for a rule, and what of its work shows the rule: one of the two proposed, or the person's.
    foreach ($k in 'commit', 'library') { foreach ($l in 'fr', 'en') { if ((P (P $allTexts $l) "try_${k}_rule") -eq $rule) { return @{ kind = $k; ask = (T "try_${k}_ask") } } } }
    return @{ kind = 'own'; ask = (T 'try_own_ask') }
}

function Get-Trace([string]$dir, [string]$kind) {
    # What the agent left in the practice project since its first commit; $null when nothing changed.
    $git = { param([string[]]$argv) @((Invoke-Native 'git' (@('-c', 'core.quotepath=off') + $argv) $dir).out -split "`r?`n" | Where-Object { $_.Trim() }) }
    $first = @(& $git @('rev-list', '--max-parents=0', 'HEAD'))[-1]
    $files = @(@(& $git @('diff', '--name-only', $first)) + @(& $git @('ls-files', '--others', '--exclude-standard')) | Select-Object -Unique)
    $head = @(& $git @('rev-parse', 'HEAD'))[0]
    if ($kind -eq 'commit') { if ($head -eq $first) { return $null }; return @{ message = @(& $git @('log', '-1', '--format=%B')); files = $files; imports = @() } }
    if (-not $files.Count) { return $null }
    $imports = @(& $git @('diff', $first, '--', '*.py') | Where-Object { $_ -match '^\+\s*(import|from)\s' } | ForEach-Object { $_.Substring(1).Trim() })
    return @{ message = @(); files = $files; imports = $imports }
}

function Write-Trace($trace, [string]$kind, [string]$rule) {
    if (-not $trace) { Say 'open' (T 'day_trace_none'); return }
    if ($kind -eq 'commit') { Say 'seen' (T 'day_trace_commit'); foreach ($x in $trace.message) { Out-Line ('           ' + $x) } }
    else {
        Say 'seen' ((T 'day_trace_files') + ' ' + ($trace.files -join ', '))
        if ($kind -eq 'library') {
            if ($trace.imports.Count) { Say 'seen' (T 'day_trace_imports'); foreach ($x in $trace.imports) { Out-Line ('           ' + $x) } }
            else { Say 'seen' (T 'day_trace_no_import') }
        }
    }
    Say 'you' (T 'day_judge' $rule)
}

function Get-SessionSince($day, $ctx, [string]$path) {
    # When a session last got the rules since a file was written: the mark the part's hook leaves for each session.
    $dir = Expand-Text ([string](P $day 'marks')) $ctx.vars
    $since = (Get-Item -LiteralPath $path).LastWriteTimeUtc
    $mark = @(Get-ChildItem -LiteralPath $dir -Filter '*.ok' -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTimeUtc -gt $since } | Sort-Object LastWriteTimeUtc) | Select-Object -Last 1
    if ($mark) { return $mark.LastWriteTime.ToString('yyyy-MM-dd HH:mm', $inv) } else { return '' }
}

function Read-Claude { if ($Facts) { $f = Read-Facts $Facts; return @{ claude_code = (P $f 'claude_code'); claude_plugins = (P $f 'claude_plugins') } } else { $c = Get-ClaudeCode; return @{ claude_code = $c.here; claude_plugins = $c.plugins } } }

function Get-Other([string]$dir) {
    # The twin of the practice project, for the agent without the Brain: the one that is there, else this language's.
    $names = @(@($Lang, 'fr', 'en') | ForEach-Object { $dir.TrimEnd('/', '\') + (P (P $allTexts $_) 'practice_without') })
    foreach ($x in $names) { if (Test-Practice $x) { return $x } }
    return $names[0]
}

function New-Other([string]$dir, [string]$ownerName, [string]$plugin) {
    # The same project, with a settings file inside .git, where the agent does not see it as its work: the person hands
    # it to one session of Claude Code, and their own settings are never written.
    $why = New-Practice $dir $ownerName
    if ($why) { return $why }
    [IO.File]::WriteAllText((Join-Path $dir $withoutFile), (@{ enabledPlugins = @{ $plugin = $false } } | ConvertTo-Json -Compress), $utf8)
    return ''
}

function Write-Work([string]$side, $trace, [string]$kind) {
    # One side of the comparison: what the agent left there.
    $rows = if ($kind -eq 'commit') { @($trace.message) } else { @(($trace.files -join ', ')) + @($trace.imports) }
    Say 'seen' (T "day_compare_$side")
    foreach ($x in $rows) { Out-Line ('           ' + $x) }
}

function Find-Decision($day, $ctx) {
    # The decision of the day in the brain's log, whichever was chosen and in whichever language: read by the part.
    foreach ($l in @($Lang) + @('fr', 'en' | Where-Object { $_ -ne $Lang })) {
        foreach ($k in 'file', 'sqlite') {
            $argv = @(Expand-Argv (P $day 'read') $ctx.vars) + @((P (P $allTexts $l) "decide_${k}_title"), '--json')
            $r = Invoke-Native $argv[0] @($argv | Select-Object -Skip 1) $userHome
            if ($r.code -ne 0) { continue }
            try { $row = @(P ($r.out | ConvertFrom-Json) 'adrs' @())[0] } catch { continue }
            if ($row) { return @{ id = [string](P $row 'id'); file = (Join-Path $ctx.vars.target ([string](P $row 'file'))); text = [string](P $row 'text') } }
        }
    }
    return $null
}

function Add-Decision($day, $ctx, [string]$choice, [string]$ownerName) {
    # The decision written by the part's own command, its views redone, then saved in the brain's history when nothing
    # of the person's was waiting there. @{ ok; why }: why the decision, or its place in the history, is missing.
    $root = [string]$ctx.vars.target
    $isGit = Test-Path -LiteralPath (Join-Path $root '.git')
    $waiting = if (-not $isGit) { T 'day_rule_no_git' } elseif ((Invoke-Native 'git' @('status', '--porcelain') $root).out.Trim()) { T 'day_brain_dirty' } else { '' }
    $argv = @(Expand-Argv (P $day 'decide') $ctx.vars) + @((T "decide_${choice}_title"), '--context', (T 'decide_context'), '--decision', (T "decide_${choice}"), '--why', (T "decide_${choice}_why"), '--revisit', (T "decide_${choice}_revisit"))
    $r = Invoke-Native $argv[0] @($argv | Select-Object -Skip 1) $root
    if ($r.code -ne 0) { return @{ ok = $false; why = (Get-Tail $r.out 2) } }
    $argv = @(Expand-Argv (P $day 'sync') $ctx.vars)
    $r = Invoke-Native $argv[0] @($argv | Select-Object -Skip 1) $root
    if ($r.code -ne 0) { return @{ ok = $true; why = (Get-Tail $r.out 2) } }
    if ($waiting) { return @{ ok = $true; why = $waiting } }
    if (-not (Invoke-Native 'git' @('config', 'user.email') $root).out.Trim()) { $bad = Set-LocalIdentity $root $ownerName; if ($bad) { return @{ ok = $true; why = $bad.why } } }
    foreach ($argv in @(@('add', '-A'), @('commit', '-q', '-m', (T "decide_${choice}_title")))) {
        $r = Invoke-Native 'git' $argv $root
        if ($r.code -ne 0) { return @{ ok = $true; why = (Get-Tail $r.out 1) } }
    }
    return @{ ok = $true; why = '' }
}

function Write-DayStep([int]$n, [string]$key, [string]$state) { Out-Line ''; Out-Line ("$n/5  " + (T "day_$key") + '   [' + (T "day_state_$state") + ']') }

function Invoke-FirstDay($cat, [bool]$interactive) {
    # The guided first day. Nothing of it is stored: each run reads where the person is from what is there (the plugin
    # Claude Code lists, the rules file, the marks of the sessions, the practice project).
    $day = $null; $ctx = $null
    foreach ($part in @(P $cat 'bricks' @())) { $ctx = Get-PartContext $cat $part 'default' ''; if ($ctx) { $day = P $ctx.first 'first_day'; if ($day) { break } } }
    if (-not $day -or -not (Get-Installed $ctx)) { Stop-Refused (T 'first_day_no_part' (Get-ManagerCommand '-Preset agent-pilot -Apply')) }
    if (-not $BrainDir) { $known = Get-BrainRoot $ctx; if ($known -and (Test-Path -LiteralPath (Join-Path $known 'config.json'))) { $ctx.vars.target = $known } }
    $root = [string]$ctx.vars.target
    $configPath = Join-Path $root 'config.json'
    if (-not (Test-Path -LiteralPath $configPath)) {
        $yours = [ordered]@{}; foreach ($k in $ctx.vars.Keys) { $yours[$k] = $ctx.vars[$k] }
        $yours.owner = if ($Lang -eq 'fr') { 'Votre nom' } else { 'Your Name' }
        Stop-Refused (T 'first_day_no_brain' $root (Format-Command (Expand-Argv (P $ctx.first 'yours' @()) $yours)))
    }
    try { $config = Read-JsonFile $configPath } catch { Stop-Refused (T 'refuse_unreadable' $configPath) }
    $ownerName = [string](P (P $config 'identity') 'owner' 'Owner')
    $path = [string](@(P $config ([string](P $day 'rules')) @()) | Select-Object -First 1)
    if ($path) { $path = [IO.Path]::GetFullPath((Join-Path $root $path)) }
    if (-not $path -or -not (Test-Path -LiteralPath $path)) { Stop-Refused (T 'first_day_no_rules' $(if ($path) { $path } else { $configPath })) }
    $newRule = ($Rule.Trim() -replace '^- +', '')
    if ($given.ContainsKey('Rule') -and -not (Test-Rule $newRule)) { Stop-Refused (T 'day_rule_bad') }
    $doWrite = [bool]$Apply; $changed = $false; $steps = @()
    foreach ($k in 'head', 'pause') { Out-Line (T "first_day_$k") }

    # 1. the agent linked: the person's gesture, looked at again when they say it is done
    $connect = P $ctx.first 'connect'
    $claude = Read-Claude; $linked = Test-Linked $connect $claude
    Write-DayStep 1 'link' $(if ($linked) { 'done' } elseif ($claude.claude_code -and $null -eq $claude.claude_plugins) { 'unknown' } else { 'open' })
    if ($linked) { Say 'ok' (T 'linked') }
    else {
        if ($claude.claude_code -and $null -eq $claude.claude_plugins) { Say 'note' (T 'day_link_unknown') }
        Say 'yours' (T 'day_link_how')
        foreach ($s in @(Get-ConnectSteps '' $ctx $claude)) { if ($s.argv) { Out-Line ('           ' + (Format-Command $s.argv)) } else { Say 'note' $s.text } }
        while ($interactive -and -not $linked) {
            if ((Read-Host (T 'q_day_wait_link')).Trim() -like 's*') { break }
            $linked = Test-Linked $connect (Read-Claude)
            Say $(if ($linked) { 'ok' } else { 'open' }) (T $(if ($linked) { 'linked' } else { 'day_link_not_yet' }))
        }
    }
    $steps += [ordered]@{ key = 'link'; state = $(if ($linked) { 'done' } else { 'open' }) }

    # 2. the rule
    $file = Read-Rules $path
    $have = if ($file.rules.Count) { [string]$file.rules[-1] } else { '' }
    Write-DayStep 2 'rule' $(if ($have -and (-not $newRule -or $file.rules -contains $newRule)) { 'done' } else { 'open' })
    if (-not $have -and -not $newRule) {
        Out-Line (T 'day_rule_what')
        if ($interactive) {
            $own = @('commit', 'library' | ForEach-Object { T "try_${_}_rule" })
            $i = Read-Choice (T 'q_day_rule') @($own + (T 'day_rule_own'))
            if ($i -lt $own.Count) { $newRule = $own[$i] }
            while (-not $newRule) {
                $x = (Read-Host (T 'q_day_rule_own')).Trim() -replace '^- +', ''
                if (Test-Rule $x) { $newRule = $x } else { Out-Line (T 'day_rule_bad') }
            }
        } else { Say 'yours' (Get-ManagerCommand ('-FirstDay -Rule ' + (Quote-Arg (T 'try_commit_rule')) + ' -Apply')) }
    }
    if ($newRule -and $file.rules -contains $newRule) { Say 'ok' (T 'day_rule_there'); $have = $newRule }
    elseif ($newRule) {
        Say 'file' (T 'day_rule_plan' $path $file.head)
        Out-Line ('           - ' + $newRule)
        if ($interactive -and -not $doWrite) { $yes = (Read-Host (T 'q_day_rule_write')) -match '^(y|o)' } else { $yes = $doWrite }
        if ($yes) {
            $waiting = if (-not (Test-Path -LiteralPath (Join-Path $root '.git'))) { T 'day_rule_no_git' } elseif ((Invoke-Native 'git' @('status', '--porcelain', '--', $path) $root).out.Trim()) { T 'day_rule_dirty' } else { '' }
            Add-Rule $file $newRule; $changed = $true; $have = $newRule
            Say 'ok' (T 'day_rule_written' $path)
            $why = Save-Rule $root $path $ownerName $waiting
            if ($why) { Say 'note' (T 'day_rule_unsaved' $why) } else { Say 'ok' (T 'day_rule_saved') }
        }
    } elseif ($have) { Out-Line ('           - ' + $have) }
    if ($have) { Say 'note' (T 'day_rule_change' $path) }
    $steps += [ordered]@{ key = 'rule'; state = $(if ($have) { 'done' } else { 'open' }); file = $path; rule = $have }

    # 3. the rule applied: what a session gets, then a session that got it, then what the agent did
    $try = Get-Try $have
    $practice = $PracticeDir
    if (-not $practice) {
        $names = @((T 'practice_dir')) + @('fr', 'en' | ForEach-Object { P (P $allTexts $_) 'practice_dir' })
        $practice = Join-Path $userHome $names[0]
        foreach ($x in $names) { $dir = Join-Path $userHome $x; if (Test-Practice $dir) { $practice = $dir; break } }
    }
    $isPractice = Test-Practice $practice
    $session = if ($have) { Get-SessionSince $day $ctx $path } else { '' }
    $applied = [ordered]@{ key = 'applied'; state = $(if ($session) { 'done' } else { 'open' }); received = $null; session = $session; practice = $null; trace = $null }
    Write-DayStep 3 'applied' $applied.state
    if ($have) {
        $r = Invoke-Hook $day $ctx (P $day 'receives') @{ hook_event_name = 'SessionStart' }
        $said = @(([string](P $r.answer 'additionalContext' '')) -split "`n" | Where-Object { $_ -eq "- $have" })
        $applied.received = $said.Count -gt 0
        if ($applied.received) { Say 'ok' (T 'day_received'); Out-Line ('           - ' + $have) } else { Say 'note' (T 'day_not_received' $(if ($r.why) { $r.why } else { $path })) }
        if ($isPractice) { Say 'ok' (T 'day_practice_there' $practice) }
        elseif (Test-Path -LiteralPath $practice) { Say 'note' (T 'day_practice_taken' $practice) }
        else {
            Say 'try' (T 'day_practice' $practice)
            if ($interactive -and -not $doWrite) { $yes = (Read-Host (T 'q_day_practice')) -match '^(y|o)' } else { $yes = $doWrite }
            if ($yes) {
                $why = New-Practice $practice $ownerName
                if ($why) { Say 'note' (T 'day_practice_failed' $why) } else { $isPractice = $true; $changed = $true; Say 'ok' (T 'day_practice_there' $practice) }
            }
        }
        $trace = if ($isPractice) { Get-Trace $practice $try.kind } else { $null }
        # with a rule of the person's own there may be nothing to look at: their session is enough
        $enough = { $session -and ($trace -or $try.kind -eq 'own' -or -not $isPractice) }
        if (-not (& $enough)) {
            Say 'yours' (T 'day_open')
            if ($isPractice) { Out-Line ('           cd ' + (Quote-Arg $practice)) }
            Out-Line '           claude'
            Out-Line ('         ' + (T $(if ($try.kind -eq 'own') { 'day_ask_own' } else { 'day_ask' })))
            Out-Line ('           ' + $try.ask)
        }
        while ($interactive -and -not (& $enough)) {
            if ((Read-Host (T 'q_day_wait')).Trim() -like 's*') { break }
            $session = Get-SessionSince $day $ctx $path
            $trace = if ($isPractice) { Get-Trace $practice $try.kind } else { $null }
            if (-not $session) { Say 'open' (T 'day_no_session') }
            elseif (-not (& $enough)) { Say 'open' (T 'day_trace_none') }
        }
        if ($session) {
            Say 'ok' (T 'day_session' $session)
            if ($isPractice) { Write-Trace $trace $try.kind $have }
        } else { Say 'open' (T 'day_no_session') }
        Say 'note' (T 'day_advice')
        $applied.session = $session; $applied.state = if ($session) { 'done' } else { 'open' }
        if ($isPractice) { $applied.practice = $practice }
        if ($trace) { $applied.trace = [ordered]@{ kind = $try.kind; message = ($trace.message -join "`n"); files = $trace.files; imports = $trace.imports } }
        # the same request without the Brain: optional, it costs a second session; a rule of the person's own has no trace
        if ($isPractice -and $try.kind -ne 'own' -and ($trace -or $Compare)) {
            $other = Get-Other $practice
            $isOther = Test-Practice $other
            if (-not $isOther -and (Test-Path -LiteralPath $other)) { Say 'note' (T 'day_practice_taken' $other) }
            elseif (-not $isOther) {
                Say 'option' (T 'day_compare')
                if ($interactive -and -not $doWrite) { $yes = (Read-Host (T 'q_day_compare' $other)) -match '^(y|o)' } else { $yes = $doWrite -and $Compare }
                if ($yes) {
                    $why = New-Other $other $ownerName ([string](P $connect 'plugin'))
                    if ($why) { Say 'note' (T 'day_practice_failed' $why) } else { $isOther = $true; $changed = $true }
                } elseif (-not $interactive) { Say 'yours' (Get-ManagerCommand '-FirstDay -Compare -Apply') }
            }
            if ($isOther) {
                $bare = Get-Trace $other $try.kind
                if (-not $bare) {
                    Say 'yours' (T 'day_open')
                    Out-Line ('           cd ' + (Quote-Arg $other)); Out-Line "           claude --settings $withoutFile"
                    Out-Line ('         ' + (T 'day_compare_same')); Out-Line ('           ' + $try.ask)
                }
                while ($interactive -and -not $bare) {
                    if ((Read-Host (T 'q_day_wait')).Trim() -like 's*') { break }
                    $bare = Get-Trace $other $try.kind
                    if (-not $bare) { Say 'open' (T 'day_trace_none') }
                }
                if ($bare -and $trace) { Write-Work 'with' $trace $try.kind; Write-Work 'without' $bare $try.kind; Say 'you' (T 'day_compare_judge') }
                $applied.compare = [ordered]@{ folder = $other; without = $(if ($bare) { [ordered]@{ message = ($bare.message -join "`n"); files = $bare.files; imports = $bare.imports } } else { $null }) }
            }
        }
    } else { Say 'open' (T 'day_after_rule') }
    $steps += $applied

    # 4. a gesture refused: the guard asked, the command never run
    $vars = [ordered]@{ practice = (Split-Path -Leaf $practice) }
    $refused = Format-Command (Expand-Argv (P $day 'refused' @()) $vars)
    $r = Invoke-Hook $day $ctx (P $day 'refuses') @{ hook_event_name = 'PreToolUse'; tool_name = 'Bash'; cwd = $userHome; tool_input = @{ command = $refused } } -Apart
    $denied = (P $r.answer 'permissionDecision') -eq 'deny'
    Write-DayStep 4 'guard' $(if ($denied) { 'done' } else { 'unknown' })
    Out-Line (T 'day_guard_asked'); Out-Line ('           ' + $refused)
    if ($denied) { Say 'refused' (T 'day_guard_refused'); Say 'yours' (T 'day_guard_yours') } else { Say 'note' (T 'day_guard_unknown' $(if ($r.why) { $r.why } else { T 'day_silent' })) }
    if (-not $linked) { Say 'note' (T 'day_guard_link') }
    $steps += [ordered]@{ key = 'guard'; state = $(if ($denied) { 'done' } else { 'unknown' }); command = $refused }

    # 5. a decision, then a new session that finds it
    $found = Find-Decision $day $ctx
    $session = if ($found) { Get-SessionSince $day $ctx $found.file } else { '' }
    Write-DayStep 5 'decision' $(if ($session) { 'done' } else { 'open' })
    if (-not $found) {
        Out-Line (T 'day_decision_what')
        $choice = $Decision
        if ($interactive -and -not $choice) { $choice = @('file', 'sqlite')[(Read-Choice (T 'q_day_decision') @((T 'decide_file_label'), (T 'decide_sqlite_label')))] }
        if (-not $choice) { Say 'yours' (Get-ManagerCommand '-FirstDay -Decision file -Apply') }
        else {
            Say 'file' (T 'day_decision_plan' $root)
            foreach ($x in "decide_${choice}_title", "decide_${choice}_why", "decide_${choice}_revisit") { Out-Line ('           ' + $(if ($x -like '*_revisit') { (T 'day_decision_revisit') + ' ' } else { '' }) + (T $x)) }
            if ($interactive -and -not $doWrite) { $yes = (Read-Host (T 'q_day_rule_write')) -match '^(y|o)' } else { $yes = $doWrite }
            if ($yes) {
                $r = Add-Decision $day $ctx $choice $ownerName
                if (-not $r.ok) { Say 'note' (T 'day_decision_failed' $r.why) }
                else {
                    $changed = $true; $found = Find-Decision $day $ctx
                    if ($r.why) { Say 'note' (T 'day_decision_unsaved' $r.why) } else { Say 'ok' (T 'day_rule_saved') }
                }
            }
        }
    }
    if ($found) {
        Say 'ok' (T 'day_decision_there')
        foreach ($line in ($found.text.Trim() -split "`r?`n" | Where-Object { $_.Trim() })) { Out-Line ('           ' + $line) }
        if (-not $session) {
            Say 'yours' (T 'day_decision_later')
            if ($isPractice) { Out-Line ('           cd ' + (Quote-Arg $practice)) }
            Out-Line '           claude'
            Out-Line ('           ' + (T 'day_decision_ask' $found.id))
        }
        while ($interactive -and -not $session) {
            if ((Read-Host (T 'q_day_wait')).Trim() -like 's*') { break }
            $session = Get-SessionSince $day $ctx $found.file
            if (-not $session) { Say 'open' (T 'day_decision_no_session') }
        }
        if ($session) { Say 'ok' (T 'day_decision_session' $session) }
        Say 'note' (T 'day_decision_how')
    }
    $steps += [ordered]@{ key = 'decision'; state = $(if ($session) { 'done' } else { 'open' }); id = $(if ($found) { $found.id } else { '' }); session = $session }

    Out-Line ''
    $left = @($steps | Where-Object { $_.state -ne 'done' }).Count
    if ($left) {
        $again = '-FirstDay'
        if ($BrainDir) { $again += ' -BrainDir ' + (Quote-Arg $BrainDir) }
        if ($PracticeDir) { $again += ' -PracticeDir ' + (Quote-Arg $PracticeDir) }
        Out-Line (T 'day_end_open' $left (Get-ManagerCommand $again))
    } else {
        Out-Line (T 'day_end')
        Say 'next' (T 'day_next_look' (Format-Command @(P $day 'look')))
        Say 'next' (T 'day_next_copy' $root)
        if ($isPractice) { Say 'next' (T 'day_next_practice' ((@($practice, (Get-Other $practice)) | Where-Object { Test-Practice $_ }) -join ', ')) }
    }
    if (-not $interactive -and -not $doWrite -and ($newRule -or $Decision -or ($have -and -not $isPractice))) { Out-Line (T 'keep_only') }
    Write-Report ([ordered]@{ mode = $(if ($changed) { 'apply' } else { 'plan' }); ok = $true; brain = $root; first_day = $steps })
}

# ---------------------------------------------------------------- main

$exitCode = 0
try {
    $modes = @(@('Status', 'Guide', 'Invite', 'Later', 'FirstDay', 'Infos', 'LeaveProfile', 'ReturnProfile') | Where-Object { $given.ContainsKey($_) })
    if ($modes.Count -gt 1) { Stop-Refused (T 'refuse_modes' (($modes | ForEach-Object { '-' + $_ }) -join ', ')) }
    $strayInfos = @($infoNames + 'Erase' | Where-Object { $given.ContainsKey($_) })
    if ($strayInfos.Count -and -not $Infos) { Stop-Refused (T 'refuse_infos_alone' ('-' + $strayInfos[0])) }
    foreach ($k in 'Rule', 'PracticeDir', 'Compare', 'Decision') { if ($given.ContainsKey($k) -and -not $FirstDay) { Stop-Refused (T 'refuse_first_day_alone' "-$k") } }
    $cataloguePath = if ($Catalogue) { $Catalogue } else { Join-Path $here 'catalogue.json' }
    $cat = Read-Catalogue $cataloguePath
    # PowerShell 7 reads an ISO time in JSON as a date, Windows PowerShell as a string: both shown as yyyy-MM-dd
    $at = P (P $cat 'generated') 'at' ''
    $generated = if ($at -is [datetime]) { $at.ToUniversalTime().ToString('yyyy-MM-dd', $inv) } else { [string]$at }
    if ($generated.Length -ge 10) { $generated = $generated.Substring(0, 10) }
    Out-Line (T 'banner' $ManagerVersion (P $cat 'name' '?') (P $cat 'schema') $generated)
    Out-Line ''
    $parts = @(P $cat 'bricks' @())
    $With = @($With | Where-Object { $_ } | ForEach-Object { $_.Split(',') } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $Without = @($Without | Where-Object { $_ } | ForEach-Object { $_.Split(',') } | ForEach-Object { $_.Trim() } | Where-Object { $_ })

    if ($Status) {
        # The settings moment: read only.
        $profiles = @(Read-Profiles)
        $state = @($profiles | Where-Object { $_.main } | ForEach-Object { $_.state }) | Select-Object -First 1
        $rows = @(); $seen = $null
        foreach ($part in $parts) {
            $id = [string](P $part 'id'); $st = [string](P $part 'state')
            $ctx = Get-PartContext $cat $part 'default' ''
            $installed = if ($ctx) { Get-Installed $ctx } else { $null }
            $mine = Get-Record $profiles $id
            $what = if ($installed) { (T 'installed' $installed) + $(if ($mine) { ' (Manager)' } else { '' }) } else { [string](P (Get-Labels $part) 'now' '') }
            Say 'part' ([string]::Format($inv, '{0,-7}{1,-13}{2}', $id, $st, $what))
            $row = [ordered]@{ id = $id; state = $st; installed = $installed; by_manager = [bool]$mine; commands = $null; uninstall_leaves = @(); rollback_guide = $null; claude_code_linked = $null }
            if ($installed -and $ctx) {
                $cmds = P $ctx.dist 'commands'
                $named = [string]$ctx.vars.version
                if ($named -and $installed -ne $named) { Say 'update' (T $(if (Test-Newer $installed $named) { 'status_newer' } else { 'status_other' }) $named) }
                $row.commands = $cmds
                if ($cmds) { foreach ($c in $cmds.PSObject.Properties) { Say 'command' ([string]::Format($inv, '{0,-11}{1,-18}# {2}', $c.Name, (Format-Command @($c.Value)), (T 'status_cmd'))) } }
                # what the part's own uninstall leaves: the clone this Manager made, which the part does not know of
                $clone = [string](P $mine 'dir' $ctx.vars.dir)
                if (Test-Path -LiteralPath (Join-Path $clone '.git')) { $row.uninstall_leaves = @($clone); Say 'leaves' (T 'uninstall_leaves' $clone) }
                $back = P (P $ctx.dist 'guides') 'rollback'
                if ($back) { $row.rollback_guide = $back; Say 'back' (T 'rollback_guide' $back) }
                $connect = P $ctx.first 'connect'
                if ($connect) {
                    if (-not $seen) { $seen = if ($Facts) { Read-Facts $Facts } else { $c = Get-ClaudeCode; @{ claude_code = $c.here; claude_plugins = $c.plugins } } }
                    $row.claude_code_linked = [bool](Test-Linked $connect $seen)
                    if ($row.claude_code_linked) { Say 'link' (T 'linked') }
                    elseif (-not (Test-Path -LiteralPath (Join-Path $ctx.vars.target 'config.json'))) { Say 'link' (T 'link_no_brain' $ctx.vars.target) }
                    else { foreach ($s in @(Get-ConnectSteps $id $ctx $seen)) { Say 'link' ($s.text + $(if ($s.argv) { ' : ' + (Format-Command $s.argv) } else { '' })) } }
                }
            }
            if ($ctx -and -not $installed) {
                $rest = @(Get-Unfinished $ctx)
                if ($rest.Count) { $row.unfinished = Get-RemoveLine $rest; Say 'todo' (T 'unfinished' ([string](P (Get-Labels $part) 'name'))); Out-Line ('           ' + $row.unfinished) }
            }
            $rows += $row
        }
        if (-not $profiles.Count) { Out-Line ''; Out-Line (T 'status_none') }
        Out-Line ''
        $card = Write-Machine $cat $profiles
        Out-Line ''
        Say 'more' (T 'status_more')
        if ($Json) { [Console]::Out.WriteLine((([ordered]@{ schema = 'sigma.manager.report/v1'; manager = $ManagerVersion; mode = 'status'; ok = $true; parts = $rows; machine = $card; state = $state }) | ConvertTo-Json -Depth 8 -Compress)) }
    } elseif ($Guide) {
        Invoke-Guide $cat $Guide
    } elseif ($Invite) {
        Invoke-Invite $cat
    } elseif ($Later) {
        Invoke-Later $cat
    } elseif ($FirstDay) {
        Invoke-FirstDay $cat (Test-Interactive)
    } elseif ($Infos) {
        [void](Invoke-Infos $cat (Test-Interactive))
    } elseif ($LeaveProfile -or $ReturnProfile) {
        Invoke-Move $cat
    } elseif ($given.ContainsKey('Label')) {
        Invoke-Rename $cat
    } else {
        $asked = $false
        $profiles = @(Read-Profiles)
        $wanted = $null; if ($ProfileName) { $wanted = Find-Profile $cat $profiles $ProfileName }
        $join = $null
        if ($given.ContainsKey('Code')) {
            foreach ($k in 'Preset', 'Agents', 'Machines', 'With', 'Without', 'Tier') { if ($given.ContainsKey($k)) { Stop-Refused (T 'refuse_code_and' "-$k") } }
            $join = Read-Code $cat $Code
            if (-not $join.ok) { Stop-Refused (T "code_$($join.why)" $join.data) }
        }
        # a profile named with no answers is run again with the setup it already has
        $setup = if ($join) { $join.setup } elseif ($wanted -and -not $Preset) { $wanted.setup } else { $null }
        if ($setup) {
            $Preset = $setup.preset; $Agents = $setup.agents; $Machines = $setup.machines
            $With = @($setup.with); $Without = @($setup.without); if ($setup.level) { $Tier = $setup.level }
        }
        $level = $Tier
        $publicPresets = Get-PublicPresets $cat
        if (-not $Preset) {
            if (-not (Test-Interactive)) { Stop-Refused (T 'refuse_ask' (($publicPresets | ForEach-Object { P $_ 'id' }) -join ', ')) }
            $asked = $true
            $i = Read-Choice (T 'q_preset') @($publicPresets | ForEach-Object { [string](P (Get-Labels $_) 'name') + ' - ' + [string](P (Get-Labels $_) 'description') })
            $Preset = [string](P $publicPresets[$i] 'id')
            if (-not $Agents) { $Agents = @('cloud', 'local', 'none')[(Read-Choice (T 'q_agents') @((T 'a_cloud'), (T 'a_local'), (T 'a_none')))] }
            if (-not $Machines) { $Machines = @('one', 'some', 'server')[(Read-Choice (T 'q_machines') @((T 'm_one'), (T 'm_some'), (T 'm_server')))] }
        }
        if (-not $Agents) { $Agents = 'cloud' }
        if (-not $Machines) { $Machines = 'one' }
        $sum = Resolve-Sum $cat $Preset $Agents $Machines $With $Without
        $setup = New-Setup $Preset $Agents $Machines $With $Without $level
        $target = Select-Target $cat $profiles $wanted $setup ([bool]$join)
        $others = @($profiles | Where-Object { -not $_.left -and $_.id -ne $target.id })
        # ($probe, not $facts: a variable's name ignores case, and -Facts is a string parameter)
        $probe = if ($Facts) { Read-Facts $Facts } else { Get-Probe }
        if (-not $Tier) { $Tier = if ($probe['display'] -eq $false) { 'lite' } else { 'default' } }
        if ($asked -and -not $Owner -and ($sum.terms -contains 'brain')) { Out-Line ''; $Owner = (Read-Host (T 'q_owner')).Trim() }

        if ($asked) { Out-Line '' }
        Say 'who' ("$Preset (" + [string](P (Get-Labels $sum.shown) 'name') + "); agents: $Agents; machines: $Machines")
        Say 'sum' $(if ($sum.terms.Count) { $sum.terms -join ' + ' } else { T 'sum_empty' })
        Say 'machine' (Format-Machine $probe)
        if ($join) { Say 'code' (T 'code_read' (Get-Code $cat $setup)) }
        if ($target.change -and ($profiles.Count -or $target.label)) { Say 'profile' (T "profile_$($target.change)" (Get-ProfileName $cat $target)) }
        if ($others.Count) {
            $before = @(Get-Union $cat $others)
            Say 'all' (T 'union_after' ((@(Get-Union $cat ($others + $target))) -join ' + '))
            $twice = @($sum.terms | Where-Object { $before -contains $_ })
            if ($twice.Count) { Say 'all' (T 'union_shared' ($twice -join ' + ') ((@($others | Where-Object { @(@($_.terms) | Where-Object { $twice -contains $_ }).Count } | ForEach-Object { Get-ProfileName $cat $_ })) -join ', ')) }
        }

        $allSteps = New-Object 'System.Collections.Generic.List[object]'
        $partRows = @(); $plans = [ordered]@{}     # ordered: the parts are recorded in the order their steps ran
        foreach ($part in $parts) {
            $id = [string](P $part 'id'); $st = [string](P $part 'state')
            if ($st -eq 'private') { continue }
            $in = $sum.terms -contains $id
            $row = [ordered]@{ id = $id; state = $st; in_sum = $in; action = 'none'; version = $null }
            if (-not $in) { Say 'part' ([string]::Format($inv, '{0,-7}{1,-13}{2,-9}{3}', $id, $st, '-', (T 'not_in_sum'))) }
            elseif ($st -eq 'available') {
                $plan = Get-PartPlan $cat $part $probe $Tier $Owner $sum.team ([bool]$join)
                $plans[$id] = $plan
                $row.action = $plan.action; $row.version = if ($plan.ctx) { [string]$plan.ctx.vars.version } else { $null }
                foreach ($s in $plan.steps) { $allSteps.Add($s) }
                Say 'part' ([string]::Format($inv, '{0,-7}{1,-13}{2,-9}{3} {4} ({5})', $id, $st, $plan.action, [string](P (Get-Labels $part) 'name'), $row.version, (T 'level' $Tier)))
            } else {
                $row.action = 'later'
                Say 'part' ([string]::Format($inv, '{0,-7}{1,-13}{2,-9}{3}', $id, $st, 'later', [string](P (Get-Labels $part) 'now')))
            }
            $partRows += $row
        }
        Out-Line ''
        $n = 0
        foreach ($s in $allSteps) { $n++; $s.n = $n }
        $toRun = @($allSteps | Where-Object { $_.act -ne 'info' -and $_.act -ne 'yours' })
        foreach ($k in $sum.notes) { Say 'note' (T $k) }

        $doApply = [bool]$Apply
        if (-not $doApply -or $toRun.Count -eq 0) {
            foreach ($s in $allSteps) {
                $cmd = if ($s.argv) { Format-Command $s.argv } elseif ($s.extra -and $s.extra.show) { $s.extra.show } else { '' }
                Say 'plan' ([string]::Format($inv, '{0,-4}{1,-9}{2}', "$($s.n).", $s.kind, $s.text))
                if ($cmd) { Out-Line ('                      ' + $cmd) }
            }
            if ($allSteps.Count) { Out-Line '' }
            if ($toRun.Count -eq 0) {
                Out-Line (T 'nothing_today')
                if ($target.change -and -not $doApply) {
                    if ($asked) { $doApply = (Read-Host (T 'q_keep')) -match '^(y|o)' }
                    if (-not $doApply) { Out-Line (T 'keep_only') }
                }
            }
            elseif ($asked) { $answer = Read-Host (T 'q_apply'); if ($answer -match '^(y|o)') { $doApply = $true } else { Out-Line (T 'plan_only') } }
            else { Out-Line (T 'plan_only') }
        }

        $report = [ordered]@{ schema = 'sigma.manager.report/v1'; manager = $ManagerVersion; mode = $(if ($doApply) { 'apply' } else { 'plan' }); ok = $true
            who = [ordered]@{ preset = $Preset; shown = [string](P $sum.shown 'id'); agents = $Agents; machines = $Machines; tier = $Tier; team = $sum.team }
            sum = @($sum.terms); notes = @($sum.notes); machine = $probe; parts = $partRows; steps = @()
            profile = $(Get-ProfileRow $cat $target); code = (Get-Code $cat $setup); machine_sum = @(Get-Union $cat ($others + $target)) }
        $stepRows = @(); $saved = $false
        if ($doApply -and $toRun.Count -gt 0) {
            $started = Now
            $failed = $null
            foreach ($s in $allSteps) {
                $cmd = if ($s.argv) { Format-Command $s.argv } elseif ($s.extra -and $s.extra.show) { $s.extra.show } else { '' }
                Say 'apply' ([string]::Format($inv, '{0,-4}{1,-9}{2}', "$($s.n).", $s.kind, $s.text))
                if ($cmd) { Out-Line ('                      ' + $cmd) }
                $r = Invoke-Step $s $probe
                $stepRows += [ordered]@{ n = $s.n; part = $s.part; kind = $s.kind; act = $s.act; name = $s.text; ok = [bool]$r.ok; rc = $r.rc; why = [string]$r.why; cause = [string]$r.cause }
                if ($s.act -eq 'yours') { $stepRows[-1].command = $cmd }
                if (-not $r.ok) { $failed = @{ step = $s; result = $r }; break }
            }
            # What is recorded is what ran: a part none of whose steps ran is neither logged nor recorded; a part is
            # recorded as installed when its own verify step answered, whatever came after it (its first run).
            $partsDone = [ordered]@{}
            foreach ($id in $plans.Keys) {
                $plan = $plans[$id]
                $ran = @($stepRows | Where-Object { $_.part -eq $id })
                if ($plan.action -eq 'none' -or $ran.Count -eq 0) { continue }
                $bad = [bool]($failed -and $failed.step.part -eq $id)
                $entry = [ordered]@{ schema = 'sigma.manager.log/v1'; at = $started; finished = (Now); manager = $ManagerVersion; verb = 'install'; mode = 'apply'; part = $id; profile = $target.id
                    from = $plan.installed; to = [string]$plan.ctx.vars.version; ok = (-not $bad); steps = $ran }
                Add-Log $entry
                $verified = @($ran | Where-Object { $_.kind -eq 'verify' -and $_.ok -and $_.act -eq 'verify' }).Count -gt 0
                if ($plan.action -eq 'install' -and $verified) {
                    $partsDone[$id] = [ordered]@{ version = [string]$plan.ctx.vars.version; ref = $plan.ctx.ref; installed_at = (Now); tier = $Tier; dir = [string]$plan.ctx.vars.dir }
                }
            }
            if ($partsDone.Count -gt 0 -or -not $failed) { Save-Profile $target $setup $partsDone; $saved = $true }
            Out-Line ''
            if ($failed) {
                $report.ok = $false
                if ($failed.result.refused) { $exitCode = 2; Out-Line (T 'stopped' $failed.step.n $failed.result.why); if ($failed.step.extra -and $failed.step.extra.show) { Out-Line ('  ' + $failed.step.extra.show) } }
                else { $exitCode = 1; Write-Failure $failed }
            } else {
                $did = @($partRows | Where-Object { $_.action -eq 'install' -or $_.action -eq 'first_run' } | ForEach-Object { "$($_.id) $($_.version)" })
                Out-Line (T 'done' ($did -join ', '))
                foreach ($s in @($allSteps | Where-Object { $_.act -eq 'yours' })) {
                    if ($s.extra -and ($s.extra.link -or $s.extra.sheet)) { Say 'yours' ($s.text + ' : ' + (Format-Command $s.argv)) }
                    else { Say 'yours' (T 'new_window' (Format-Command $s.argv)) }
                }
                if (@($allSteps | Where-Object { $_.extra -and $_.extra.link }).Count) { Say 'note' (T 'link_after') }
                if ($join) {
                    $mine = @($allSteps | Where-Object { $_.act -eq 'yours' }).Count
                    if ($mine) { Say 'count' (T 'join_count' $toRun.Count $mine) }
                }
            }
        } elseif ($doApply -and $target.change) {
            Save-Profile $target $setup ([ordered]@{}); $saved = $true
            Add-Log ([ordered]@{ schema = 'sigma.manager.log/v1'; at = (Now); finished = (Now); manager = $ManagerVersion; verb = 'profile'; mode = 'apply'; part = $null; profile = $target.id; change = $target.change; ok = $true; steps = @() })
            Out-Line (T 'kept')
        }
        if ($saved -and $exitCode -eq 0) {
            Out-Line ''
            $report.profile = Get-ProfileRow $cat $target
            [void](Write-Machine $cat @(Read-Profiles))
            if (-not (Test-Path -LiteralPath (Join-Path $sigmaHome 'infos.json'))) {
                Out-Line ''
                if ($asked) { if ((Read-Host (T 'q_infos')) -match '^(y|o)') { [void](Invoke-Infos $cat $true) } else { Out-Line (T 'infos_offer') } }
                else { Say 'option' (T 'infos_offer') }
            }
            # the first day follows an install that left a brain of the person's own
            $own = @($plans.Values | Where-Object { $_.ctx -and (P $_.ctx.first 'first_day') -and (Test-Path -LiteralPath (Join-Path $_.ctx.vars.target 'config.json')) })
            if ($own.Count) {
                if ($asked -and (Read-Host (T 'q_first_day')) -match '^(y|o)') { $Apply = $false; Invoke-FirstDay $cat $true }
                else { Say 'next' (T 'day_offer' (Get-ManagerCommand $(if ($BrainDir) { '-FirstDay -BrainDir ' + (Quote-Arg $BrainDir) } else { '-FirstDay' }))) }
            }
        }
        if (-not $stepRows.Count) { $stepRows = @($allSteps | ForEach-Object { [ordered]@{ n = $_.n; part = $_.part; kind = $_.kind; name = $_.text; command = $(if ($_.argv) { Format-Command $_.argv } elseif ($_.extra -and $_.extra.show) { $_.extra.show } else { '' }) } }) }
        $report.steps = $stepRows
        if ($Json) { [Console]::Out.WriteLine(($report | ConvertTo-Json -Depth 8 -Compress)) }
    }
} finally {
    [Console]::OutputEncoding = $oldEncoding
}
exit $exitCode
