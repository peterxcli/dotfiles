#!/usr/bin/env bash
# The default profile's script. `mise bootstrap` runs it, from config.toml.
#
# It does what mise cannot declare: get zsh on a machine that has none, make it
# the login shell (or start it from bash where chsh is not allowed), and set up
# Zim. Running it again is safe.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)/lib.sh"

# The shell this user logs in with, as the system has it on record.
login_shell() {
  if is_mac; then
    dscl . -read "/Users/$(id -un)" UserShell | awk '{print $2}'
  else
    getent passwd "$(id -un)" | cut -d: -f7
  fi
}

set_login_shell() {
  local zsh_path=$1
  case "$(login_shell)" in
    */zsh) return 0 ;;
  esac
  # An earlier run could not change the login shell, and made bash hand over
  # to zsh. `mise bootstrap` runs this script every time, so do not ask again.
  if grep -qsF 'DOTFILES_IN_ZSH' "$HOME/.bashrc"; then
    return 0
  fi
  if can_sudo; then
    log "making zsh the login shell"
    if ! grep -qxF "$zsh_path" /etc/shells; then
      echo "$zsh_path" | sudo tee -a /etc/shells >/dev/null
    fi
    if sudo chsh -s "$zsh_path" "$(id -un)"; then
      return 0
    fi
  # Without sudo, chsh only works for a shell in /etc/shells and an account in
  # /etc/passwd. Accounts on shared servers often come from LDAP instead.
  elif grep -qxF "$zsh_path" /etc/shells &&
    { is_mac || grep -q "^$(id -un):" /etc/passwd; }; then
    log "making zsh the login shell (asks for your password)"
    if chsh -s "$zsh_path"; then
      return 0
    fi
  fi
  start_zsh_from_bash "$zsh_path"
}

# When the login shell cannot be changed, bash stays the login shell and hands
# over to zsh as soon as it starts. Type `bash` inside zsh to get bash back.
start_zsh_from_bash() {
  local zsh_path=$1 rc="$HOME/.bashrc"
  if grep -qsF 'DOTFILES_IN_ZSH' "$rc"; then
    return 0
  fi
  warn "could not change the login shell, so ~/.bashrc now starts zsh for you"
  cat >>"$rc" <<EOF

# Added by dotfiles: the login shell cannot be changed on this machine, so
# start zsh from bash. Remove this block to go back to bash.
if [[ \$- == *i* && -z \${DOTFILES_IN_ZSH:-} && -x $zsh_path ]]; then
  export DOTFILES_IN_ZSH=1 SHELL=$zsh_path
  exec $zsh_path -l
fi
EOF
}

# The system's zsh, or the prebuilt one an earlier run put in ~/.local.
find_zsh() {
  local candidate
  for candidate in /bin/zsh /usr/bin/zsh "$HOME/.local/bin/zsh"; do
    if [ -x "$candidate" ]; then
      echo "$candidate"
      return 0
    fi
  done
  return 1
}

# Use the system's zsh when there is one. Otherwise, with sudo, take it from
# the system package manager. Without sudo, take a prebuilt zsh that needs
# nothing from the system, in ~/.local.
zsh_path="$(find_zsh)" || true
if [ -z "$zsh_path" ] && can_sudo; then
  log "installing zsh with the system package manager"
  sys_install zsh || true
  zsh_path="$(find_zsh)" || true
fi
if [ -z "$zsh_path" ]; then
  log "installing zsh into ~/.local"
  # -e no: leave /etc/shells alone, since that needs sudo.
  run_remote sh https://raw.githubusercontent.com/romkatv/zsh-bin/master/install \
    -q -d "$HOME/.local" -e no
  zsh_path="$HOME/.local/bin/zsh"
  [ -x "$zsh_path" ] || die "the zsh install finished, but $zsh_path is missing"
fi

# zimfw is a single zsh script. It lives in ~/.zim.
if [ ! -s "$HOME/.zim/zimfw.zsh" ]; then
  log "downloading zimfw"
  mkdir -p "$HOME/.zim"
  fetch https://github.com/zimfw/zimfw/releases/latest/download/zimfw.zsh \
    -o "$HOME/.zim/zimfw.zsh"
fi

set_login_shell "$zsh_path"

# Start zsh once, so Zim downloads its modules now and not in your next terminal.
log "setting up Zim modules"
"$zsh_path" -ic exit
