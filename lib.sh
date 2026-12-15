# Shared helpers for the scripts under profiles/. Each script sources this file.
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
# Install with the system package manager. Linux only, and needs sudo. Fails
# when it does not know the manager.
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
