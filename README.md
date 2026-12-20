# WSL2 Ubuntu dev environment

A modular, idempotent [chezmoi](https://www.chezmoi.io) repository that
provisions a fresh WSL2 Ubuntu 26.04 machine and keeps it current with one
command. This single README has two parts:

- **Section A: Install, configure, update.** Read once per machine, and again when you change how the setup works.
- **Section B: Features and tools.** What you get, how each piece works, and examples you can copy.

## Contents

**Section A: Install, configure, update**

- [A.1 Requirements](#a1-requirements)
- [A.2 Install on a fresh machine](#a2-install-on-a-fresh-machine)
- [A.3 Configure](#a3-configure)
- [A.4 Update](#a4-update)
- [A.5 Repo layout](#a5-repo-layout)
- [A.6 Troubleshooting](#a6-troubleshooting)
- [A.7 Uninstall chezmoi](#a7-uninstall-chezmoi)

**Section B: Features and tools**

- [B.0 At a glance](#b0-at-a-glance)
- [B.1 Zsh architecture](#zsh-architecture)
- [B.2 Keybindings](#b2-keybindings)
- [B.3 Navigation: zoxide, AUTO_CD, AUTO_PUSHD](#b3-navigation-zoxide-auto_cd-auto_pushd)
- [B.4 Search and history: Atuin, fzf, fzf-tab](#b4-search-and-history-atuin-fzf-fzf-tab)
- [B.5 Files and text: bat, ripgrep, eza, fd, jq, yq](#b5-files-and-text-bat-ripgrep-eza-fd-jq-yq)
- [B.6 Git](#b6-git)
- [B.7 lazygit](#b7-lazygit)
- [B.8 Neovim (LazyVim)](#b8-neovim-lazyvim)
- [B.9 Runtimes and CLI tools: mise](#b9-runtimes-and-cli-tools-mise)
- [B.10 Prompt: starship](#b10-prompt-starship)
- [B.11 Containers: Docker (rootless)](#b11-containers-docker-rootless)
- [B.12 Windows bridges and utilities](#b12-windows-bridges-and-utilities)
- [B.13 Zsh plugins](#b13-zsh-plugins)

---

# Section A: Install, configure, update

## A.1 Requirements

- WSL2 with Ubuntu 26.04, a non-root user, and `sudo` access.
- **Git 2.54 or newer.** The `conventional-commit` hook in `dot_gitconfig.tmpl` uses config-based hooks, which Git 2.54 introduced. On older Git the `[hook]` section is silently ignored and commit messages are not checked. The git-core PPA install in step `[01]` provides a new enough version.
- chezmoi, installed into `~/.local/bin` (see A.2).

## A.2 Install on a fresh machine

```bash
sh -c "$(curl -fsLS get.chezmoi.io)" -- -b "$HOME/.local/bin"   # pin the bin dir
chezmoi init --apply --ssh <owner>/dotfiles-chezmoi-wsl2
exec zsh
```

`<owner>` is the GitHub user or org that hosts this repo. `chezmoi init` clones the repo into the source directory (`chezmoi source-path`, default `~/.local/share/chezmoi`) and then applies it.

`--ssh` clones over SSH, so this machine needs an SSH key that is registered with GitHub. If you prefer HTTPS, remove `--ssh`.

`chezmoi init` asks four questions the first time:

| Prompt | Rules |
|---|---|
| Work full name | Starts with a capital letter; letters, spaces, hyphens, apostrophes |
| Work email | Standard email format; stored lowercase |
| Personal full name | Same rules as work name |
| Personal email | Same rules as work email |

Git uses the work identity by default. Repos under `~/me/` use the personal identity through `includeIf` in `~/.gitconfig`.

### Develop and test this repo

The GitHub repo is the single source of truth. Its clone in the source directory is your only working copy, so do not keep a second copy elsewhere. This follows the [chezmoi setup guide](https://www.chezmoi.io/user-guide/setup/), where the source directory "is a clone of your dotfiles repo".

1. **Change** the files in the source directory: `chezmoi cd` to enter it, or `chezmoi edit <target>` for one file. Do not edit the deployed file in `$HOME`.
2. **Test** with `chezmoi diff`, then `chezmoi apply`.
3. **Commit and push** from the source directory: `chezmoi cd`, then `git commit` and `git push`.
4. **Pull** changes made elsewhere with `chezmoi update` (see A.4).

Commits made in the source directory use the **work** identity, because that path is not under `~/me/`. To commit with the personal identity, set it in the clone's own repo config with `git config user.name` and `git config user.email` inside the source directory. Do not hand-edit `~/.gitconfig`.

To move an existing local copy into this workflow, push its commits to GitHub first. Then delete the local copy, because the clone replaces it. Run `chezmoi init --apply --ssh <owner>/dotfiles-chezmoi-wsl2` only after the GitHub repo has the latest default branch.

### What `chezmoi apply` does

Each numbered script is idempotent: it records itself as done only when it exits 0, so a failed run retries on the next apply.

| Step | Does |
|---|---|
| `[00]` baseline | apt update and upgrade, installs zsh, build tools, curl, unzip, and mise (from mise's apt repo) |
| `[01]` git | Installs the latest git from the git-core PPA |
| `[02]` mise tools | Runs `mise install` for everything in `dot_config/mise/config.toml` |
| `[03]` default shell | Sets zsh as your login shell |
| `[04]` LazyVim | Installs the LazyVim starter once, then bootstraps its plugins |
| `[05]` history | Creates `~/.cache/zsh/history` and imports it into Atuin once |
| `[06]` Docker | Installs rootless Docker Engine (skipped if `docker.enabled: false`) |

The first apply takes several minutes.

**Two one-time things to know about:**

- **Docker may ask for a WSL restart.** Rootless Docker needs systemd, which WSL enables through `/etc/wsl.conf`. If the script asks for it, run `wsl --shutdown` **from PowerShell** (not from inside the WSL shell), reopen the terminal, and run `chezmoi apply` again.
- **Old history is migrated.** Earlier versions of this repo used `~/.zsh_history`. Step `[05]` moves it to `~/.cache/zsh/history`, so nothing is lost.

## A.3 Configure

### Where settings live

Edit the **source** files in the source directory (`chezmoi cd`), then run `chezmoi apply`. Never edit the deployed file in `$HOME` directly, because chezmoi overwrites it on the next apply. To find the source for a deployed file, run `chezmoi edit ~/.config/atuin/config.toml`.

| I want to change… | Edit (in `home/`) |
|---|---|
| Runtimes and CLI tools (Java, Gradle, Node, every tool) | `dot_config/mise/config.toml` |
| Git PPA, zsh plugin repos and refs, LazyVim starter, Docker settings, update policy | `.chezmoidata/versions.yaml` |
| Git behavior (pull, push, diff, merge, hooks) | `dot_gitconfig.tmpl` |
| Git aliases | `dot_gitconfig_aliases` |
| Commit message template | `dot_gitmessage` |
| Global gitignore | `dot_gitignore_global` |
| Interactive shell (history, keys, aliases, prompt, plugins) | `dot_zshrc.tmpl` |
| Environment variables and PATH (every zsh process) | `dot_zshenv` |
| Prompt | `dot_config/starship.toml` |
| Shell history search (Atuin) | `dot_config/atuin/config.toml` |
| lazygit | `dot_config/lazygit/config.yml` |
| Neovim plugin overrides | `dot_config/nvim/lua/plugins/*.lua` |
| LazyVim extras list | `dot_config/nvim/lazyvim.json` |
| Helper scripts (`dev-env-update`, `fsi`, system info) | `dot_local/bin/` |

### Common changes

| Want to change… | Do this | Then |
|---|---|---|
| Java, Gradle, or Node version | `[tools]` in `dot_config/mise/config.toml` | `chezmoi apply` |
| Add or remove a CLI tool | Find it with `mise registry <name>`, then edit `[tools]` | `chezmoi apply` |
| Add or remove a zsh plugin | `zshPlugins` in `versions.yaml`, plus a `zsh-defer source` line in `dot_zshrc.tmpl` | `chezmoi apply` |
| Freeze a plugin at a tag or commit | `ref:` under that plugin in `versions.yaml` | `chezmoi apply` |
| Change LazyVim starter | `neovim.lazyvim.starterRepo` / `ref` in `versions.yaml` | `rm -rf ~/.config/nvim && chezmoi apply` |
| Change Atuin settings | `dot_config/atuin/config.toml` | `chezmoi apply` |
| Change Git name or email | Re-run `chezmoi init` (it asks again) | — |
| Change Docker UID ranges | `docker.subuidRange` / `subgidRange` in `versions.yaml` | `chezmoi update` |
| Disable Docker | `docker.enabled: false` in `versions.yaml` | `chezmoi apply` |
| Add a tool mise can't install (system service, apt-only) | New `run_onchange_after_0N-<tool>.sh.tmpl`, plus a step in `dev-env-update.tmpl` if it needs upgrading | `chezmoi apply` |

### Secrets: `~/.zshenv.local`

Tokens, API keys, and machine-specific values go in `~/.zshenv.local`, never in `dot_zshenv` (which is committed to this repo).

```bash
touch ~/.zshenv.local && chmod 600 ~/.zshenv.local
echo 'export GH_TOKEN=...' >> ~/.zshenv.local
```

- `.zshenv` is read by every zsh process, including scripts and cron. Anything exported there reaches all of them, so keep the file to what needs that reach.
- The file lives in `$HOME`, outside the chezmoi source. Chezmoi never manages or overwrites it. Never run `chezmoi add` on it.
- The global gitignore also ignores `.zshenv.local` as a safety net. It is not a security control on its own: pair it with push protection or a secret scanner.

### Per-machine aliases: `~/.zshrc.local`

Aliases and functions that only apply to this machine go in `~/.zshrc.local`. `dot_zshrc.tmpl` sources it last, so it can override anything above.

```bash
echo "alias k='kubectl'" >> ~/.zshrc.local
```

Use `~/.zshenv.local` for secrets and exported variables. Use `~/.zshrc.local` for interactive-only things like aliases.

### Git identity

Do not hand-edit `~/.gitconfig`. Re-run `chezmoi init` to change the name or email. Chezmoi writes the file from `dot_gitconfig.tmpl`.

### Pinned versions

- **Java** is pinned to `temurin-27` in `dot_config/mise/config.toml`. The comment in that file says Java 27 is not an LTS release and that the current LTS is 25. If you want an LTS, change the pin to `temurin-25`.
- **Gradle** and **Node** track `latest` and `lts`, within whatever constraint you set.
- **Zsh plugins** follow the branch named in `versions.yaml`. Pin a tag there to freeze one.

## A.4 Update

```bash
chezmoi update
```

Or run the same orchestrator directly with `dev-env-update` (alias `update-dev-env`). `chezmoi update` is overridden in `.chezmoi.toml.tmpl` to call `dev-env-update`, so one command runs these steps in order:

1. `git pull --autostash --rebase` in the source directory.
2. `chezmoi apply --refresh-externals`, which applies changes and fast-forwards the zsh plugins.
3. `apt update && apt upgrade`, which also upgrades mise itself and Docker.
4. Upgrades git from the PPA.
5. `mise upgrade` within the constraints in your mise config, then `mise prune`.

Each step is tracked. The run ends with a single pass/fail summary and a non-zero exit code if any step failed. Re-running is safe and retries only what failed.

Run `chezmoi init` again only after you edit `.chezmoi.toml.tmpl`. Otherwise `chezmoi update` alone is enough.

## A.5 Repo layout

```
.
├── .chezmoiroot                       → "home" (chezmoi source root is one level down)
├── .claude/settings.json              shared Claude Code project settings
├── .gitattributes                     forces LF line endings on shell scripts
├── README.md                          this file (outside the chezmoi source root)
└── home/                              ← chezmoi source root
    ├── .chezmoi.toml.tmpl             chezmoi config: prompts for Git identity, defines `chezmoi update`
    ├── .chezmoidata/versions.yaml     PPA, zsh plugin refs, LazyVim starter, Docker, update policy
    ├── .chezmoiexternal.yaml.tmpl     zsh plugins as git-repo externals
    ├── .chezmoiignore                 files that stay in the repo, never copied to $HOME
    ├── .chezmoiscripts/
    │   ├── run_once_before_00-baseline-packages.sh.tmpl
    │   ├── run_onchange_after_01-git.sh.tmpl
    │   ├── run_onchange_after_02-mise-tools.sh.tmpl
    │   ├── run_once_after_03-default-shell.sh.tmpl
    │   ├── run_once_after_04-lazyvim.sh.tmpl
    │   ├── run_once_after_05-atuin-history.sh.tmpl
    │   └── run_onchange_after_06-docker.sh.tmpl
    ├── dot_gitconfig.tmpl             ~/.gitconfig
    ├── dot_gitconfig-personal.tmpl    ~/.gitconfig-personal (used under ~/me/)
    ├── dot_gitconfig_aliases          ~/.gitconfig_aliases
    ├── dot_gitmessage                 commit message template
    ├── dot_gitignore_global           global gitignore
    ├── dot_zshenv                     PATH and DOCKER_HOST (committed: no secrets)
    ├── dot_zshrc.tmpl                 interactive shell
    ├── dot_config/
    │   ├── atuin/config.toml
    │   ├── git/hooks/executable_commit-msg    Conventional Commits check
    │   ├── lazygit/config.yml
    │   ├── mise/config.toml           every CLI tool and runtime
    │   ├── nvim/lazyvim.json          LazyVim extras
    │   ├── nvim/lua/plugins/          clipboard, Snacks explorer, mini.comment, Tree-sitter
    │   └── starship.toml
    └── dot_local/bin/
        ├── executable_dev-env-update.tmpl   the update orchestrator
        ├── executable_docker-compose        shim → `docker compose`
        ├── executable_my_system_info.sh     OS, CPU, RAM summary
        └── executable_sync-wsl-to-win.sh    one-way mirror to Windows (`fsi`)
```

**Why `.chezmoiroot`:** it keeps `README.md` and CI config at the repo root, where chezmoi never treats them as candidates for `$HOME`. Every chezmoi-managed path lives under `home/`.

## A.6 Troubleshooting

**Chezmoi errors**

- **`function "promptString" not defined`** on apply, status, or diff: you edited `.chezmoi.toml.tmpl`. Run `chezmoi init` again, then retry.
- **`map has no entry for key "..."`**: a new `[data]` field was added to `.chezmoi.toml.tmpl` since your last init. Run `chezmoi init`, then `chezmoi apply`.
- **`chezmoi: command not found`** (sometimes shown as `fatal: not a git repository`): chezmoi is not on `$PATH`. Reinstall pinned to `~/.local/bin`: `sh -c "$(curl -fsLS get.chezmoi.io)" -- -b "$HOME/.local/bin"`.
- **`.chezmoiroot` not picked up:** `chezmoi source-path` should print `.../home`. If it prints the repo root, confirm `.chezmoiroot` is a plain-text file containing exactly `home`.

**Package managers**

- **apt failures:** run `sudo apt-get update` by hand to see the real error. A stale PPA or a restricted WSL2 network profile are the usual causes.
- **Git PPA failures:** check WSL2 DNS (`/etc/resolv.conf`) before assuming the PPA is broken.
- **mise failures:** run `mise doctor`. GitHub API rate limits show up as download errors. Set `GITHUB_TOKEN` and re-run `chezmoi apply`.
- **Partial `chezmoi update` failure:** the summary names the ecosystem that failed. Re-run `dev-env-update`.

**Shell and tools**

- **zsh startup errors** after a plugin update: run `zsh -xvs` to find the file that fails to source.
- **Prompt is slow in a large repo:** run `starship timings` to see which module is slow. `fsmonitor` is deliberately off in `dot_gitconfig.tmpl`, because it caused starship's git module to time out in WSL2.
- **Clipboard does not reach Windows:** run `win32yank.exe -v` in a plain shell. Then, in nvim, run `:checkhealth` and look at the clipboard section.

**Docker**

- **`docker` says it cannot connect:** `systemctl --user status docker.service` should be `active`. If it is not, re-run `chezmoi apply`. If WSL needs a restart, see A.2.
- **Rootful daemon is also running:** `systemctl status docker.service` (without `--user`) should be inactive. The install script disables it. Check `docker info | grep -i rootless` to confirm you are on rootless.
- **Testcontainers hangs on cleanup:** check Ryuk sidecar compatibility with rootless Docker before setting `TESTCONTAINERS_RYUK_DISABLED=true`. That variable hides leaked containers, so it is not set by default.

## A.7 Uninstall chezmoi

This removes chezmoi itself and its own state. It does **not** undo what `chezmoi apply` installed or wrote into `$HOME`. Those are separate steps below.

Per the [`chezmoi purge` reference](https://www.chezmoi.io/reference/commands/purge/), `chezmoi purge` removes chezmoi's configuration, state, and source directory, and leaves the target state (your files in `$HOME`) intact. It removes the binary only with `-P` / `--binary`.

| Removed by `chezmoi purge` | Removed only with `-P` | Left alone |
|---|---|---|
| Config (`~/.config/chezmoi/chezmoi.toml`) | The `chezmoi` binary | Files deployed into `$HOME` |
| State (`~/.config/chezmoi/chezmoistate.boltdb`) | | Packages from apt and mise, Docker, the zsh login shell |
| Source directory (`chezmoi source-path`) | | `~/.zshenv.local` and `~/.zshrc.local` (never managed by chezmoi) |

**Step 1: Check where the source directory is.** `purge` deletes it. With the workflow in A.2, the source directory is your only working copy, so confirm before you run anything:

```bash
chezmoi source-path           # the directory purge will delete
git -C "$(chezmoi source-path)" status   # must be clean
git -C "$(chezmoi source-path)" log @{u}.. # must print nothing (everything pushed)
```

If the source directory is your clone and it has unpushed work, push it first, or copy it elsewhere. Do not run `purge` on a dirty or unpushed clone.

**Step 2: Decide what happens to deployed files.** `purge` leaves them in `$HOME`. List them with `chezmoi managed` and remove the ones you do not want. You can delete them by hand with `rm`. Alternatively, [`chezmoi destroy <target>`](https://www.chezmoi.io/reference/commands/destroy/) removes a file from `$HOME`, the source, and the state. Its docs say it "permanently removes files both from your home directory and chezmoi's source directory," so run it only with a backup. Do not use `destroy` as a full uninstall. Its docs point to `purge` for that.

Deployed files that the shell needs (`~/.zshrc`, `~/.zshenv`) can break a shell that is already running. Before you remove them, switch your login shell back to bash, for example `chsh -s /bin/bash`, and open a new terminal.

**Step 3: Purge chezmoi.** Run this to remove the config, state, and source directory. Add `-P` to remove the binary too:

```bash
chezmoi purge            # prompts before deleting
chezmoi purge -P         # also deletes the chezmoi binary
```

Use `--force` only in scripts, because it skips the prompt.

**Step 4: Verify.** Each line should report that the path is gone:

```bash
command -v chezmoi                              # no output
ls ~/.config/chezmoi ~/.local/share/chezmoi     # "No such file or directory"
```

To reinstall later, follow A.2 from the start. The first `chezmoi init` asks the four identity questions again.

---

# Section B: Features and tools

## B.0 At a glance

| Tool | Job | Try it |
|---|---|---|
| zoxide | Jump to frequent directories | `z proj` |
| Atuin | Searchable, context-aware shell history | `Ctrl+R` |
| fzf | Fuzzy finder for files and dirs | `Ctrl+T`, `Alt+C` |
| fzf-tab | Fuzzy picker for every tab completion | `kill <Tab>` |
| bat | `cat` with syntax highlighting | `cat README.md` |
| ripgrep | Fast recursive search, `.gitignore`-aware | `grep -n TODO` |
| eza | `ls` with icons and git status | `ll`, `tree -L 2` |
| fd | Fast `find` | `fd -e md` |
| jq / yq | Query JSON / YAML | `jq '.name' package.json` |
| git aliases | Short git commands | `git st`, `git wip` |
| lazygit | Git terminal UI | `lg` |
| Neovim (LazyVim) | Editor with IDE features | `vim`, `n` |
| mise | Every runtime and CLI tool | `mise ls`, `mise use java@21` |
| starship | Informative prompt | automatic |
| Docker (rootless) | Containers | `docker compose up -d` |
| `fsi` | Mirror a WSL folder to Windows | `fsi c:/work/app --dry-run` |

## Zsh architecture

*Referenced from `dot_zshrc.tmpl`.* The shell loads in two phases so the first prompt appears quickly.

1. **Synchronous (before the prompt):** `mise activate`, `starship`, `zoxide`, and `fzf`. Mise must load first, because it puts the other tools on `PATH`.
2. **Deferred (after the first prompt, on zle's first idle moment):** `zsh-defer` loads the completion stack, then fzf-tab, autosuggestions, and syntax highlighting, and Atuin loads last. Atuin claims `Up`, `Down`, and `Ctrl+R` as its final step, so nothing loads after it and overrides those keys.

Order matters: `compinit` runs before fzf-tab, and syntax highlighting runs after completion. If you add a plugin, keep those constraints in mind.

Non-interactive shells (scripts, cron, editors) read only `.zshenv`, so they get the PATH and environment variables without the interactive setup.

## B.2 Keybindings

zsh has no readline, so these are bound explicitly. They match the escape sequences Windows Terminal sends. If a key does nothing, run `cat -v` and press it to see what your terminal sends.

| Key | Action |
|---|---|
| `Ctrl+Left` / `Ctrl+Right` | Move by word |
| `Home` / `End` | Start / end of line |
| `Delete` | Delete the character under the cursor |
| `Ctrl+Delete` | Delete the next word |
| `Ctrl+Backspace` | Delete the previous word |
| `Up` / `Down` | Cycle history (owned by Atuin) |
| `Ctrl+R` | Search history (Atuin) |
| `Ctrl+T` | Insert a file path picked with fzf |
| `Alt+C` | `cd` into a subdirectory picked with fzf |
| `Right` | Accept the grey autosuggestion |

## B.3 Navigation: zoxide, AUTO_CD, AUTO_PUSHD

- **zoxide** learns which directories you use most. `z` jumps to the best match; `zi` opens a picker when several match.
- **AUTO_CD** lets you type a bare directory name to enter it.
- **AUTO_PUSHD** records every directory you leave, so you can go back.
- **`take`** creates a directory and enters it.

```bash
z dev                       # jump to the most-used dir matching "dev"
zi api                      # pick among several "api" dirs
~/me/gh/dotfiles-chezmoi-wsl2 # enter a dir without typing cd
dirs -v                     # list the recent-directory stack
cd -2                       # jump to the 2nd entry in that stack
take ~/scratch/demo         # mkdir -p, then cd into it
```

## B.4 Search and history: Atuin, fzf, fzf-tab

**Atuin** replaces `Ctrl+R` with a searchable, directory- and session-aware history. It is local-only: `auto_sync` and `update_check` are off, so it makes no network calls.

- `Ctrl+R` opens the search. Type fragments; it uses fuzzy matching.
- `Enter` runs the selected command. `Tab` puts it on the prompt for editing.
- Commands starting with a space are not recorded.
- Search runs across all history by default. Filter to the current directory with the UI's filter mode.

```bash
# Inside Ctrl+R, type a fragment such as: docker compose
# Command-line search:
atuin search docker
atuin stats                 # your most-used commands
```

**fzf** and **fzf-tab** give fuzzy pickers everywhere:

```bash
vim $(fzf)                  # open a file picked with fzf
git checkout <Tab>          # fzf-tab shows branches, fuzzy-filtered
kill <Tab>                  # picks processes by name
docker exec -it <Tab>       # picks containers
```

**zsh-autosuggestions** shows the most likely completion from history in grey. Press `Right` to accept it, or keep typing to ignore it.

## B.5 Files and text: bat, ripgrep, eza, fd, jq, yq

These aliases fall back to the originals if a tool is not installed yet, so the shell always starts.

| You type | You get |
|---|---|
| `cat file` | `bat`: syntax highlighting and a git-diff gutter. `cat -A file` for raw output |
| `grep pattern` | `rg` (ripgrep): recursive, `.gitignore`-aware, fast |
| `ls` | `eza` with icons and folders first |
| `ll` / `la` | Long listing with git status and ISO dates (`la` includes hidden files) |
| `tree -L 2` | Tree view, two levels deep |

```bash
grep -n "TODO" -r .                  # line numbers, recursive by default
grep -l "spring-boot" -g '*.xml'     # only file names, filtered by glob
rg "class (\w+)Service" -g '*.kt'    # regex search in Kotlin files
fd -e md                             # every Markdown file, ignoring .gitignored paths
fd config ~/.config                  # find by name under a directory
bat -p src/main.rs                   # plain output, no decorations (for piping)

curl -s https://api.github.com/repos/neovim/neovim | jq '.stargazers_count'
jq '.scripts' package.json           # pull one key out of a JSON file
yq '.services | keys' compose.yaml   # list services in a Compose file
yq -i '.version = "2"' file.yaml     # edit a YAML value in place

http httpbin.org/get                 # httpie: friendlier curl (command: http)
http POST httpbin.org/post name=ada  # send a JSON body
```

## B.6 Git

### Aliases

Defined in `dot_gitconfig_aliases`. The list is deliberately short. Anything lazygit does well is not here.

| Command | Runs | Use it to |
|---|---|---|
| `git st` | `status -sb` | See branch, ahead/behind, and changed files on one screen |
| `git amend` | `commit --amend --no-edit` | Fold staged changes into the last commit, keeping its message |
| `git undo` | `reset --mixed HEAD~1` | Undo the last commit and keep its changes unstaged |
| `git sw <branch>` | `switch` | Switch branch. Add `-c` to create one: `git sw -c feat/x` |
| `git push-safe` | `push --force-with-lease --force-if-includes` | Force-push after a rebase, aborting if the remote has commits you have not seen |
| `git wip` | `add -A && commit --no-verify -m WIP` | Save a checkpoint. Skips the commit-message check. Amend it later |
| `git conflicts` | `diff --name-only --diff-filter=U` | List files with unresolved conflicts |
| `git clean-merged` | deletes local branches whose upstream is gone | Clean up after merged or squash-merged PRs |
| `git aliases` | `config --get-regexp ^alias\.` | Show every alias |

> **Migrating from older habits.** `git up`, `git go`, and `git push-up` were removed. Their jobs are now handled by config, so use plain commands:
>
> | Old | Now |
> |---|---|
> | `git up` | `git pull` (rebases, auto-stashes, prunes) |
> | `git go <name>` | `git sw -c <name>` to create, `git sw <name>` to switch |
> | `git push-up` | `git push` (sets upstream on first push) |

### Behavior from config

These run automatically from `dot_gitconfig.tmpl`:

- **`git pull`** rebases onto upstream, auto-stashes local changes, and prunes deleted remote branches.
- **`git push`** sets the upstream on the first push, so there is no separate command for a new branch.
- **`git rebase`** auto-stashes, auto-squashes `fixup!` commits, and moves stacked branch refs along (`updateRefs`).
- **`rerere`** remembers how you resolved a conflict and reapplies it the next time you hit the same one.
- **Merge conflicts** use `zdiff3`, which shows the common ancestor, so they are easier to resolve.
- **Diffs** use the histogram algorithm and are rendered by `delta` with side-by-side view and line numbers.
- **Branches** sort by most recent commit.

```bash
git pull                             # start of day: rebase onto latest, autostash
git push                             # first push of a new branch sets upstream
git rebase -i HEAD~3                 # clean up the last three commits
git clean-merged                     # delete branches already merged or gone upstream
git conflicts                        # which files still need resolving?
```

### Commit messages must follow Conventional Commits

A `commit-msg` hook rejects commit subjects that do not match `<type>(<scope>)!: <subject>`. The types are `feat fix perf refactor docs test build ci chore style revert`. Subjects are at most 72 characters. `Merge`, `Revert`, `fixup!`, `squash!`, and `amend!` commits are allowed.

```bash
git commit -m "updated stuff"
# commit-msg: rejected. Expected '<type>(<scope>): <subject>' ...

git commit -m "fix(zsh): quote the history path"
git commit -m "feat(mise): add uv" -m "Needed for the new Python scripts."
```

`git commit` with no `-m` opens nvim with `~/.gitmessage`, which shows the format and the optional `Closes:` and `Assisted-by:` trailers. `git wip` deliberately skips the hook, so checkpoints are never blocked.

## B.7 lazygit

`lg` (or `lazygit`) is a terminal UI for git: stage hunks, rebase, browse branches and stashes.

- Diffs are rendered with `delta`.
- Fetches happen in the background, so behind/ahead counts stay current.
- Needs a Nerd Font in your Windows Terminal for the file icons.

| Key | Action |
|---|---|
| `space` | Stage or unstage a file |
| `Enter` | Stage individual lines or hunks |
| `c` | Commit |
| `P` | Push |
| `<c-e>` | Edit the selected file in nvim |
| `o` | Open the selected file |
| `?` | Show all keys for the current panel |

## B.8 Neovim (LazyVim)

`vim` and `n` both start Neovim, configured with LazyVim. Clipboard integration goes through `win32yank`, so `y` and `p` use the Windows clipboard. `<leader>` is `Space`.

| Key or command | Action |
|---|---|
| `<leader><space>` | Find files |
| `<leader>/` | Search text in the project |
| `<leader>e` | Toggle the Snacks file explorer |
| `gcc` / `gc{motion}` | Toggle line or block comment (mini.comment) |
| `:Lazy` | Manage plugins |
| `:LazyExtras` | Browse and add LazyVim extras |
| `:LazyHealth` / `:checkhealth` | Diagnose problems |

**Included extras** (from `lazyvim.json`): fzf, Snacks explorer, aerial, mini-comment, JSON, and YAML. There is no Java or TypeScript language server; those files get Tree-sitter highlighting only.

**Format on save is off.** `<leader>uf` turns it on.

**Plugin versions** are pinned in `lazy-lock.json`. After `:Lazy update`, run `chezmoi add ~/.config/nvim/lazy-lock.json` and commit it.

**Snacks explorer** shows dotfiles, shows `.gitignore`d paths dimmed (press `I` to hide them), and always excludes `.git`.

**Clipboard:** `y`, `p`, and `"+y` all use the Windows clipboard, because `unnamedplus` is set.

```bash
vim +42 src/App.java       # open at line 42
rg -n "TODO" | head        # find a match, then...
vim +123 path/to/file      # ...jump to it
```

To add your own plugin override, create one file under `dot_config/nvim/lua/plugins/`. Key it by the full `owner/repo` name that LazyVim uses (e.g. `folke/snacks.nvim`). A short name creates a duplicate entry instead of merging. Use `:Lazy` to see what is registered.

To reinstall LazyVim from scratch: `rm -rf ~/.config/nvim && chezmoi apply`.

## B.9 Runtimes and CLI tools: mise

mise manages every runtime (Java, Gradle, Node) and every CLI tool in this environment. Global versions come from `~/.config/mise/config.toml`, which is deployed from `dot_config/mise/config.toml`.

Per-project versions go in the project's own `mise.toml`. mise also reads `.nvmrc`, `.sdkmanrc`, and `.tool-versions`.

- Interactive shells: `mise activate zsh` switches versions and exports each project's `[env]` (including `JAVA_HOME`) when you `cd` in.
- Editors, IDEs, and scripts: they use the shims in `~/.local/share/mise/shims`, which `.zshenv` puts on `PATH`.

```bash
mise ls                      # what is installed and active here
mise outdated                # what has a newer version
mise up                      # upgrade within your constraints
mise use java@21             # pin Java 21 for this project (writes mise.toml)
mise use -g node@lts         # change the global Node version
mise exec -- gradle build    # run a tool at the project's version without activating
mise registry starship       # find the backend name for a tool
mise search jq               # search for a tool
mise doctor                  # diagnose problems
```

**Included tools:** Java (`temurin-27`), Gradle, Node LTS, Atuin, bat, delta, eza, fd, fzf, jq, lazygit, Neovim, ripgrep, starship, usage, uv, yq, zoxide, httpie, and win32yank.

**Tip:** `uv` manages Python. `uv init my-app`, then `uv run python main.py`, and `uv python install 3.13` for a specific version.

### Why mise instead of Homebrew

Earlier versions installed CLI tools with Homebrew (linuxbrew) and set runtimes with imperative `mise use -g` calls. Homebrew was removed for these reasons:

- **Two package managers on one OS.** Linuxbrew ships its own glibc and openssl, so the system carried two dependency trees. Its prefix grew past 1 GB, and `brew update` was slow.
- **No per-project versions.** Homebrew installs one global version of each tool. mise pins versions per project and reads `.nvmrc`, `.sdkmanrc`, and `.tool-versions`.
- **Split ownership.** mise itself was installed by brew, and runtimes were set in two places. Now apt owns OS packages (zsh, build tools, git, Docker, mise), and mise owns everything in user space through one declarative file, `dot_config/mise/config.toml`, which chezmoi deploys and `chezmoi apply` installs.

The rule is simple: apt for the system, mise for everything you use as a developer. If you add a tool, add it to `[tools]` in that file, not to a package manager.

**Existing machines that still have Homebrew:** after `chezmoi apply` installs mise and its tools, check that `which bat rg nvim` points into `~/.local/share/mise`, not `/home/linuxbrew`. Then remove Homebrew:

```bash
NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/uninstall.sh)"
sudo rm -rf /home/linuxbrew
```

## B.10 Prompt: starship

Starship draws the prompt automatically. It shows the OS icon, the current directory (three levels, with `…/` truncation), the git branch and status, language versions when you are in a project that uses them (Node, Java, Gradle, Python, and others), how long the last command took, and the shell.

- Edit `dot_config/starship.toml` to change segments or colors.
- If the prompt is slow, run `starship timings`. For a single module's output, run `starship explain`.

## B.11 Containers: Docker (rootless)

Real Docker Engine runs as your user, with no Docker Desktop and no rootful daemon. `docker` and `docker compose` behave as they do under Docker Desktop.

`$DOCKER_HOST` is preset to the rootless socket. You only need it for tools that talk to the Docker API directly, such as Testcontainers and IDE integrations.

```bash
docker run --rm hello-world
docker compose up -d              # start dependencies (Postgres, Kafka, ...)
docker compose logs -f db
docker compose down -v            # stop and remove volumes too
docker ps --format 'table {{.Names}}\t{{.Status}}'
docker info | grep -i rootless    # confirm rootless mode
systemctl --user status docker.service
```

**Combo:** mise pins the Java or Node version for the app. Docker runs its dependencies. Use `docker compose up -d` for the services, then run the app with `mise exec -- ./gradlew bootRun`.

The `docker-compose` (hyphenated) command is a shim to `docker compose`, for tools that still call the old name.

## B.12 Windows bridges and utilities

**`fsi`: one-way mirror from WSL to Windows.** `fsi <target>` copies the current directory to a Windows path with `rsync`, always excluding `.git`, and also honoring the directory's `.gitignore` when it has one.

```bash
cd ~/me/gh/my-app
fsi c:/Users/you/Desktop/my-app --dry-run   # preview what would change
fsi c:/Users/you/Desktop/my-app             # do it
```

> **Warning:** `fsi` uses `--delete`. The target becomes an exact copy of the source, so files that exist only in the target are removed. Always run `--dry-run` first. It refuses `/`, empty targets, and targets inside the source directory.

**win32yank:** lets nvim and the shell read and write the Windows clipboard.

```bash
echo "hello from WSL" | win32yank.exe -i --crlf   # copy to Windows clipboard
win32yank.exe -o                                  # paste from Windows clipboard
```

**`my_system_info.sh`:** prints OS, kernel, CPU, and RAM and swap usage. Run it with `my_system_info.sh`.

## B.13 Zsh plugins

Plugins are installed as chezmoi git-repo externals. A plain `chezmoi apply` does not touch the network for them. `chezmoi update` fast-forwards them.

| Plugin | Provides |
|---|---|
| zsh-defer | Defers plugins until after the first prompt |
| ez-compinit | Runs `compinit` once, with caching |
| zsh-completions | Extra completion definitions |
| fzf-tab | fzf-based completion picker |
| zsh-autosuggestions | Grey history suggestions |
| zsh-patina | Syntax highlighting |

Atuin is a mise-managed tool, not a plugin, and updates with `mise up`.

If zsh shows an error after a plugin update, run `zsh -xvs` to find the file that fails to source.
