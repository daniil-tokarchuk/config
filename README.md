# macOS configuration

Personal dotfiles and workstation setup for macOS. Short, fast-starting configs with no frameworks: Zsh, Git, SSH and Neovim, plus an idempotent setup script for applications and macOS preferences.

The same files work on Apple Silicon and Intel. `mac-silicon` is the main branch, and `mac-intel` mirrors it for Intel Macs. `.zshrc` picks the Homebrew prefix at runtime (`/opt/homebrew` or `/usr/local`), and `setup.sh` picks the branch from the CPU.

## Contents

- [Files](#files)
- [Setup](#setup)
- [Shell aliases](#shell-aliases)
- [Shell features](#shell-features)
- [Git configuration and aliases](#git-configuration-and-aliases)
- [Neovim](#neovim)
- [macOS preferences](#macos-preferences)
- [Operational notes](#operational-notes)

## Files

| File | Purpose | Installed location |
| --- | --- | --- |
| [setup.sh](setup.sh) | SSH key, Homebrew, dotfile links, Touch ID for sudo, macOS preferences, packages, Node.js | Run manually |
| [Brewfile](Brewfile) | Homebrew taps, formulae and casks | Used by `setup.sh` and refreshed by `u` |
| [.zshrc](.zshrc) | Paths, history, aliases, completion, vi editing, prompt with Git status | `~/.zshrc` |
| [.gitconfig](.gitconfig) | Identity, SSH commit signing, Git defaults, and aliases | `~/.gitconfig` |
| [.sshconfig](.sshconfig) | Shared SSH key and Keychain settings; includes the private `~/.ssh/config.local` | `~/.ssh/config` |
| [nvim.lua](nvim.lua) | Neovim settings, key mappings and plugins | `~/.config/nvim/init.lua` |

## Setup

`setup.sh` works on a new Mac and on a used one that already ran it. Each step checks first and does nothing when its result is already in place, so re-running it is the way to re-sync a machine.

```zsh
zsh <(curl -fsSL https://raw.githubusercontent.com/daniil-tokarchuk/config/mac-silicon/setup.sh)
# or, from an existing checkout:
zsh ~/Projects/config/setup.sh
```

| Step | Skipped when |
| --- | --- |
| Generate the Ed25519 key `~/.ssh/ed`, copy the public key, wait while you add it to GitHub (authentication and signing) | The key exists |
| Add the key to the agent with Keychain integration | Never (harmless) |
| Add GitHub to `~/.ssh/known_hosts` | GitHub is already known |
| Install Homebrew (it also installs the command line developer tools and Git) | `brew` exists |
| Clone this repository into `~/Projects/config` on the branch for this CPU | The checkout exists; it is never deleted, reset or pulled |
| Link the four dotfiles; a real file in the way is first moved to `<name>.bak` | Links are simply refreshed |
| Enable Touch ID for `sudo` in `/etc/pam.d/sudo_local` | The file exists |
| Write the [macOS preferences](#macos-preferences) and restart the Dock | Never (idempotent) |
| `brew bundle`: install missing, upgrade outdated, adopt apps installed outside Homebrew; then link completions, autoremove and clean up | Already-installed entries; a failing entry is reported and does not stop the script |
| Install the latest LTS Node.js and global `yarn` into `~/.n` with `n` | Node.js or `yarn` exists in `~/.n/bin` |

The script stops on the first failing step (`set -e`) except `brew bundle`. Fix the cause and run it again.

Server shortcuts read their hosts from `~/.ssh/config.local`, which is kept out of this public repository. Recreate it on a new machine:

```sshconfig
Host csp
	HostName <ip>
	User root
```

## Shell aliases

Defined in [.zshrc](.zshrc). Arguments can be appended, for example `dr container-name` or `g s`.

### Navigation and everyday commands

| Alias | Expansion / behavior |
| --- | --- |
| `cd.` | `cd ~/Projects/config` |
| `cdp` | `cd ~/Projects` |
| `cdm` | `cd ~/Projects/dom-monorepo` |
| `cdh` | `cd ~/Projects/personal` |
| `..` … `......` | Move up one to five directories |
| `g` | `git` |
| `v` | `nvim` |
| `q` | `exit` |
| `l` | `ls -AlFh` |
| `o` | Open the current directory in IntelliJ IDEA |
| `uds` | Run `.agent/skills/update-submodules/update.sh` in the current repository |

### Editing configuration and maintenance

| Alias | Expansion / behavior |
| --- | --- |
| `uz` | Edit `~/.zshrc`, then reload it |
| `uv` | Edit `~/.config/nvim/init.lua` |
| `ug` | Edit `~/.gitconfig` |
| `us` | Edit `~/Projects/config/setup.sh` |
| `u` | Update and upgrade everything (`--greedy` includes self-updating casks), autoremove, clean up, then rewrite [Brewfile](Brewfile) from what is installed |

After `u`, `git diff Brewfile` shows what was installed or removed since the last commit; commit it to keep `setup.sh` in sync.

### Docker and Compose

| Alias | Expansion / behavior |
| --- | --- |
| `d` | `docker` |
| `ds` | `docker ps -a`, formatted as Names / Image / Status |
| `dr` | `docker restart` |
| `dv` | `docker volume ls` |
| `dsp` | `docker system prune` (volumes are kept) |
| `dcu` | `docker compose -f compose.yaml up -d --build --pull always` |
| `dcd` | `docker compose down` |
| `dcs` | `docker compose ps -a`, formatted as Name / Image / Status |

### SSH destinations

`csp`, `csd` and `csb` run `ssh <alias>`. The hosts are defined in `~/.ssh/config.local` (see [Setup](#setup)), so `ssh`, `scp` and their completion know them too.

## Shell features

### Environment, history and completion

| Feature | Configuration |
| --- | --- |
| Homebrew | `/opt/homebrew` or `/usr/local`, whichever exists; its `bin` and `sbin` come before system paths, its completions are in `fpath`. Set without running `brew shellenv`, so it costs nothing at startup |
| Node.js | `N_PREFIX=~/.n` (exported); `~/.n/bin` comes first in `PATH`, so `n` installs without `sudo` |
| Editor | `EDITOR=nvim` (exported) |
| Duplicates | `typeset -U path fpath` keeps entries unique |
| History | 1,000,000 lines kept in memory and saved to `~/.zsh_history`, shared across open shells; repeated commands are deduplicated and commands starting with a space are not saved |
| Completion | Menu selection with `h` / `j` / `k` / `l`. The completion cache is reused for speed and rebuilt once a day, so new completions appear within a day (or delete `~/.zcompdump` to rebuild now) |
| Command line | Vi mode (`bindkey -v`, `KEYTIMEOUT=1`); bar cursor when inserting, block cursor in command mode |
| Other | `globdots` (globs match dotfiles), `NO_BEEP` |

### Prompt and Git status

The left prompt is `%~ > `. Before each prompt, `git-status-cli` reads `git status -sb` and the latest stash entry and fills the right prompt:

| Marker | Meaning |
| --- | --- |
| `λ:<branch>` | Current branch |
| `<` / `>` | Behind / ahead of upstream |
| `a` / `m` / `d` / `r` | Added / modified / deleted / renamed files |
| `=` | Merge conflict (`UU`) |
| `u` | Untracked files |
| `s` | A stash entry exists |

## Git configuration and aliases

Defined in [.gitconfig](.gitconfig). Prefix the aliases with `git` or `g`.

### Defaults

| Setting | Behavior |
| --- | --- |
| Identity | `Daniil Tokarchuk <daniil.v.tokarchuk@gmail.com>` |
| Signing | Every commit is signed with SSH key `~/.ssh/ed.pub` |
| Editor, diff and merge tools | `nvim` / `nvimdiff`, no merge backups |
| Diffs and conflicts | `histogram` diff algorithm; `zdiff3` conflict markers show the common base |
| Rerere | Remembers how conflicts were resolved and reapplies it |
| Fetch / push / pull | Prune stale branches / set upstream automatically / rebase with automatic stash |
| Line endings | `autocrlf=input` |
| New repositories | Default branch `main` |

### Aliases

| Group | Aliases |
| --- | --- |
| Basics | `h` help, `d` diff, `f` fetch, `b` branch, `s` status, `i` init, `l` log, `cl` clone, `ch` cherry-pick, `rsu` remote set-url origin |
| Checkout | `co`, `cob` (-b), `cos` staging, `com` main, `cod` dev |
| Submodules | `sm`, `smfe` foreach, `smu` update --remote --merge |
| Stage and commit | `a`, `ap` (-p), `c` commit, `ca` amend, `can` amend --no-edit |
| Push and pull | `p`, `pn` (--no-verify), `pf` (--force-with-lease), `pfn`, `pl` |
| Combined | `cp` commit+push, `canpf` / `capf` amend+force-push, `ac` / `aca` / `acan` / `acp` / `acanpf` / `acapf` stage everything first |
| Rebase | `ri`, `rim` / `ris` / `rid` onto main / staging / dev, `ra` abort, `rc` continue |
| Restore and reset | `r` restore, `rs` restore --staged, `rss` reset --soft, `rev` revert |
| Stash | `sk` (-u), `sp` pop, `sd` drop, `sl` list |
| Index | `uiau` / `uinau` (no-)assume-unchanged |
| Clean | `xu` untracked, `xi` ignored, `xui` both |

The `ac*` aliases stage from the repository root, even in a subdirectory.

### Branch synchronization

`g rpf <target> <base>` pulls `<base>`, pulls `<target>`, rebases the target onto the base and force-pushes it with `--no-verify`. Shortcuts: `rms` (main onto staging), `rds`, `rsd`, `rdm`, `rsm`, `rmd`, named target-then-base.

## Neovim

[nvim.lua](nvim.lua): two-space indentation, relative line numbers, system clipboard, persistent undo, `Ctrl+D` / `Ctrl+U` move 10 lines. lazy.nvim installs itself on first start.

| Shortcut | Mode | Action |
| --- | --- | --- |
| `?` | Normal | Clear search highlighting |
| `U` | Normal | Redo |
| `c` | Normal / Visual | Toggle comments (Neovim's built-in `gcc` / `gc`) |
| `t` | Normal | Toggle the nvim-tree file tree |
| `Space` `f` | Normal | Telescope live grep (uses `ripgrep`) |
| `Space` `g` | Normal | Telescope find files |

These replace the default `?`, `U`, `c` and `t`. Inside VS Code (`vim.g.vscode`) only the settings and the first three mappings apply.

## macOS preferences

| Preference | Value |
| --- | --- |
| Chrome swipe navigation | Off |
| Tap to click | On |
| Trackpad speed | `3.0` |
| `Command+Shift+F` | Menu item named `Zoom` (window zoom) |
| Dock | No pinned items, autohide, no recents |
| Bottom-right hot corner | None |

## Operational notes

- **Setup clears the Dock** on every run, as intended.
- **Git shortcuts rewrite history or delete files.** Check the alias tables before using unfamiliar abbreviations.
- **Personal values**: Git identity, the key name `~/.ssh/ed`, the repository URL, `~/Projects` paths and the IntelliJ IDEA launcher.
- **Keeping `mac-intel` in sync**: after committing on `mac-silicon`, run `git checkout mac-intel && git restore -SW -s mac-silicon . && git commit` (the files are identical).
