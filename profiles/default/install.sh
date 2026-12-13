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
  log "making zsh the login shell (asks for sudo)"
  if ! grep -qxF "$zsh_path" /etc/shells; then
    echo "$zsh_path" | sudo tee -a /etc/shells >/dev/null
  fi
  if ! sudo chsh -s "$zsh_path" "$(id -un)"; then
    warn "could not change the login shell. Run this yourself: chsh -s $zsh_path"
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

# Use the system zsh when there is one. Otherwise get it from brew.
zsh_path=""
for candidate in /bin/zsh /usr/bin/zsh; do
  if [ -x "$candidate" ]; then
    zsh_path=$candidate
    break
  fi
done
if [ -z "$zsh_path" ]; then
  brew_install zsh
  zsh_path="$(brew --prefix)/bin/zsh"
fi

brew_install zimfw zoxide fzf
set_login_shell "$zsh_path"
install_zshrc

# Start zsh once, so Zim downloads its modules now and not in your next terminal.
log "setting up Zim modules"
"$zsh_path" -ic exit
