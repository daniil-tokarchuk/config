# macOS configuration

Personal dotfiles and workstation setup for macOS. Short, fast-starting configs with no frameworks: Zsh, Git, SSH, Neovim and Ghostty, plus an idempotent setup script for applications and macOS preferences.

The same files work on Apple Silicon and Intel. `mac-silicon` is the main branch, and `mac-intel` mirrors it for Intel Macs. `.zshrc` picks the Homebrew prefix at runtime (`/opt/homebrew` or `/usr/local`), and `setup.sh` picks the branch from the CPU.

## Contents

- [Files](#files)
- [Setup](#setup)
- [Shell aliases](#shell-aliases)
- [Shell features](#shell-features)
- [Git configuration and aliases](#git-configuration-and-aliases)
- [Neovim](#neovim)
- [Terminal](#terminal)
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
| [nvim.lua](nvim.lua) | Neovim settings, key mappings, plugins and language servers | `~/.config/nvim/init.lua` |
| [ghostty.conf](ghostty.conf) | Ghostty terminal: theme, font, tabs, drop-down window | `~/.config/ghostty/config.ghostty` |
| [lazygit.yml](lazygit.yml) | Lazygit: icons, opens files in Neovim | Read in place (`LG_CONFIG_FILE`) |
| [lazy-lock.json](lazy-lock.json) | Exact Neovim plugin versions | Read and written in place |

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
| Link the five dotfiles; a real file in the way is first moved to `<name>.bak` | Links are simply refreshed |
| Enable Touch ID for `sudo` in `/etc/pam.d/sudo_local` | The file exists |
| Write the [macOS preferences](#macos-preferences) and restart the Dock and Finder | Never (idempotent) |
| `brew bundle`: install missing, upgrade outdated, adopt apps installed outside Homebrew; then link completions, autoremove and clean up | Already-installed entries; a failing entry is reported and does not stop the script |
| Install the latest LTS Node.js and global `yarn` into `~/.n` with `n` | Node.js or `yarn` exists in `~/.n/bin` |
| Install the Neovim plugins at their locked versions, and the syntax parsers | They are already installed |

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
| `l` | `eza -lA` with icons, folders first |
| `lg` | `lazygit` |
| `o` | Open the current directory in Neovim with the file tree |
| `uds` | Run `.agent/skills/update-submodules/update.sh` in the current repository |

### Editing configuration and maintenance

| Alias | Expansion / behavior |
| --- | --- |
| `uz` | Edit `~/.zshrc`, then reload it |
| `uv` | Edit `~/.config/nvim/init.lua` |
| `ug` | Edit `~/.gitconfig` |
| `us` | Edit `~/Projects/config/setup.sh` |
| `ut` | Edit `~/Projects/config/ghostty.conf`; `Command+Shift+,` in Ghostty reloads it |
| `u` | Update and upgrade everything (`--greedy` includes self-updating casks), autoremove, clean up, then rewrite [Brewfile](Brewfile) from what is installed |

After `u`, `git diff Brewfile` shows what was installed or removed since the last commit; amend it into that commit to keep `setup.sh` in sync.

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
| Editor | `EDITOR=nvim` (exported); man pages open in Neovim too (`MANPAGER`) |
| Fuzzy search | `Ctrl+R` history, `Ctrl+T` files, `Option+C` folders (`fzf`) |
| Suggestions | The rest of a command from history appears in grey; `Right` accepts it |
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
| Editor, diff and merge tools | `nvim`, Neovim's directory diff and `nvimdiff`, no merge backups |
| Diffs and conflicts | `histogram` diff algorithm; `zdiff3` conflict markers show the common base |
| Rerere | Remembers how conflicts were resolved and reapplies it |
| Fetch / push / pull | Prune stale branches / set upstream automatically / rebase with automatic stash |
| Line endings | `autocrlf=input` |
| New repositories | Default branch `main` |

### Aliases

| Group | Aliases |
| --- | --- |
| Basics | `h` help, `d` diff, `dt` side-by-side diff of all changed files in Neovim, `f` fetch, `b` branch, `s` status, `i` init, `l` log, `cl` clone, `ch` cherry-pick, `rsu` remote set-url origin |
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

[nvim.lua](nvim.lua) is a small IDE for the languages used in `~/Projects`: completion with automatic imports, diagnostics, navigation, refactoring, formatting, syntax highlighting, Git, sessions, and running and debugging Java. Databases are left to DataGrip.

Basics: two-space indentation unless the project's `.editorconfig` says otherwise, relative line numbers, system clipboard, persistent undo, `Ctrl+D` / `Ctrl+U` move 10 lines, search ignores case unless it has a capital. `v` without a file reopens the ones that were open in that folder, and a file opens where it was left. While scrolling, the current class and method stay on top. lazy.nvim installs itself and the plugins on first start.

The theme is [Tokyo Night](https://github.com/folke/tokyonight.nvim), as in the terminal. To change it, edit `tokyonight-night` in `nvim.lua` (`-storm`, `-moon` and `-day` also exist) and `theme` in `ghostty.conf`. The status line shows the mode, branch, file and language server.

### File tree

Common folders (`src`, `test`, `config`, `db`, `docs`, …) have their own icons, and chains of single folders such as `com/example/app` take one line. Resize it by dragging its border, or with these keys inside the tree; the width is kept, also after a restart.

| Key | Action |
| --- | --- |
| `<` / `>` | Narrower / wider |
| `=` | Fit the longest name |
| `g?` | All other keys |

### Languages

| Language | Provided by |
| --- | --- |
| Java, Kotlin | [intellij-lsp.nvim](https://github.com/JetBrains/intellij-lsp.nvim), JetBrains' client for `intellij-server`: IntelliJ IDEA's own engine without the IDE |
| TypeScript, JavaScript | `typescript-language-server` with the project's own TypeScript, ESLint, the project's Prettier |
| Python | `ty` (types, navigation), `ruff` (lint, format, imports) |
| Bash, YAML, JSON | `bash-language-server` with `shellcheck`, `yaml-language-server` (schemas for workflows, Compose, …), `vscode-json-language-server` |

### Shortcuts

`Space` is the leader key. No need to remember the rest: press `Space`, `g`, `]` or `[` and pause to see what can follow, or press `Space` `?` to search all shortcuts by description.

| Shortcut | Action |
| --- | --- |
| `?` | Clear search highlighting and extra cursors |
| `U` | Redo |
| `c` | Toggle comments (normal and visual mode) |
| `t` | Toggle the file tree; it follows the current file |
| `Space` `Space` | Search everywhere: files, or `$` open files, `@` symbols in the file, `#` symbols in the project |
| `Space` `f` / `g` / `s` | Find in files (or the selection) / files / symbols (classes, methods) |
| `Space` `,` / `.` | Open files / repeat the last search |
| `Space` `F` | Replace in files, with a preview |
| `s` + text | Jump to visible text by the label that appears; `S` selects a block of code |
| `Ctrl+H` / `J` / `K` / `L` | Move between windows, including the tree |
| `Q` | Add a cursor here (or `Ctrl+Click`); `q=` makes all of them move together |
| `za` | Fold the method or block |
| `yp` / `yr` | Copy the file's full / relative path |
| `Space` `z` | Undo history as a tree |
| `Space` `l` | Lazygit for the current file's repository; `e` opens a file here |
| `Space` `e` | Errors and warnings in the open files; `]d` / `[d` jump between them |
| `gd` / `gri` / `grr` / `grt` | Go to definition / implementation / references / type; `Ctrl+O` goes back |
| `K` | Documentation |
| `gO` | Outline of the file |
| `grn` | Rename everywhere (a Java class takes its file along) |
| `gra` | Code actions: quick fixes, extract, inline, generate, override, … |
| `Space` `o` / `=` | Organize imports / format the file or selection; in TypeScript, format last |
| `]h` / `[h` | Next / previous Git change |
| `Space` `h` / `u` / `a` | Show / undo the Git change under the cursor / annotate with blame |

In insert mode the completion menu opens while typing: `Ctrl+N` / `Ctrl+P` select, `Enter` accepts, `Ctrl+Space` opens it by hand.

`?`, `U`, `c`, `t`, `s`, `S` and `Ctrl+L` replace Neovim's defaults. Inside VS Code (`vim.g.vscode`) only the basics and the first three shortcuts apply.

### Java

| Shortcut | Action |
| --- | --- |
| `Space` `rr` / `rd` | Run / debug the `main` under the cursor |
| `Space` `rt` / `dt` / `rT` | Run / debug the test under the cursor (or its class) / repeat the last test run |
| `Space` `b` / `B` | Breakpoint / conditional breakpoint |
| `Space` `dc` / `dn` / `di` / `do` / `dq` | Continue / step over / into / out / stop |
| `Space` `de` / `dw` / `dv` | Evaluate / watch the expression under the cursor / debug panel |
| `Space` `ts` / `tu` | Subtypes / supertypes |
| `Space` `ci` / `co` | Incoming / outgoing calls |

- **Start**: run `v` in the project (`cdm`, then `v`) or open a file. The server is downloaded once (about 400 MB) and brings its own Java. The first open of a project imports Gradle and indexes, which takes minutes for a monorepo; later ones are ready in seconds, while Gradle is re-imported in the background.
- **Monorepo**: a repository with submodules opens as one project, as in IDEA: a single server covers all its Gradle builds, so search and navigation work across services.
- **License**: `intellij-server` needs an IntelliJ IDEA Ultimate subscription after a 30-day trial. It finds an activated IDEA's license by itself; otherwise run `:IntellijLspLicense`. `nvim.lua` accepts its EULA and turns usage statistics off.
- **Memory**: each project gets its own server, 2-3 GB for a large one. It stops shortly after its last Neovim closes.
- **Status**: the plugin is pre-alpha, so an update can break it. `:checkhealth intellij-lsp` diagnoses it.

### Updating

`:Lazy update` updates the plugins and writes their versions to [lazy-lock.json](lazy-lock.json); amend it into the commit. If an update breaks something, `git restore lazy-lock.json` and `:Lazy restore` go back. `u` updates the language servers from Homebrew.

## Terminal

[ghostty.conf](ghostty.conf) configures [Ghostty](https://ghostty.org): Tokyo Night on a slightly transparent background, the Nerd Font that has the icons, tabs in the title bar, copy on select, and windows, tabs and splits that reopen after a restart. A notification appears when a command longer than 30 seconds ends in a window without focus. iTerm2 stays installed.

Why Ghostty (December 2026, `kitten __benchmark__` on this M4 Pro): it handles the color and cursor codes that Neovim sends at 150 MB/s, against 79-110 for Kitty, 86 for Neovide's terminal and 2 for iTerm2, and has native tabs, splits and a drop-down window. Kitty needs less memory; Neovide animates more smoothly but is only a window for Neovim.

| Shortcut | Action |
| --- | --- |
| ``Ctrl+` `` | Drop-down terminal over any app; macOS asks once for the Accessibility permission |
| `Command+D` / `Command+Shift+D` | Split right / down |
| `Command+Option+arrows` / `Command+Control+arrows` | Move between / resize splits |
| `Command+Shift+Enter` | Zoom the current split |
| `Command+Up` / `Command+Down` | Jump to the previous / next prompt |
| `Command+F` | Search the scrollback |
| `Command+Shift+P` | Command palette |

## macOS preferences

| Preference | Value |
| --- | --- |
| Chrome swipe navigation | Off |
| Tap to click | On |
| Trackpad speed | `3.0` |
| `Command+Shift+F` | Menu item named `Zoom` (window zoom) |
| Key repeat | Fastest, with a short delay; held letters repeat instead of showing the accent popup |
| Window tabs | Always preferred over new windows |
| Finder | Searches the current folder, shows the path and status bars, no warning when changing a file extension |
| Dock | No pinned items, autohide, no recents |
| Bottom-right hot corner | None |

## Operational notes

- **Setup clears the Dock** on every run, as intended.
- **Git shortcuts rewrite history or delete files.** Check the alias tables before using unfamiliar abbreviations.
- **Personal values**: Git identity, the key name `~/.ssh/ed`, the repository URL and `~/Projects` paths.
- **One commit per branch**: this is a personal repository, so its history is not kept. Never add a second commit; always amend the last one and force-push: `git commit -a --amend --no-edit && git push --force-with-lease`.
- **Keeping `mac-intel` in sync**: after amending `mac-silicon`, run `git checkout mac-intel && git restore -SW -s mac-silicon . && git commit --amend --no-edit && git push --force-with-lease && git checkout mac-silicon` (the files are identical).
