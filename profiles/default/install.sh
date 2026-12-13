# desc: zsh as the login shell, Zim with autosuggestions, zoxide, fzf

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

# Without Homebrew, put the same three tools in your home directory:
# ~/.zim/zimfw.zsh, and zoxide and fzf in ~/.local/bin.
install_tools_in_home() {
  mkdir -p "$HOME/.local/bin" "$HOME/.zim"
  PATH="$HOME/.local/bin:$PATH"

  if [ ! -s "$HOME/.zim/zimfw.zsh" ]; then
    log "downloading zimfw"
    fetch https://github.com/zimfw/zimfw/releases/latest/download/zimfw.zsh \
      -o "$HOME/.zim/zimfw.zsh"
  fi

  if ! has zoxide; then
    log "installing zoxide"
    run_remote sh https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh
  fi

  # The shell config needs `fzf --zsh`, which older system packages lack.
  if ! fzf --zsh >/dev/null 2>&1; then
    log "installing fzf"
    if [ ! -d "$HOME/.fzf" ]; then
      git clone --quiet --depth 1 https://github.com/junegunn/fzf.git "$HOME/.fzf"
    fi
    "$HOME/.fzf/install" --bin
    ln -sf "$HOME/.fzf/bin/fzf" "$HOME/.local/bin/fzf"
  fi
}

# ~/.zshrc stays a normal file on this machine, with one line that loads this
# repo. Whatever other installers (or you) add to it never reaches git.
install_zshrc() {
  local rc="$HOME/.zshrc" backup
  local line="source \"$DOTFILES/zshrc\""
  if [ -f "$rc" ] && grep -qF "$line" "$rc"; then
    return 0
  fi
  if [ -e "$rc" ] || [ -L "$rc" ]; then
    backup="$rc.backup.$(date +%Y%m%d-%H%M%S)"
    mv "$rc" "$backup"
    warn "moved your old ~/.zshrc to $backup. Copy back anything you still need."
  fi
  cat >"$rc" <<EOF
# Shared config, from the dotfiles repo.
$line

# Settings for this machine only go below. This file is not in git, so it is
# the right place for secrets and work-only config.
EOF
  log "wrote $rc"
}

# Use the system zsh when there is one. Otherwise get it from brew, or without
# brew, a prebuilt zsh that needs nothing from the system, in ~/.local.
zsh_path=""
for candidate in /bin/zsh /usr/bin/zsh "$HOME/.local/bin/zsh"; do
  if [ -x "$candidate" ]; then
    zsh_path=$candidate
    break
  fi
done
if [ -z "$zsh_path" ]; then
  if have_brew; then
    brew_install zsh
    zsh_path="$(brew --prefix)/bin/zsh"
  else
    log "installing zsh into ~/.local"
    # -e no: leave /etc/shells alone, since that needs sudo.
    run_remote sh https://raw.githubusercontent.com/romkatv/zsh-bin/master/install \
      -q -d "$HOME/.local" -e no
    zsh_path="$HOME/.local/bin/zsh"
    [ -x "$zsh_path" ] || die "the zsh install finished, but $zsh_path is missing"
  fi
fi

if have_brew; then
  brew_install zimfw zoxide fzf
else
  install_tools_in_home
fi
set_login_shell "$zsh_path"
install_zshrc

# Start zsh once, so Zim downloads its modules now and not in your next terminal.
log "setting up Zim modules"
"$zsh_path" -ic exit
