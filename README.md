# dotfiles

My setup for a new Mac or Linux machine, run by [mise](https://mise.jdx.dev).

This repo is a mise config. `mise bootstrap` reads it and sets the machine up.
It works in **profiles**, so each machine only gets what it needs.

## Quick start

```sh
curl https://mise.run | sh
~/.local/bin/mise bootstrap --adopt peterxcli/dotfiles
```

The first line installs mise into `~/.local/bin`. It needs no `sudo`.

The second line clones this repo to `~/.config/mise`, where it becomes mise's
own config, and applies the `default` profile. Open a new terminal when it
finishes. From then on, `mise` is on your `PATH`.

## Profiles

| Profile   | What you get |
|-----------|--------------|
| `default` | zsh as the login shell, [Zim](https://zimfw.sh) with autosuggestions, zoxide with `cd` pointing at `z`, fzf |
| `ai`      | Claude Code (`claude`), Antigravity (`agy`), Codex (`codex`), each starting in its auto mode |
| `sdkman`  | [SDKMAN](https://sdkman.io) for Java and other JVM tools |
| `rex`     | [Rex](https://www.superlogical.com/rex), with its server running |

Every machine gets `default`. Turn the others on per machine:

```sh
mise -E ai bootstrap --save-env
mise -E ai,sdkman,rex bootstrap --save-env
```

`-E` lists every extra profile this machine should have. `--save-env` remembers
the list, so later runs need no `-E`. It is kept in
`~/.config/mise/miserc.local.toml`, which git ignores.

## Everyday commands

```sh
mise bootstrap --update     # pull this repo, then apply what changed
mise bootstrap --dry-run    # show what a run would change
mise bootstrap status       # show what is applied on this machine
mise upgrade                # update the tools
```

Running `mise bootstrap` again is safe. It skips what already matches.

## Tools

Each profile lists its tools under `[tools]`, and mise installs them into your
home directory.

- **A tool for every machine:** run `mise use -g ripgrep`. That adds it to
  `~/.config/mise/config.toml`. Commit and push it from `~/.config/mise`.
- **A tool for this machine only:** put it in
  `~/.config/mise/config.local.toml`, which git ignores:

  ```toml
  [tools]
  ripgrep = "latest"
  ```

mise installs its own copy of every tool a profile lists, even when the machine
already has one from somewhere else. mise's copy comes first on `PATH`.

### AI tools start in auto mode

The `ai` profile makes each tool's "approve for me" mode the default. A
reviewer approves routine actions for you and still stops on risky ones. It is
not the "skip all permissions" switch.

| Tool | Setting | File |
|---|---|---|
| Claude Code | `permissions.defaultMode` is `"auto"` | `~/.claude/settings.json` |
| Antigravity | `agentMode` is `"auto"` | `~/.gemini/antigravity-cli/settings.json` |
| Codex | `approvals_reviewer` is `"auto_review"` | `~/.codex/config.toml` |

mise only fills in a setting the file does not have yet. A mode you already
picked on a machine is left alone. To approve by hand again, change the value
in the file: `"default"` for Claude Code, `""` for Antigravity, `"user"` for
Codex.

## How it fits together

```
config.toml             the default profile
config.<name>.toml      one file for each extra profile
zshrc                   loads each profile's shell config
lib.sh                  helpers for the scripts
profiles/<name>/        a profile's own files: shell config, scripts, settings
```

mise does most of the work from the `.toml` files: it installs tools and edits
config files. A few things it cannot declare, so three short scripts cover
them: getting zsh and Zim, installing SDKMAN, and installing Rex.

Your `~/.zshrc` stays a normal file on each machine. mise adds one block to it:

```zsh
# >>> mise:dotfiles >>> managed by mise — do not edit between markers
source "$HOME/.config/mise/zshrc"
# <<< mise:dotfiles <<<
```

Everything outside the markers is yours. Other installers like to append lines
to `~/.zshrc`, and you may keep secrets there. Both stay on the machine and
never show up in git.

## Add a profile

1. Add `config.node.toml`:

   ```toml
   # The node profile: Node.js and pnpm.
   [tools]
   node = "lts"
   pnpm = "latest"
   ```

2. If the profile needs shell config, add `profiles/node/zshrc`. It is loaded
   on every machine, even one without the profile. So check that the tool
   exists before you use it:

   ```zsh
   if (( $+commands[pnpm] )); then
     alias p=pnpm
   fi
   ```

3. Turn it on: `mise -E node bootstrap --save-env`.

A profile file can also edit config files with `[dotfiles]`, as `config.ai.toml`
does. Or it can run a script with `[bootstrap.hooks.final]`, as
`config.rex.toml` does. The [mise bootstrap docs](https://mise.jdx.dev/bootstrap.html)
list everything a file can declare.

To add something to every machine, put it in `config.toml`.

## This repo is public

Rules for anything committed here:

- No passwords, tokens, auth keys or private keys.
- No real hostnames, IP addresses, tailnet names or work-only config.
- No config folders copied whole from `~/.config`. Tools keep login tokens there.
- Use `$HOME`, not a path with a username in it.

`~/.config/mise` is a checkout of this repo. So never put a token in
`config.toml`, for example under `[env]`. Machine-only settings and secrets go
in `~/.config/mise/config.local.toml` or at the bottom of `~/.zshrc`. Neither
is in git.

Sign-ins (Tailscale, Claude, GitHub) are done by hand after the setup.

## What it downloads and runs

mise downloads each tool from that tool's own release page. Apart from those,
these are the only scripts and apps fetched from the internet. Each one comes
from the vendor, over HTTPS:

| When | From |
|---|---|
| Quick start | The mise installer from `mise.run`. It checks the download against a checksum. |
| `default` profile | `zimfw.zsh` from `github.com/zimfw/zimfw` |
| `default` profile, Linux with no zsh and no sudo | zsh from `github.com/romkatv/zsh-bin` |
| `sdkman` profile | `get.sdkman.io`. On macOS, mise also installs a current bash from Homebrew's bottles, because the installer needs bash 4 or newer. |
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

- The `sdkman` profile needs `zip` and `unzip`. Without sudo, it stops with a
  message when they are missing.
- Rex on Linux is the server only. Without sudo, `rex` goes to `~/.local/bin`.
- mise asks GitHub for release versions. On a shared server that can hit
  GitHub's rate limit. If it does, set `GITHUB_TOKEN` and run again.

## On a machine that is not new

- **`~/.config/mise` already exists.** mise will not clone over it. Move it
  aside first, then copy back what you still need.
- **`~/.zshrc` already has its own setup.** mise only adds its block at the
  end. Remove the old framework lines yourself, or they run as well.
- **The machine used the older `install.sh` version of this repo.** Run the
  quick start. Then delete the old `source ".../.dotfiles/zshrc"` line from
  `~/.zshrc`, and delete `~/.dotfiles`.
