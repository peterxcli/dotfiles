# dotfiles

A small setup script for a new Mac or Linux machine.

It installs things in **profiles**, so each machine only gets what it needs.
Almost everything comes from [Homebrew](https://brew.sh), on Linux too.

## Quick start

```sh
git clone https://github.com/peterxcli/dotfiles ~/.dotfiles
~/.dotfiles/install.sh
```

That installs the `default` profile. Open a new terminal when it finishes.

Add other profiles when you need them:

```sh
dotfiles ai             # same as ~/.dotfiles/install.sh ai
dotfiles sdkman rex     # several at once
dotfiles --list         # show every profile
```

Running a profile again is safe. It skips what is already installed.

## Profiles

| Profile   | What you get |
|-----------|--------------|
| `default` | zsh as the login shell, [Zim](https://zimfw.sh) with autosuggestions, zoxide with `cd` pointing at `z`, fzf |
| `ai`      | Claude Code (`claude`), Antigravity (`agy`), Codex (`codex`), each starting in its auto mode |
| `sdkman`  | [SDKMAN](https://sdkman.io) for Java and other JVM tools |
| `rex`     | [Rex](https://www.superlogical.com/rex), with its server running |

### AI tools start in auto mode

The `ai` profile makes each tool's "approve for me" mode the default. A
reviewer approves routine actions for you and still stops on risky ones. It is
not the "skip all permissions" switch.

| Tool | Setting | File |
|---|---|---|
| Claude Code | `permissions.defaultMode` is `"auto"` | `~/.claude/settings.json` |
| Antigravity | `agentMode` is `"auto"` | `~/.gemini/antigravity-cli/settings.json` |
| Codex | `approvals_reviewer` is `"auto_review"` | `~/.codex/config.toml` |

A mode you already picked on a machine is left alone. To approve by hand again,
change the value in the file: `"default"` for Claude Code, `""` for Antigravity,
`"user"` for Codex.

## How it fits together

```
install.sh              the entry point
lib.sh                  helpers every profile can use
zshrc                   loads each profile's shell config
profiles/<name>/
  install.sh            what the profile installs
  zshrc                 shell config for it (optional)
```

Your `~/.zshrc` is a normal file with one line in it:

```zsh
source "$HOME/.dotfiles/zshrc"
```

It is not a symlink into this repo. Other installers like to append lines to
`~/.zshrc`, and you may keep secrets there. Both stay on the machine and never
show up in git.

## Add a profile

1. Make a folder: `profiles/node/`.
2. Add `profiles/node/install.sh`. Start it with a `# desc:` line, which is what
   `--list` prints:

   ```bash
   # desc: Node.js and pnpm
   brew_install node pnpm
   ```

3. If the profile needs shell config, add `profiles/node/zshrc`.

A profile's `zshrc` is loaded on every machine, even one where the profile was
never installed. So check that the tool exists before you use it:

```zsh
if (( $+commands[pnpm] )); then
  alias p=pnpm
fi
```

Helpers from `lib.sh`:

| Helper | What it does |
|---|---|
| `brew_install a b` | Installs the formulae that are missing |
| `brew_cask a b` | The same, for casks |
| `have_brew` | False on a machine without Homebrew (see [Without sudo](#without-sudo)) |
| `has cmd` | True when `cmd` is on `PATH` |
| `is_mac`, `is_linux` | Which system this is |
| `run_remote sh URL` | Downloads a vendor's install script over HTTPS, then runs it |
| `log`, `warn`, `die` | Messages |

To add something to every machine, put it in `profiles/default/`.

## This repo is public

Rules for anything committed here:

- No passwords, tokens, auth keys or private keys.
- No real hostnames, IP addresses, tailnet names or work-only config.
- No config folders copied whole from `~/.config`. Tools keep login tokens there.
- Use `$HOME`, not a path with a username in it.

Machine-specific settings go at the bottom of `~/.zshrc`. Sign-ins (Tailscale,
Claude, GitHub) are done by hand after the install.

## What it downloads and runs

Apart from Homebrew packages, these are the only scripts and apps fetched from
the internet. Each one comes from the vendor, over HTTPS:

| When | From |
|---|---|
| Homebrew is missing | `raw.githubusercontent.com/Homebrew/install` |
| No sudo on Linux | zsh from `github.com/romkatv/zsh-bin` when the machine has none, `zimfw.zsh` from `github.com/zimfw/zimfw`, the zoxide installer from `raw.githubusercontent.com/ajeetdsouza/zoxide`, and fzf from `github.com/junegunn/fzf` |
| `sdkman` profile | `get.sdkman.io` |
| `rex` profile, Linux | `pkgs.superlogical.com/rex/install.sh` |
| `rex` profile, macOS | The Rex app from `blob.superlogical.com`. It is installed only if it passes the macOS Gatekeeper check. |

## Without sudo

On a Linux machine where you cannot run `sudo`, such as a shared server,
Homebrew cannot be installed. The `default` profile still works there:

- zimfw goes to `~/.zim`, and zoxide and fzf go to `~/.local/bin`.
- If the machine has no zsh, a prebuilt one from
  [zsh-bin](https://github.com/romkatv/zsh-bin) goes to `~/.local`.
- If the login shell cannot be changed, the script adds a few lines to
  `~/.bashrc` that start zsh from bash. Remove them to go back to bash.

The `rex` profile works too, and puts `rex` in `~/.local/bin`. The `ai` profile
needs Homebrew and stops with a message. So does `sdkman`, unless the machine
already has `zip` and `unzip`.

To skip Homebrew on a machine where you do have sudo:

```sh
DOTFILES_NO_BREW=1 ~/.dotfiles/install.sh
```

## Linux notes

- Homebrew needs a compiler, git and curl before it can install. The script
  gets those with `apt`, `dnf` or `pacman`, and asks for `sudo`. Everything
  after that comes from brew.
- If the machine has no zsh, brew installs it, and the script adds it to
  `/etc/shells` so it can be the login shell.
- Rex on Linux is the server only. There is no Linux desktop app yet.
