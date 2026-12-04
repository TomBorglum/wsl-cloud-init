# wsl-cloud-init

A cloud-init–driven way to provision a configured WSL Ubuntu developer environment from a single command.

## Overview

cloud-init builds a fresh WSL Ubuntu instance from a declarative config, with a curated set of
tools, so every instance comes out the same.

Provisioning runs from Windows: a PowerShell script renders a cloud-init template, installs the
distro, and waits for setup to finish. On first boot cloud-init runs a series of scripts that
build the environment and wire Windows tools — VS Code, Git Credential Manager — into the Linux
shell.

## What's installed

Every provisioned instance gets the baseline below. Four additions are opt-in, each behind a
provisioning flag: `-InstallClaudeCode`, `-InstallGitConfig`, `-InstallVsCodeInterop`, and
`-InstallZedInterop`.

### Shell

Zsh is the default shell, set up with **[Oh My Zsh](https://ohmyz.sh)** — autosuggestions plus
the git, docker, z, sudo, and pj plugins — and **[direnv](https://direnv.net)** for
per-directory environment loading.

### Language runtimes

**[fnm](https://github.com/Schniz/fnm)** (Node), **[pixi](https://pixi.sh)** (Python), and
**[SDKMAN](https://sdkman.io)** (JVM) are installed and wired into direnv, so the right versions
activate on entering each project.

### Docker

**[Docker](https://docs.docker.com/engine/)** Engine, the CLI, and the Compose plugin, plus
**[lazydocker](https://github.com/jesseduffield/lazydocker)**, a terminal UI for managing
containers, images, and volumes.

### Git

Opt-in via `-InstallGitConfig`: your Git identity, the credential helper, `gh` auth, and the
Git shell helpers. Both `git` and `gh` authenticate through Windows
**[Git Credential Manager](https://github.com/git-ecosystem/git-credential-manager)**, from the
one `git:https://github.com` credential it stores.

### Claude Code

Opt-in via `-InstallClaudeCode`: the **Claude Code** CLI, wired to the
**[Context7](https://context7.com)** MCP for current library docs.

Settings ship with it, including the `Concise` output style, and so does a writing style
covering every markdown file Claude authors on the instance and every comment it writes in
code: reference prose rather than narrative, no restating what the code or a vendor's
documentation already says, and constraints, paths, flags and error text never dropped for
brevity. It ships as three files:

| File | Loads |
| --- | --- |
| `~/.claude/CLAUDE.md` | Every session. Holds the no-duplication invariant and what brevity never costs |
| `~/.claude/rules/authored-documents.md` | When a markdown file is read, written or edited |
| `~/.claude/rules/code-comments.md` | When a code file its globs match is read, written or edited |

A path-scoped rule file reaches the context window at the point Claude touches a matching file
rather than only at session start, in every project on the instance. Widen
`rules/code-comments.md`'s `paths` to cover a language it does not list.

Two skills come bundled, both invoked explicitly and never on Claude's own initiative:

- **`/bash-install-script`** scaffolds a new `NN-install-*.sh` to this repository's conventions.
- **`/spec`** specifies a new feature through a bounded interview, delegating codebase
  exploration to subagents and reviewing the finished plan against current practice before it
  reaches you for approval, then builds it once you approve. Each phase of the plan records a
  complexity band and the agent that implements it, before approval. A phase that brings new
  functionality is sliced to one working vertical, so each pull request stays inside what a
  reviewer can hold at once. An approved plan is committed to `plans/` in the repository and
  pushed at the start of every phase, so a merged pull request carries the plan that produced it
  and reprovisioning the instance loses no plan.

Four subagent definitions ship alongside them, in `~/.claude/agents/`:

| Agent | Runs on | For |
| --- | --- | --- |
| `Explore` | Haiku 5.5, low effort | Codebase search. Overrides the built-in, which otherwise runs on the main session's model |
| `implement-mechanical` | Haiku 5.5, medium effort | A plan phase whose edits and pattern the plan enumerates |
| `implement-standard` | Sonnet 5.5, high effort | A plan phase adding new logic to one area along an existing pattern |
| `implement-complex` | Opus 5, high effort | A plan phase that cuts across areas, touches a security or permission surface, or needs the plan's own reasoning to finish |

The three `implement-*` agents take one approved plan phase each and run its verification steps.
They leave the branch, the commits and the pull request to the session that delegated to them,
which re-runs the verification and owns the gate. Change a file's `model` and `effort` fields to
move that tier; a subagent with no `model` field of its own runs on Haiku.

A `use sonarqube_mcp` direnv directive comes with it. It gives a project a read-only Sonar
subagent that collects SonarQube Cloud issues on demand, without putting an MCP server in your
main session. See
[the setup below](#optional-the-use-sonarqube_mcp-direnv-directive-private-repos).

### WSL interop

- **`open`** — launches a file or URL with its default Windows app. Always installed.
- **`code`** — opens files and folders in your Windows VS Code. Opt-in via `-InstallVsCodeInterop`.
- **`zed`** — opens files and folders in your Windows Zed. Opt-in via `-InstallZedInterop`, which
  also seeds a default `settings.json`/`keymap.json` into your Windows Zed config.

`code` and `zed` locate the Windows editor via a one-time interop lookup and cache the resolved
path under `~/.cache/wsl-cloud-init/`, so only the first launch pays that cost. The cache
re-resolves automatically if the editor is later moved or reinstalled.

### Shell helpers

`pj` jumps between checkouts under `~/projects`. Always installed.

Opt-in via `-InstallGitConfig`: `clone-repo`, `create-repo`, `create-branch`, `rebase-branch`,
and `prune-branches`.

### Base packages

Installed from the cloud-init package list:

- build-essential
- curl
- gh
- git
- jq
- unzip
- zip
- zsh

## Prerequisites

The baseline needs two things on the Windows side:

- **An up-to-date WSL 2** — run `wsl --update`.
- **Git for Windows** — `provision.ps1` runs local `git` to resolve the commit your checkout
  is on, verify that commit exists on origin, and record it in the instance.

Each opt-in flag needs additional Windows-side setup, described under
[Opt-in features](#opt-in-features).

## Getting started

Both steps run on **Windows**. The baseline path needs no accounts and no secrets.

### 1. Clone this repository

The provisioning script runs from it.

```powershell
git clone https://github.com/TomBorglum/wsl-cloud-init.git
cd wsl-cloud-init
```

### 2. Provision an instance

In **PowerShell**:

```powershell
powershell -ExecutionPolicy Bypass -File .\windows\scripts\provision.ps1 `
  -DistroTemplatePath ubuntu `
  -DistroInstallName Ubuntu-26.04 `
  -InstanceName dev
```

Every parameter is described under [Provisioning parameters](#provisioning-parameters).

The script renders the cloud-init config, installs Ubuntu, waits for cloud-init to finish, then
launches the new instance, signed in as a Linux user derived from your Windows username, with
passwordless sudo and `zsh` as the shell.

To provision a specific released version rather than the latest, use `checkout-ref.ps1`. See
[Released-version parameters](#released-version-parameters).

```powershell
powershell -ExecutionPolicy Bypass -File .\windows\scripts\checkout-ref.ps1 -Ref v1.0.0
```

## Opt-in features

Four flags add tooling on top of the baseline: `-InstallClaudeCode`, `-InstallGitConfig`,
`-InstallVsCodeInterop`, and `-InstallZedInterop`. Each needs Windows-side setup first. Enable
them when provisioning, or add them later to a running instance.

### Windows setup

Do the setup for each flag you intend to use.

#### `-InstallClaudeCode` — a Context7 API key

Store a **[Context7](https://context7.com) API key** as a **generic credential** in Windows
Credential Manager, with username `wsl-cloud-init`.

Using `cmdkey` in PowerShell:

```powershell
cmdkey /generic:wsl-cloud-init:CONTEXT7_API_KEY /user:wsl-cloud-init /pass:<context7-key>
```

Or via the GUI — Control Panel → **Credential Manager** → **Windows Credentials** →
**Add a generic credential**:

| Internet or network address | User name | Password |
| --- | --- | --- |
| `wsl-cloud-init:CONTEXT7_API_KEY` | `wsl-cloud-init` | your Context7 key |

##### Optional: the `use sonarqube_mcp` direnv directive (private repos)

`-InstallClaudeCode` also installs a [direnv](https://direnv.net) directive,
`use sonarqube_mcp`, that gives a project a **read-only Sonar subagent**. Claude spawns it when
it needs data from the [SonarQube Cloud MCP
server](https://github.com/SonarSource/sonarqube-mcp-server), which covers **private** repos
whose SonarCloud dashboards are not publicly reachable, and it hands the issues back for your
main session to reason about and fix.

The MCP server is declared *inside* the subagent rather than registered with the session, so it
costs your main session nothing: only the subagent's one-line description is ever in context,
and the Docker container (pulled once on first use) does not start until the subagent runs. The
subagent is deliberately powerless: the Sonar server's tools are the only ones it has, so it
cannot read your files, run commands or edit anything, and the server runs in read-only mode, so
it cannot change an issue's status either. Reasoning and writes stay in the main session.

Add `use sonarqube_mcp` to a project's `.envrc` (like `use pixi` / `use sdk`) and run
`direnv allow`. On first activation the directive scaffolds a **secret-free**
`.claude/agents/sonarqube.md` that references `${SONARQUBE_TOKEN}` / `${SONARQUBE_ORG}`, not the
values, and on every activation direnv supplies those variables from your Windows Credential
Manager. Because no secret is stored in the project, both `.envrc` and the agent file are safe to
commit and share with your team; each teammate keeps their own credentials (below).

Store two more generic credentials, a [SonarQube Cloud
token](https://docs.sonarsource.com/sonarqube-cloud/managing-your-account/managing-tokens/)
and your organization key:

```powershell
cmdkey /generic:wsl-cloud-init:SONARQUBE_TOKEN /user:wsl-cloud-init /pass:<sonar-token>
cmdkey /generic:wsl-cloud-init:SONARQUBE_ORG   /user:wsl-cloud-init /pass:<sonar-org-key>
```

| Internet or network address | User name | Password |
| --- | --- | --- |
| `wsl-cloud-init:SONARQUBE_TOKEN` | `wsl-cloud-init` | your SonarQube Cloud token |
| `wsl-cloud-init:SONARQUBE_ORG` | `wsl-cloud-init` | your SonarQube Cloud organization key |

The first `claude` session in that project has to trust the folder before the subagent's server
will load.

Two notes for a mixed team. The agent file is portable: nothing in it is specific to a
wsl-cloud-init instance, so any teammate who supplies `SONARQUBE_TOKEN` and `SONARQUBE_ORG`
their own way gets the same subagent from the repo. The `.envrc` line is not portable: direnv's
`use` aborts an `.envrc` when the directive is undefined, so a teammate without this instance's
direnv library gets a hard direnv failure from that line.

#### `-InstallGitConfig` — a Git identity and a GitHub sign-in

Set your Git identity on Windows; provisioning copies it into the new instance.

```powershell
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"
```

Then make sure you are signed in to GitHub on Windows. Both `git` and `gh` reuse the
`git:https://github.com` credential that **Git Credential Manager** stores in Windows Credential
Manager. There is **no separate token to create**: a single `git clone` or `git push` against a
private repo on Windows, or `git-credential-manager github login`, signs you in and creates it.

#### `-InstallVsCodeInterop` — VS Code on your PATH

No secret is needed. Install **VS Code** on Windows and make sure the `code` command is on your
Windows `PATH`.

#### `-InstallZedInterop` — Zed on your PATH

No secret is needed. Install **[Zed](https://zed.dev)** on Windows and make sure the `zed`
command is on your Windows `PATH`.

This installs the `zed` interop wrapper, plus a boot-time cleanup of the state Zed's remote
server leaves behind in the instance (see [Troubleshooting](#troubleshooting)). It does **not**
touch your Windows Zed config.

Seeding a default config is a separate, WSL-only opt-in via `INSTALL_ZED_CONFIG`. There is no
provision-time switch for it; see [Enabling on a running
instance](#enabling-on-a-running-instance). When set alongside `INSTALL_ZED_INTEROP`, it writes a
default `settings.json` and `keymap.json` into your Windows Zed config directory
(`%APPDATA%\Zed`). Any existing file is moved aside to `<name>.bak` first, and the config is
re-asserted on every opt-in, so several WSL instances seeding the config converge on the same one
and the last run wins. Config requires interop, so opting into the config without interop does
nothing.

### Enabling at provision time

Add the flags to the provisioning command:

```powershell
powershell -ExecutionPolicy Bypass -File .\windows\scripts\provision.ps1 `
  -DistroTemplatePath ubuntu `
  -DistroInstallName Ubuntu-26.04 `
  -InstanceName dev `
  -InstallClaudeCode `
  -InstallGitConfig `
  -InstallVsCodeInterop `
  -InstallZedInterop
```

### Enabling on a running instance

Adding a flag to an existing instance needs no re-provision. Re-run the provisioning loop
**inside the WSL instance**, setting only the `INSTALL_*` variable matching the flag you want to
add. The Windows-side setup for that flag must be in place first, because `install.sh` fetches
what it needs from Windows at runtime.

```bash
# Claude Code
sudo INSTALL_CLAUDE_CODE=true bash /opt/wsl-cloud-init/wsl/distros/ubuntu/install.sh

# Git identity, gh auth, and the Git shell helpers
sudo INSTALL_GIT_CONFIG=true bash /opt/wsl-cloud-init/wsl/distros/ubuntu/install.sh

# the `code` VS Code interop wrapper
sudo INSTALL_VS_CODE_INTEROP=true bash /opt/wsl-cloud-init/wsl/distros/ubuntu/install.sh

# the `zed` Zed interop wrapper (only)
sudo INSTALL_ZED_INTEROP=true bash /opt/wsl-cloud-init/wsl/distros/ubuntu/install.sh

# also seed the Windows Zed config (settings.json / keymap.json). WSL-only; requires interop
sudo INSTALL_ZED_INTEROP=true INSTALL_ZED_CONFIG=true \
  bash /opt/wsl-cloud-init/wsl/distros/ubuntu/install.sh
```

## Usage

### direnv

fnm, pixi, and SDKMAN are not on your global `PATH`. Each project activates the versions it needs
through direnv, already hooked into your shell. Add an `.envrc` to the project root with the
directives you need:

```bash
# .envrc
use fnm node 22.14.0       # Node via fnm
use pixi 0.81.0            # pixi environment from pixi.toml (minimal one created if missing)
use pixi 0.81.0 python     # ...or scaffold pixi.toml from the "python" project template
use sdk java 21.0.2-tem    # JVM SDK via SDKMAN
```

then approve it with `direnv allow`. direnv activates these on entry, removes them on exit, and
installs the requested versions on first use. Versions must be fully qualified: an exact release
such as `22.14.0` or `21.0.2-tem`, not a partial like `22` or `lts`.

`use pixi` also installs **pixi itself** at the version you pin, so the first `direnv allow` in a
pixi project pauses while it downloads, and direnv notes that it is taking a while. Each version
lands in its own directory under `~/.pixi/versions/`, the way SDKMAN and fnm keep theirs, and
`~/.pixi/bin/pixi` is a symlink to the one the current project pins. Nothing is uninstalled,
so switching back to a version already present needs no network. Reclaim one with
`rm -rf ~/.pixi/versions/<version>` and it is re-downloaded the next time a project asks for it.

The version lives in the `.envrc` and nowhere else, so that is where you change it; editing it
re-triggers the directive on the next prompt. `pixi self-update` is therefore not the way to move
a project to a new pixi: it rewrites the binary in place, and the next `direnv allow` puts the
pinned version back. A project that also wants the pin enforced outside direnv — a bare
`pixi install`, or CI without this directive — can declare
[`requires-pixi`](https://pixi.prefix.dev/latest/reference/pixi_manifest/) in its own
`pixi.toml`; nothing here writes it for you. zsh completions are generated from whichever version
was activated most recently, because they are loaded once per shell.

The same directives are available on a GitHub Actions runner through
[`TomBorglum/actions/setup-direnv`](https://github.com/TomBorglum/actions/tree/main/setup-direnv),
so a committed `.envrc` can drive CI as well as your shell.

#### pixi environment activation

`use pixi` activates the environment, as `pixi run` and `pixi shell` do. `CONDA_PREFIX`,
`CONDA_DEFAULT_ENV`, the `PIXI_*` block and the exports of the installed packages' own activation
scripts are present in the shell, so the same environment is reached either way.

Activation executes the installed packages' activation scripts and the manifest's `[activation]`
section, so `pixi.toml` and `pixi.lock` are authorised like the `.envrc`. A change to either,
from `pixi add` or from a `git pull` or branch switch, blocks the next load:

```
direnv: pixi.lock requires approval. Run 'direnv allow' to approve.
```

`direnv allow` clears it. Approval tracks file contents, so `touch` alone changes nothing. A new
project takes three approvals: the `.envrc`, the scaffolded `pixi.toml`, then the `pixi.lock` the
first `pixi install` solves.

A manifest whose `[activation]` section runs a script from the repository lists that script in the
project's own `.envrc`; the directive cannot know its path:

```bash
# .envrc
use pixi 0.84.2
require_allowed scripts/activate-extra.sh
```

#### pixi project templates

`use pixi` takes an optional **template name** after the version. When a project has no
`pixi.toml` yet, `use pixi <version> <name>` scaffolds one from
`~/.config/pixi/templates/<name>.toml`, substituting the project directory name, while a bare
`use pixi <version>` writes the minimal `[workspace]`-only manifest. A `python` template ships by
default: runtime deps plus an isolated `test` feature with pytest/basedpyright/ruff tasks and
`default`/`prod` environments on a shared solve-group. Drop more `*.toml` files into that
directory to add your own. Create the `.envrc` by hand:

```bash
echo 'use pixi 0.81.0 python' > .envrc && direnv allow
```

An unknown template name is a hard error (`use_pixi: no '<name>' template found …`): nothing is
scaffolded and `pixi install` does not run, so a typo surfaces instead of silently producing a
minimal manifest. Once `pixi.toml` exists it is never overwritten, so the template name is only
consulted on first scaffold.

`use pixi` also watches `pixi.toml` and `pixi.lock`, so editing dependencies re-runs
`pixi install` on the next `cd` into the project. No separate `watch_file` line is needed in the
`.envrc`.

### Claude Code cloud sessions

The same `.envrc` also drives [Claude Code cloud sessions](https://code.claude.com/docs/en/claude-code-on-the-web),
the ephemeral VMs behind the phone and desktop apps, `claude --cloud`, and routines. Those start
from a fresh clone with none of this instance's tooling, so direnv, pixi and these directives
have to be installed into the container before Claude starts working.

That is
[**`TomBorglum/claude-cloud-bootstrap`**](https://github.com/TomBorglum/claude-cloud-bootstrap),
maintained and released independently of this repository. It publishes the setup script a cloud
environment runs, and an add-on you can run on an instance this repo provisioned to make it
"Claude cloud enabled", which is what lets a project scaffold the one file a cloud session needs
to consume. Nothing in this repository is required for any of it.

### pj

Jump into a checked-out project under `~/projects` without typing the full path. Supports
Tab-completion.

```bash
pj my-project   # cd into ~/projects/my-project
```

### clone-repo

*Requires `-InstallGitConfig`.* Clone one of your GitHub repos into `~/projects/<name>` and `cd`
in. Tab-completion lists your repos; re-running just `cd`s into an existing checkout.

```bash
clone-repo my-project                 # clones <you>/my-project
clone-repo --owner some-owner service # clones some-owner/service
```

### create-repo

*Requires `-InstallGitConfig`.* Create a new **private** GitHub repo, clone it to
`~/projects/<name>`, seed a README and initial commit, and `cd` in.

```bash
create-repo my-new-project             # creates <you>/my-new-project
create-repo --owner some-owner service # creates some-owner/service
```

### create-branch

*Requires `-InstallGitConfig`.* Create a branch off the repo's default branch and check it out
with tracking, so a plain `git push` works. A branch that already exists on origin is just
checked out; a local-only branch that is not on origin yet is refused.

```bash
create-branch my-feature   # branch off the default branch, tracking origin/my-feature
```

### rebase-branch

*Requires `-InstallGitConfig`.* Rebase the current branch onto the remote's default branch
(e.g. `main`).

```bash
rebase-branch
```

It refuses on a dirty working tree or detached HEAD, and stops on rebase conflicts so you can
resolve them.

### prune-branches

*Requires `-InstallGitConfig`.* Delete local branches whose remote branch is gone, whether merged
and auto-deleted or just deleted.

```bash
prune-branches        # ask before deleting each gone branch
prune-branches -y     # delete them all without prompting
```

It asks before each deletion (default keeps; `y` deletes, `a` deletes all remaining, `q` stops);
pass `-y`/`--yes` to skip the prompts. It keeps branches that were never pushed (no upstream, so
purely-local work is always safe) and branches still tracking a live upstream (work in progress),
and never touches the branch you are on. Each deletion prints the tip SHA, so the branch is
recoverable with `git branch <name> <sha>` until git garbage-collects it. Stale `origin/*` refs
are pruned automatically by git's `fetch.prune`, which `-InstallGitConfig` sets.

### open

Open a file or URL with its default Windows application.

```bash
open report.pdf
open https://example.com
```

`open` is also your `$BROWSER`, so web links from command-line tools (e.g. `gh repo view --web`)
open in your Windows browser.

### code

*Requires `-InstallVsCodeInterop`.* Open a file or folder in your Windows VS Code, via the WSL
remote.

```bash
code .            # open the current folder
code src/app.ts   # open a file
```

### zed

*Requires `-InstallZedInterop`.* Open a file or folder in your Windows Zed, via the WSL remote.

```bash
zed .             # open the current folder
zed src/app.ts    # open a file
```

## Configuration

### Provisioning parameters

`windows/scripts/provision.ps1` takes:

- `-DistroTemplatePath` (required) — the cloud-init template to render. `ubuntu` is the only
  supported value.
- `-DistroInstallName` (required) — WSL distro passed to `wsl --install`. Only pinned Ubuntu LTS
  versions are supported: `Ubuntu-26.04`, `Ubuntu-24.04`, or `Ubuntu-22.04`.
- `-InstanceName` (optional) — name for the new WSL instance. Defaults to `-DistroInstallName`.
- `-InstallClaudeCode` (optional) — install Claude Code.
- `-InstallGitConfig` (optional) — configure the Git identity, the credential helper, `gh` auth,
  and the Git shell helpers.
- `-InstallVsCodeInterop` (optional) — install the `code` Windows interop wrapper.
- `-InstallZedInterop` (optional) — install the `zed` Windows interop wrapper.
- `-SkipPackageUpgrade` (optional) — skip the package upgrade, so the instance keeps the package
  versions its distro image shipped with.
- `-ShowAllOutput` (optional) — stream `/var/log/cloud-init-output.log` verbatim while waiting,
  instead of the filtered progress summary. Useful when a provision is failing.
- `-Force` (optional) — unregister an existing instance of the same name first. This destroys it.

`provision.ps1` provisions the commit its own checkout is on, and refuses to run against a dirty
working tree, so commit or stash your changes first. That commit must also exist on origin,
because cloud-init reproduces the environment by cloning this repo from GitHub *inside* the
instance and checking that commit out; an unpushed commit cannot be fetched there.

### Released-version parameters

`windows/scripts/checkout-ref.ps1` clones a chosen ref into its own directory, detached, so that
version provisions itself: its `provision.ps1`, cloud-init template, and in-distro setup all come
from the same commit, and your working tree is left untouched. It takes:

- `-Ref` (required) — tag, branch, or commit to check out (e.g. `v1.0.0`). Must exist on origin.
- `-Destination` (optional) — directory to clone into. Defaults to `%TEMP%\wsl-cloud-init-<ref>`,
  shown with a confirmation prompt before cloning; pass it explicitly to skip the prompt. If the
  directory already exists and is non-empty, it prompts to delete and re-clone (defaults to no).

It then prints a `provision.ps1` command to copy, paste, and run. The path is absolute, so no
`cd` is needed, and the parameters are read from that version's own declaration, so the command
stays correct even for older releases whose entrypoint sits at a different path.

### Credentials

Windows Credential Manager provides:

| Credential | Used for |
| --- | --- |
| `wsl-cloud-init:CONTEXT7_API_KEY` | Claude Code's Context7 MCP — **only required with `-InstallClaudeCode`** |
| `wsl-cloud-init:SONARQUBE_TOKEN` | Read by direnv for the `use sonarqube_mcp` directive's Sonar subagent (installed with `-InstallClaudeCode`) — **only required if you use that directive** |
| `wsl-cloud-init:SONARQUBE_ORG` | Read by direnv for the `use sonarqube_mcp` directive's Sonar subagent (installed with `-InstallClaudeCode`) — **only required if you use that directive** |
| `git:https://github.com` | Your Windows GitHub sign-in, stored by Git Credential Manager. Both `git` and [`gh`](https://cli.github.com) reuse it — **only required with `-InstallGitConfig`**. Not created by us; sign in to GitHub on Windows so it exists. |

`git` and `gh` authenticate from that single credential; neither needs a token of its own and
`gh auth login` is never run. When `gh`'s session stops working it re-reads the credential and
retries, so a token rotated in Windows Credential Manager takes effect on the next `gh` call.

### Target user

The Linux user is derived from your Windows username (`$env:USERNAME`), lowercased and stripped
to `[a-z0-9_-]`. The account is created with passwordless `sudo`, membership in the `docker`
group, `zsh` as its shell, and is set as the WSL **default user**.

## Versioning

### The provisioned version

Every instance records the version it was built from in `/etc/wsl-cloud-init-release`:

```bash
cat /etc/wsl-cloud-init-release
```

Two fields identify the build. `COMMIT` is the authoritative identifier, the commit
`/opt/wsl-cloud-init` is checked out at. `REF` is the most specific name `provision.ps1` could give
that commit, resolved from the checkout it ran out of:

| Provisioned from | `REF` |
| --- | --- |
| a tagged commit | the tag, e.g. `v1.0.0` |
| a branch tip | the branch name, e.g. `main` |
| a detached, untagged commit | the short SHA |

`REF` is a **label captured at provision time, not a live pointer**: an instance built from
`main` keeps `REF="main"` even after `main` moves on.

### In-place upgrades are not supported

`/etc/wsl-cloud-init-release` is written once, by cloud-init, and never updated. An instance is
tied to the commit it was provisioned from for its whole life.

Moving `/opt/wsl-cloud-init` to a newer commit and re-running `install.sh` does **not** upgrade
the instance. Each install script skips whatever it finds already installed, so only the handful
that rewrite their payload unconditionally would apply, leaving an instance that matches no
version at all. To prevent that, the run aborts before anything else executes if
`/opt/wsl-cloud-init` is no longer at the commit `/etc/wsl-cloud-init-release` records.

To move an instance to a new version, re-provision it with `provision.ps1 -Force`, which destroys
and recreates it. Adding an opt-in feature to an existing instance is unaffected: that re-run
leaves `/opt/wsl-cloud-init` where it is, so the check passes and the file is left untouched.

## Troubleshooting

**Provisioning failed** — inspect the logs inside the instance. If the cause was transient (e.g.
a network blip), re-provision with `-Force`.

```bash
less /var/log/cloud-init-output.log   # install-script output
less /var/log/cloud-init.log          # cloud-init's own log
```

**An opt-in re-run hangs with the terminal unresponsive** — on a terminal `install.sh` prints the
step it is on and captures that step's output, replaying it only if the step fails. A step that
asked a question would therefore sit waiting on a prompt you cannot see, and one that put the
terminal into raw mode would take `Ctrl-C` with it, leaving the terminal apparently locked up.
Every step runs with its stdin detached, so a step that wants input fails immediately and its
output is shown instead of hanging. To recover a session already stuck like that, kill the run
from another shell (or `wsl --terminate <instance>` from Windows) and run `reset` to restore the
terminal. Instances provisioned before this fix still carry the old scripts, and [in-place
upgrades are not supported](#in-place-upgrades-are-not-supported), so re-provision with `-Force`
to pick it up.

**WSL interop stops working** — `code`, `open`, and Git authentication fail, often with an "Exec
format error". `binfmt_misc` is a single table shared by every distro in the WSL VM, and WSL's own
`/init` registers the `WSLInterop` entry in it. `systemd-binfmt.service` flushes that whole table
when a distro shuts down (`ExecStop=… --unregister`), so one distro stopping takes interop down in
every other distro still running. Provisioning **masks that unit**, which removes the cause, but
only for the distros it provisioned. Check whether the handler is there, and which distro is still
flushing it:

```bash
grep -qs '^enabled' /proc/sys/fs/binfmt_misc/WSLInterop && echo registered || echo MISSING
systemctl is-enabled systemd-binfmt.service    # expect: masked
```

Mask it by hand in any distro this repo did not provision, including a plain Ubuntu install
sharing the VM:

```bash
sudo systemctl mask systemd-binfmt.service
```

`docker buildx`'s binfmt installer (`docker run --privileged tonistiigi/binfmt …`),
`qemu-user-static` and `binfmt-support` manage the same table and can flush it too. If interop
breaks after running one of those, start any distro in the VM to have WSL re-register the handler.

A side effect of the same unit, harmless on its own: the first distro to boot registers the `.pyc`
handler from `/usr/lib/binfmt.d/python3.14.conf`, every later one fails on an entry that already
exists, and `systemctl is-system-running` then reports `degraded` for the rest of that boot. A
masked distro never runs it, so it does not happen there.

**Zed hangs on "Starting proxy"** — Zed runs a remote server inside the instance and remembers its
PID, but PIDs do not survive a WSL restart. On the next boot that PID belongs to something else,
and Zed either kills it (silently, if you own it) or fails to and gives up (if root owns it, which
is what leaves the window stuck on "Starting proxy"). `-InstallZedInterop` installs a
`systemd-tmpfiles` rule that clears the state at boot, before anything can read it. Instances
provisioned before that existed need it installed once: re-run the install (see [Enabling on a
running instance](#enabling-on-a-running-instance)) with `INSTALL_ZED_INTEROP=true`, or clear the
state by hand with `rm -rf ~/.local/share/zed/server_state`.

**The systemd user session fails to start** — starting an Ubuntu 26.04 instance while other
instances are already running may show
`wsl: Failed to start the systemd user session for '<user>'`. It is intermittent and the instance
still works. To clear it, run `wsl --shutdown` and relaunch the instance. To check whether an instance is affected, run
`systemctl is-active user@1000.service`: it prints `failed` when the session did not start, or
`active` when it is running normally.
