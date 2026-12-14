# dotfiles

A small setup script for a new Mac or Linux machine.

It installs things in **profiles**, so each machine only gets what it needs.
Tools come from [mise](https://mise.jdx.dev), which installs into your home
directory and never needs `sudo`.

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

## Tools come from mise

The first run installs mise into `~/.local/bin`. After that it is yours to use:

```sh
mise use -g ripgrep     # add a tool on this machine
mise upgrade            # update the tools
mise ls                 # see what is installed
```

mise keeps its list in `~/.config/mise/config.toml`. That file stays on the
machine and is not part of this repo.

A tool that is already on a machine is left as it is, whoever installed it. So
a Claude Code from its own installer is not replaced by a second copy.

The same goes for mise itself, with one exception. A mise older than 2026.8
cannot install the AI tools, so a newer copy goes in `~/.local/bin` and is used
first. The old one stays where it is.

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
   mise_tool node
   mise_tool pnpm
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
| `mise_tool cmd [tool]` | Installs a tool with mise, unless `cmd` is already on the machine. Give the tool name when it differs: `mise_tool agy antigravity-cli` |
| `sys_install pkg` | Installs with `apt`, `dnf` or `pacman`, for the few things mise does not have. Linux only, needs sudo |
| `can_sudo` | True when you can run `sudo` on this machine |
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

mise downloads each tool from that tool's own release page. Apart from those,
these are the only scripts and apps fetched from the internet. Each one comes
from the vendor, over HTTPS:

| When | From |
|---|---|
| mise is missing | The mise installer from `mise.run`. It checks the download against a checksum. |
| `default` profile | `zimfw.zsh` from `github.com/zimfw/zimfw` |
| `default` profile, Linux with no zsh and no sudo | zsh from `github.com/romkatv/zsh-bin` |
| `sdkman` profile | `get.sdkman.io` |
| `rex` profile, Linux | `pkgs.superlogical.com/rex/install.sh` |
| `rex` profile, macOS | The Rex app from `blob.superlogical.com`. It is installed only if it passes the macOS Gatekeeper check. |

## Linux, with or without sudo

Tools install the same way everywhere, so a shared server where you cannot run
`sudo` works like any other machine. zsh is the one thing mise does not have:

- If the machine has zsh, the script uses it.
- If not, and you have sudo, zsh comes from `apt`, `dnf` or `pacman`.
- If not, and you have no sudo, a prebuilt zsh from
  [zsh-bin](https://github.com/romkatv/zsh-bin) goes to `~/.local`.
- If the login shell cannot be changed, the script adds a few lines to
  `~/.bashrc` that start zsh from bash. Remove them to go back to bash.

Other notes:

- Ubuntu's system zshrc sets up completion on its own, and Zim then warns in
  every new terminal. The script adds `skip_global_compinit=1` to `~/.zshenv`
  to stop that.
- The `sdkman` profile needs `zip` and `unzip`. Without sudo, it stops with a
  message when they are missing.
- Rex on Linux is the server only. Without sudo, `rex` goes to `~/.local/bin`.
- mise asks GitHub for release versions. On a shared server that can hit
  GitHub's rate limit. If it does, set `GITHUB_TOKEN` and run again.

## Coming from the Homebrew version

Earlier versions of this repo installed tools with Homebrew. A machine set up
that way keeps working after a `git pull`: Homebrew stays on `PATH`, and the
tools it installed are still used.

Run `dotfiles` again to get mise. It only installs what the machine does not
have, so nothing is installed twice.
