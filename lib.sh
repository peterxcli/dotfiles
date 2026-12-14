# Shared helpers. install.sh sources this file, so every profile can use them.
# Keep it working on bash 3.2, which is what macOS ships.

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die() {
  printf '\033[1;31merror:\033[0m %s\n' "$*" >&2
  exit 1
}

has() { command -v "$1" >/dev/null 2>&1; }
is_mac() { [ "$(uname -s)" = Darwin ]; }
is_linux() { [ "$(uname -s)" = Linux ]; }

# Download over HTTPS only, and fail on an HTTP error instead of saving the
# error page.
fetch() { curl --proto '=https' --tlsv1.2 -fsSL "$@"; }

# run_remote <shell> <url> [args...]
# Download a vendor's install script completely, then run it. Piping curl
# straight into a shell can run half a script when the connection drops.
run_remote() {
  local shell=$1 url=$2 tmp status=0
  shift 2
  tmp="$(mktemp)"
  fetch "$url" -o "$tmp"
  "$shell" "$tmp" "$@" || status=$?
  rm -f "$tmp"
  return "$status"
}

# -------------------------------------------------------------------- mise

# mise installs tools into your home directory. It works the same on macOS
# and Linux, and never needs sudo.

# The oldest mise that can install every tool these profiles ask for. Older
# ones take some of the AI tools from npm, which needs Node on the machine.
MISE_MIN_VERSION=2026.8.0

# version_at_least <have> <want>
# Compares dotted version numbers: version_at_least 2026.12.7 2026.8.0
version_at_least() {
  local IFS=. i
  local have=($1) want=($2)
  for i in 0 1 2; do
    if [ "${have[$i]:-0}" -gt "${want[$i]:-0}" ]; then return 0; fi
    if [ "${have[$i]:-0}" -lt "${want[$i]:-0}" ]; then return 1; fi
  done
  return 0
}

# True when the mise on PATH is new enough.
mise_is_current() {
  local version
  has mise || return 1
  # Prints something like "2026.12.7 linux-x64 (2026-12-10)".
  version="$(mise --version 2>/dev/null)" || return 1
  version_at_least "${version%%[!0-9.]*}" "$MISE_MIN_VERSION"
}

ensure_mise() {
  local shims="${MISE_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/mise}/shims"
  # mise itself lives in ~/.local/bin. Tools it installed are found through
  # its shims folder.
  export PATH="$shims:$HOME/.local/bin:$PATH"
  export MISE_YES=1
  if mise_is_current; then
    return 0
  fi
  if has mise; then
    # For example a system-wide mise that only an admin can update. The new
    # one goes in ~/.local/bin, which comes first on PATH.
    log "the mise on this machine is older than $MISE_MIN_VERSION, so installing a newer one in ~/.local/bin"
  else
    log "installing mise"
  fi
  MISE_INSTALL_HELP=0 run_remote sh https://mise.run
  # Forget where bash found the old mise.
  hash -r
  if ! mise_is_current; then
    die "mise finished installing, but ~/.local/bin/mise is missing or still too old"
  fi
}

# mise_tool <command> [tool]
# Install a tool with mise, unless its command is already on this machine.
# Give the tool name when it differs: mise_tool agy antigravity-cli
mise_tool() {
  local cmd=$1 tool=${2:-$1}
  if has "$cmd"; then
    return 0
  fi
  log "installing $tool with mise"
  mise use --global "$tool"
}

# ------------------------------------------------------------- The system

# True when this user can run sudo. Asks for the password at most once, and
# remembers the answer for the rest of the run.
can_sudo() {
  if [ -z "${CAN_SUDO:-}" ]; then
    if has sudo && { sudo -n true 2>/dev/null || sudo -v; }; then
      CAN_SUDO=yes
    else
      CAN_SUDO=no
    fi
    export CAN_SUDO
  fi
  [ "$CAN_SUDO" = yes ]
}

# sys_install zsh
# Install with the system package manager, for the few things mise does not
# have. Linux only, and needs sudo. Fails when it does not know the manager.
sys_install() {
  if has apt-get; then
    sudo apt-get update -qq && sudo apt-get install -y "$@"
  elif has dnf; then
    sudo dnf install -y "$@"
  elif has pacman; then
    sudo pacman -S --needed --noconfirm "$@"
  else
    return 1
  fi
}

# ---------------------------------------------------------------- Profiles

# Print every profile with the "# desc:" line from its install.sh.
list_profiles() {
  local dir name desc
  for dir in "$DOTFILES"/profiles/*/; do
    name="$(basename "$dir")"
    desc="$(sed -n 's/^# desc: //p' "${dir}install.sh" 2>/dev/null | head -n 1)"
    printf '  %-10s %s\n' "$name" "$desc"
  done
}
