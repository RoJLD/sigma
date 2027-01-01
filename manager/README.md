# The Sigma Manager

« The Manager » (French: « le Gestionnaire ») is a working name. It is Sigma's entry point: a small standalone
program that asks who you are, looks at the machine, prints a plan, then installs the parts you chose. Afterwards the
same program is the Settings.

| File | What it is |
|---|---|
| `manager.ps1` | the Manager: one PowerShell script, ASCII only, for Windows PowerShell 5.1 and PowerShell 7 |
| `manager.sh` | Linux: a POSIX bootstrap that brings PowerShell into your home when the machine has none, then runs `manager.ps1` |
| `manager.texts.json` | its French and English texts |
| `catalogue.json` | Sigma's public catalogue v0 (`catalogue/v1`): the parts and their states, the engine's modules, the installer of each available part, the five public presets. Generated, never edited |
| `catalogue/parts.json`, `catalogue/produce.py` | the catalogue's typed source and its producer |
| `proof/from-nothing.sh` | the proof on a bare Linux machine, rerunnable |
| `proof/windows-new-account.ps1` | the proof on a real Windows, in a new local account of the machine |
| `proof/lifecycle.sh`, `proof/lifecycle.ps1` | the proof after the install: update, uninstall, install again, purge, and what goes wrong on the way |

## What the first slice does

One part can be installed today, the Brain. The Manager installs it by the Brain's own installer and holds no copy
of it. Update, verify and uninstall are the part's own commands: `-Status` prints them and runs none, until the
shared lifecycle contract exists.

Two words are kept apart in its texts. A preset is where you start (« point de départ »): each part can be added or
removed afterwards. The Brain's Lite, Default and Recommended are its level (« niveau »; the engine's own word is its
profile, and `-Tier` keeps its name), so that « profil » means one thing only: a hat of a person (« Several profiles »).

A run without `-Apply` is a plan: it changes nothing and writes nothing.

```powershell
# Windows
powershell -NoProfile -ExecutionPolicy Bypass -File manager.ps1                                  # the questions, then the plan
powershell -NoProfile -ExecutionPolicy Bypass -File manager.ps1 -Preset agent-pilot              # a plan
powershell -NoProfile -ExecutionPolicy Bypass -File manager.ps1 -Preset agent-pilot -Apply       # run it
powershell -NoProfile -ExecutionPolicy Bypass -File manager.ps1 -Status                          # the settings moment
```

```bash
# Linux
sh manager.sh -Preset agent-pilot                 # the plan (with no PowerShell yet: how it arrives)
sh manager.sh --bootstrap -Preset agent-pilot     # fetch PowerShell alone, then the Manager's plan
sh manager.sh -Preset agent-pilot -Apply          # run it
sh manager.sh -Invite                             # the setup code for another machine
sh manager.sh -Code XXXX-XX                       # on that machine: its own plan
```

| Parameter | Meaning |
|---|---|
| `-Preset ID` | who you are, a starting point: `home-desk`, `agent-pilot`, `workshop`, `homelab`, `small-team` |
| `-Agents cloud\|local\|none` | do you pilot AI agents (default `cloud`). With `none` the Brain is not in the sum and none of it is downloaded |
| `-Machines one\|some\|server` | on how many machines (default `one`); several add the mesh, shown as planned |
| `-With PART`, `-Without PART` | adjust the sum, part by part |
| `-Tier default\|lite` | the Brain's starting level (the engine calls it its profile); `lite` by default on a machine with no screen |
| `-Owner NAME` | also create your own brain (the Brain's first run); without it that step is printed for you |
| `-BrainDir DIR`, `-EngineDir DIR` | where your brain and the part's clone go (default: `my-brain` and `brain` in your home) |
| `-Apply` | run the plan |
| `-Status` | this machine's card, then each part, its state, what is installed, the part's own commands |
| `-Guide update\|uninstall` | the gestures to update or uninstall the Brain, in order, with the existing commands; none is run |
| `-Invite` | the setup code of a profile, and what to do with it on another machine; with `-ProfileName` when there are several |
| `-Code CODE` | the setup another machine's code carries, instead of the questions |
| `-ProfileName ID\|LABEL\|new` | which profile the run is about; `new` adds one |
| `-Label TEXT` | a profile's name for your own eyes, never in a code |
| `-LeaveProfile ID\|LABEL`, `-ReturnProfile ID\|LABEL` | take a profile out of this machine's sum, or bring it back; nothing is uninstalled or deleted |
| `-FirstDay` | the guided first day, after the install (below); `-Rule TEXT` is your rule in place of the question, `-PracticeDir DIR` where the practice project goes, `-Compare` adds the project without the Brain, `-Decision file\|sqlite` takes the decision; with `-Apply` nothing is asked |
| `-Later` | what is asked later (keys, a recovery key, a channel, accounts, a passphrase), who keeps each and its command |
| `-Infos` | the optional step « Mes infos »; alone it asks, and with `-InfoName`, `-InfoMail`, `-InfoPhone`, `-Channel none\|ntfy\|telegram\|mail`, `-NotifyFor alerts\|all` it plans; `-Erase` removes the file |
| `-Json` | one JSON document (`sigma.manager.report/v1`) instead of the lines: what an agent reads |
| `-Catalogue FILE` | another catalogue than the file beside the script |
| `-Lang fr\|en` | the language (default: the system's) |
| `-Facts FILE` | the machine's facts from a file instead of the probe: a plan for another machine, and the tests |

Exit code: 0 done or nothing to do, 1 a step failed, 2 refused (an unknown preset, a prerequisite that is yours to
install, a later catalogue, a folder that is no clone of the part).

### The apply, step by step

1. **Prerequisites** the probe found missing (Git, Python 3.10 or later). Windows: one `winget install` line each,
   named in the plan and run on the console itself, since winget asks its own questions and Windows may ask for
   your consent; with `-Json`, where nobody can answer them, the line is yours and the apply stops before it.
   Linux: the system's one package line, printed for you; the Manager runs it itself only when it already runs as
   root. It never calls `sudo`. With no package manager the step is yours and the apply stops before it (exit 2).
2. **The part at its signed release**: `git clone`, then the tag the catalogue names. The release's signature is
   checked by the part's own installer when a releaser key is known; a first install has none and says so.
3. **The part's installer**: its plan, shown as it prints it, then its apply, with the starting level. It runs
   from the folder the catalogue names inside the clone, never from the folder you are in: an installer may read
   the folder it is started in.
4. **The clone back on its default branch**, as the part's guide asks.
5. **A check**: the installed command answers the catalogue's version.
6. **Your own brain**, with `-Owner`: the part's first run (its plan, then its apply), the first commit when git has
   an identity, then the part's own check. Without `-Owner` the command is printed for you.
7. **Claude Code linked to it**: your gesture, two commands shown in the plan and again at the end
   (`claude plugin marketplace add <your brain>`, then `claude plugin install brain-core@brain`). Without them the
   Brain is installed and no session gets your rules. The Manager runs neither: they change Claude Code's settings. It
   says when they are done already, or when Claude Code is not on the machine (read with `claude plugin list`).

A second apply finds the part answering its version and does nothing. What is recorded is what ran: a part is
recorded as installed once its own command answered the expected version, even when its first run fails afterwards
(the apply then fails, and its log line says so); a part none of whose steps ran is neither logged nor recorded.

### The first day

`-FirstDay` follows the install, in the terminal; the Manager offers it at the end of an apply that created your brain.
Five steps, each read again from what is there: nothing of the day is stored, and the same command picks up where you
are.

1. **Your agent linked to your brain.** The two commands of the install's step 7, still yours to type; it looks again
   when you say it is done.
2. **Your first rule.** One of two proposed, or your own sentence. It shows the line and the file, writes on your yes
   (one bullet under « Ma façon de travailler », or « How I work », in the rules file your brain's `config.json`
   names) and commits that file alone in your brain. When the file already had changes of yours, it commits nothing
   and says so.
3. **Your rule applied**, three facts kept apart: what every new session gets (the Brain's own hook is run and its
   answer read back); that a session of your agent got it (the mark that hook leaves for each session, later than the
   rules file); what the agent then did in a small practice project (its last commit message, or the files and import
   lines it added). The Manager shows; whether the rule was followed is yours to judge.
   Then, if you like, **the same request without the Brain**, in a twin of the practice project (`-sans-cerveau`,
   `-without-brain`): you start that one session with `claude --settings .git/without-brain.json`, which turns the
   Brain's plugin off for it alone, and the two results are shown side by side. It costs a second session. Your own
   `~/.claude/CLAUDE.md`, if you have one, applies to both. With a rule of your own there is nothing to compare.
4. **A gesture refused.** The Brain's guard is asked about `gh repo create <project> --public`; the command is never
   run. The guard gets an empty home for that question, so your Brain's ledger holds no refusal of an agent's.

5. **A decision found again.** Where the practice project keeps its tasks, one of two answers: the Brain's own
   `brain adr new` writes it with its reason, `brain sync` redoes the views, and one commit saves them when nothing of
   yours was waiting. The next day, or at once, a new session is asked what you decided and why. The Manager shows the
   decision and that a session opened since, not what the agent answered. A decision is not recited to every session:
   the request names the command that reads it.

The practice project is a folder of your home (`carnet`, or `notebook` in English), made on your yes, with one commit
and the mark `sigma.practice` in its own git configuration. A folder that is not the Manager's is never written in. The
Manager deletes none.

What the mock-up « Premier jour avec le Cerveau » shows and this does not, a choice of 2026-12-27: the refused command
put in your queue, and the closing board (`brain tui` shows it). The mock-up is a window; this is the terminal. Its
example answers of an agent are invented; here they are your agent's.

### When a step fails

The Manager says which failure it is, in plain words, then the last lines of the program that failed, then what to do.
The step's line in the log and in `-Json` carries it as `cause`:

| `cause` | What happened |
|---|---|
| `network`, `certificate` | the download was cut off or the site not reached; its certificate was refused |
| `disk`, `in_use` | no space left; a file held by another program, or not yours to write |
| `hashes` | a file received differs from its expected hash, and was refused |
| `release_missing` | the clone does not hold the release the catalogue names |
| `consent`, `policy`, `reboot`, `new_window`, `winget` | what winget's exit code says: a consent not given, an organization's rule, a restart needed, installed but not seen by this window, or another code, shown |
| `installer`, `first_run`, `after` | the installer, the brain's creation, or a command after it stopped for another reason: its last lines are shown |
| `not_found`, `no_answer`, `version` | the installed command is missing, does not start, or answers another version (both versions and its path are said) |

The words are matched in git's and pip's own messages, and winget's exit codes are its documented ones: a failure none
of them names keeps the program's own lines.

### Another machine, by a setup code

`-Invite` prints a code of six characters (`XXXX-XX`). It carries the choices only: the preset, the two answers, the
parts added or removed, the level. It holds no secret, no name and no machine, so it may be written on paper or sent.
The other machine probes itself, shows its own plan and waits for `-Apply`; the plan then counts the steps the Manager
does and the gestures that are yours (your hosting account, your brain's clone, this machine's key and its approval
from the first machine). Read on a machine that already has a profile, a code proposes a new one.

The code is version 1: 3 bits of version and 17 of choices, times 1021 plus a check modulo 1021, in Crockford's
alphabet (`O` reads as 0, `I` and `L` as 1). One wrong character, or two neighbours swapped, is refused; so are a later
version and a number this catalogue does not know, by name. It reads the `number` of each part and preset in the
catalogue: a number never moves and is never given again.

### Several profiles

A profile is a hat of a person: work, home. Each has its own starting point; the machine installs the sum. Adding one
only adds; leaving one takes three separate gestures: out of the sum (`-LeaveProfile`), then uninstalling what no
profile wants any more (the part's own command, shown), then its things, which the Manager never deletes. A profile is
no protection between people: that is the system's account, and the screen says so.

Limit: two profiles share the same Brain, and the same brain folder unless `-BrainDir` names another.

### « Mes infos », optional

A name, an e-mail, a phone number and one notification channel, each optional, asked only after the rest and never
needed. There is no account: they stay in one file of this machine, shown word for word before it is written. No
password and no token is asked: the channel's secret is given to the Brain, by its own command. Nothing uses the
phone number today. The Manager sends no test message.

### Updating and uninstalling, guided

`-Guide update` and `-Guide uninstall` list the gestures in order, with the commands that exist (`brain update`,
`brain doctor`, `brain uninstall`), what stays on the disk and what cannot be undone. The Manager runs none of them:
running them waits for the shared lifecycle contract, after the engine's 1.0.

### What the settings moment says of leaving

`-Status` prints each part's own commands, then what they do not say: the clone the part was installed from, which its
uninstall leaves on the disk; how to go back to the version before (`brain update --to`, from the Brain 0.14.0 on, else the written procedure);
and whether Claude Code is linked.

### A Brain already here

- **Your brain names its release** (`engine.pin` in its `config.json`): after an uninstall, that release comes back, not
  the catalogue's, and the plan says so.
- **An uninstall not finished** (`brain uninstall` cannot remove the folder it runs from, and prints the line that does):
  the Manager says so, gives the line and stops; it removes nothing. An install cut off, which it never recorded, is run
  again.
- **A Brain newer than the catalogue** is left as it is, and never told to update.
- **git knows nobody on this machine**: with `-Owner`, your brain's folder alone gets the name you gave and
  `brain@localhost`, or neither its first commit nor its updates' could be made. The line to put your own address is
  shown.
- **PowerShell brought by the bootstrap** is named by `-Guide uninstall`, to delete last; its archive goes once unpacked.

### What it writes

Outside what the part's installer writes, and the rule, the decision and the practice projects of the first day, one folder: `.sigma`
in your home (or the folder `SIGMA_HOME` names).

- `state.json` (`sigma.manager.state/v1`): the preset chosen and each part installed through the Manager (version,
  tag, date, level under the key `tier`, the clone's folder); since 0.2.0 also the profile (`id`, a random identifier
  made on the machine, `label`, `added`, `left`), the parts added or removed and the level asked.
- `profiles/<id>/state.json`: the same schema, one per further profile. A state written before 0.2.0 stays where it is
  and becomes the first profile.
- `infos.json` (`sigma.infos/v1`), only if you ask for it: `name`, `mail`, `phone`, `notify`. On Linux it is readable
  by you alone; on Windows it has your home folder's rights.
- `manager.log.jsonl` (`sigma.manager.log/v1`): one line per apply and per part: the verb, `from`, `to`, `ok`, and
  each step with its result; and one per change of a profile (`verb` `profile`, `part` null). It never holds the infos.

A file of a later version is refused by name and left as it is.

On Linux the bootstrap adds PowerShell under `~/.local/share/powershell/` (its archive's sha256 is pinned in
`manager.sh`, the same version and hash as the Brain's own preflight) and a link in `~/.local/bin`. PowerShell's
telemetry and update check are turned off for the run. Nothing is sent anywhere.

## The catalogue

`catalogue.json` is produced, never typed:

```bash
python catalogue/produce.py --registry <the module registry's modules.yaml>   # with the brain command at the pin
python catalogue/produce.py --check                                           # exit 1 when the file is not current
```

The producer makes a neutral brain in a temporary folder and emits the engine's catalogue there: this brain's own
emit carries the registry's module ids, which are never published. It joins `catalogue/parts.json`, checks the typed
states against the registry's realisations (a part marked available must be shipped by a built realisation), and
validates the result with `brain catalogue validate`. The engine's version in the catalogue is the emitting engine's,
and the tag the Manager installs follows from it: after a new pin, run the producer again, then move the note in
`manager.sh` that names the engine by hand (a test checks it) and run the proofs again.

Its added keys, all ignored by a `catalogue/v1` reader: a brick's `state`, `labels`, `platforms`, `distribution`; a
distribution's `brick`, `install` (the hub manifest's shape: `repo`, `plan`, `apply`; plus `ref`, `needs`, `bin`,
`verify`, `pinned`, `program`, `launcher`, `first_run`), `commands` and `guides` (the pages for what no command does); a preset's `audience`, `parts`, `parts_with_agents`, `without_agents`, `team`,
`labels`; the document's `channels` and `rules`. Since 0.2.0: `number` (a part's and a preset's, for the setup code),
a part's `of` (`machine` or `profile`), and the texts of the guides, of the join, of the channels and of what is asked
later.

## Tests and proof

```bash
python -m pytest tests   # from the repository's root; its README says what they need
docker run --rm -v "<this folder>:/m:ro" ubuntu:24.04 sh /m/proof/from-nothing.sh > proof/<day>-ubuntu-24.04.log 2>&1
```

The tests run the Manager under the machine's PowerShell: the sum over the 45 answer combinations against the
catalogue's rule, the plans for a bare Windows, a Linux user and a Linux root, the refusals, the words of the level
and of the starting point, and the applies against a fake part (a local git repository with a tag and a stub
installer): the install, a second apply that changes nothing, the first run, a failed installer, a folder that is no
clone. They also check that every copy of the presets' names and of the engine's version agrees with the catalogue,
and the Windows proof's refusals and its staging. The Linux proof installs the real Brain in a bare container; it
says « go » only when the first apply, the version, the brain's check, a second apply that changes nothing and the
first day (with no agent) all hold. Behind a proxy that signs its own certificates (a cloud session), the container also needs the proxy's address
and certificate, and apt's sources in https; the log of 2026-12-26 was made that way, on the script unchanged.

### The proof on a real Windows

The Brain's installer adds its `bin` folder to the user PATH in the registry, which only a real account shows. So
this proof runs in a new local account of the machine, which holds nothing of its owner's. Creating the account is
the owner's gesture, never a script's.

1. **Stage the Manager**, from your own account (a session may do it):
   `powershell -NoProfile -ExecutionPolicy Bypass -File proof\windows-new-account.ps1 -Stage`. It copies the
   Manager's files into `C:\Users\Public\Documents\sigma-manager-proof\manager`, a folder every account you
   sign in to reads and writes, and prints their sha256, the line of step 3 and the one of the proof after the install.
   Stage again after any change here: a copy made before 2026-12-27 lacks `lifecycle.ps1`.
2. **Create a new local account**: Settings, Accounts, Other users, Add account, then « I don't have this person's
   sign-in information » and « Add a user without a Microsoft account ». Make it a standard account, not an
   administrator: an administrator reads the other accounts' homes, and where the system PATH names a folder in
   its owner's home (a Python installed for one user and added there), it would find that Python, which a stranger
   does not have. Its name is written in the log: choose a neutral one. Its password is yours.
3. **Run the proof in it**: sign in to the new account, wait for the desktop (winget registers at the first
   sign-in: `winget --version` answers once it has), open Windows PowerShell and run the line step 1 printed:
   `powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\Public\Documents\sigma-manager-proof\manager\proof\windows-new-account.ps1"`.
   When the plan installs Python (or Git) with winget, the apply runs in the window itself: answer winget's
   questions (a source's agreement: `Y`), and Windows' consent if it asks. About ten minutes, most of them the
   Brain's dependencies.
4. **Bring the log back**: it is `C:\Users\Public\Documents\sigma-manager-proof\<day>-windows-<version>.log`.
   Sign out; from your own account a session copies it into `proof/`, reads its verdict and records it on the item.
5. **Afterwards**, remove the account if you like (Settings, Accounts, Other users: its home goes with it). A new
   run needs a new account: the script refuses one whose home already holds a brain, a `.sigma` or a clone.

The script says what the machine and the account hold, runs the Manager's plan and apply, reads the PATH again as a
new terminal would and asks the `brain` command found on it for its version, then reads back the Manager's state
and log, the person's own brain and its check, the settings moment, and a second apply. It says « go » and exits 0
only when the apply, the version, the new terminal's `brain`, the brain's check and a second apply that writes no
log line all hold. An apply that runs winget is not captured (a captured run would hide winget's questions): the
Manager's own log, copied into the proof's log, holds each of its steps with its result.

### The proof after the install

`lifecycle.ps1` starts from a Brain the Manager installed and runs the commands `-Status` prints, as a person would. It
removes what it finds, so it refuses any account whose brain is not the proof's own (« Ada Example »).

| Scenario | What it proves |
|---|---|
| `cycle` | the update (its plan, its yes, the pin, a second one), the Manager after it and its two guides, the uninstall and its last lines, the install again on the brain that was kept, the purge, what is left in the home |
| `failures` | an update with no network, one whose download stops, one killed half way; an install killed before and after pip is there; the same command run again |
| `all` | both, one after the other: one Windows account proves everything |

```bash
docker run --rm -v "<this folder>:/m:ro" ubuntu:24.04 sh /m/proof/lifecycle.sh user cycle 0.12.0    # an account with no rights
docker run --rm -v "<this folder>:/m:ro" ubuntu:24.04 sh /m/proof/lifecycle.sh user failures 0.12.0
docker run --rm -v "<this folder>:/m:ro" ubuntu:24.04 sh /m/proof/lifecycle.sh root all 0.12.0
```

The last word is the release to install first: an update needs an older Brain than the latest, which the catalogue names.
Without it, `lifecycle.ps1` goes back to one itself (below), as on Windows.
About a minute each; they can run together. With `claude` on the container's PATH, `cycle` also links Claude Code to the
brain and checks that the uninstall takes the plugin and its marketplace away.

Windows: in the new account of the section above, once its own proof said « go », in a new PowerShell window (`-Stage`
copies this script too):
`powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\Public\Documents\sigma-manager-proof\manager\proof\lifecycle.ps1" -Scenario all -To C:\Users\Public\Documents\sigma-manager-proof`

The update starts from the Brain 0.12.0 (`-From`): when the install put a later one, the script takes it out, sets that
brain aside and installs 0.12.0 with a copy of the catalogue that names it, which the Manager then keeps: a catalogue
behind the engine, as between an engine's release and the Manager's next one.

Each line is `ok`, `FAIL` or `known`: a known defect is one already reported, named in `$known` at the top of the
script. It is still checked, and the run fails once it no longer happens, so that its line is taken out. Known on
2026-12-26, against the Brain 0.12.0 updated to 0.13.1, and seen again on 2026-12-31 with an update to 0.14.0 (the five
defects of the Manager itself are corrected in 0.2.1):

| Name | What happens | Where |
|---|---|---|
| `broken-venv` | an install killed before pip is in the Brain's Python folder fails at every later run, and the Manager says to run it again; removing `~/.brain/venv` by hand repairs it. The proof installs 0.12.0; 0.14.0's own installer rebuilds that folder | the engine's installer |
| `sync-uncommitted` | the update leaves the hooks it rendered uncommitted, and does not say so | the engine |
| `plan-length` | the update's plan prints the whole changelog in between: 1 695 lines from 0.12.0 to 0.14.0 | the engine |

## Not verified, and limits

- The proof after the install has run on Linux only; `lifecycle.ps1` has not run under Windows PowerShell 5.1. Its way
  back to an older release (`-From`), which Windows needs, was run on Linux.
- The winget failures are told apart by its documented codes, checked by a test; none was provoked on a real Windows.
- `winget install` of Git and Python is run only by the Windows proof, in a new account (it changes the machine).
- A real install on Windows is the Windows proof above, the owner's to run; until its log is in `proof/`, the
  Windows applies are proven against the fake part only.
- The bootstrap knows the glibc archives for x64 and arm64; on a musl system (Alpine) or macOS it stops and says so.
- The setup code, the guides and « Mes infos » were run for real on one Linux machine, two scratch homes standing for
  two machines; the gestures that need a second real machine (its key approved by the first) were not run.
- The view « Your machines » shows this machine only: the list of the others belongs to the mesh, not available yet.
- `brain notify setup` prints the line to add to the brain's configuration on a fresh brain; it is no guided wizard.
- The first day ran at the keyboard on Linux with the real Brain and a real start of Claude Code, which got the rule. No
  agent answered there (that machine was not signed in): the commits it looks at were made by hand. Not run on Windows,
  where the hooks need Git's bash.
- No window: the first slice is a terminal script. Signing and a click installer are later decisions.
- The Manager is not fetched from the web: it runs from this folder.
