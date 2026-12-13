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

# ---------------------------------------------------------------- Homebrew

# Put an existing Homebrew on PATH for this run.
load_brew() {
  local b
  if has brew; then
    return 0
  fi
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    if [ -x "$b" ]; then
      eval "$("$b" shellenv)"
      return 0
    fi
  done
  return 1
}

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

# True when this run installs through Homebrew. False on a Linux machine
# where you have no sudo (a shared server, say), or with DOTFILES_NO_BREW=1.
# There, profiles install into your home directory, or stop with a message.
have_brew() { [ "${USE_BREW:-yes}" = yes ]; }

# Install Homebrew when it is missing.
ensure_brew() {
  export USE_BREW=yes
  if [ -n "${DOTFILES_NO_BREW:-}" ]; then
    USE_BREW=no
    log "DOTFILES_NO_BREW is set, so installing into your home directory"
    return 0
  fi
  if load_brew; then
    return 0
  fi
  # Homebrew on Linux lives in /home/linuxbrew, which only sudo can create.
  if is_linux && ! can_sudo; then
    USE_BREW=no
    warn "you have no sudo here, so Homebrew cannot be installed. Installing into your home directory instead."
    return 0
  fi
  log "installing Homebrew"
  if is_linux; then
    linux_prereqs
  fi
  run_remote /bin/bash https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh
  if ! load_brew; then
    die "Homebrew finished installing, but brew is not in any of the usual places"
  fi
}

# Homebrew on Linux needs a compiler, git and curl from the system package
# manager. This is the only step that does not go through brew.
linux_prereqs() {
  local pkgs
  if has gcc && has git && has curl && has file; then
    return 0
  fi
  log "installing the build tools Homebrew needs (asks for sudo)"
  if has apt-get; then
    sudo apt-get update
    sudo apt-get install -y build-essential procps curl file git
  elif has dnf; then
    pkgs="gcc gcc-c++ make procps-ng file git"
    # Some images ship curl-minimal, which conflicts with the curl package.
    has curl || pkgs="$pkgs curl"
    # shellcheck disable=SC2086
    sudo dnf install -y $pkgs
  elif has pacman; then
    sudo pacman -S --needed --noconfirm base-devel procps-ng curl file git
  else
    die "install gcc, git, curl and file with your package manager, then run this again"
  fi
}

# brew_install fzf zoxide       install the formulae that are missing
# brew_cask claude-code codex   same, for casks
brew_install() { _brew_each --formula "$@"; }
brew_cask() { _brew_each --cask "$@"; }

_brew_each() {
  local kind=$1 pkg
  shift
  if ! have_brew; then
    die "$* comes from Homebrew, which this machine does not have. Ask an admin to install it, or install it yourself under ~/.local."
  fi
  for pkg in "$@"; do
    if brew list "$kind" "$pkg" >/dev/null 2>&1; then
      continue
    fi
    log "brew install $kind $pkg"
    brew install "$kind" "$pkg"
  done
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
