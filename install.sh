#!/usr/bin/env bash
# Set up a machine from this repo. Works on macOS and Linux.
#
#   ./install.sh              install the default profile
#   ./install.sh ai sdkman    install other profiles when you need them
#   ./install.sh --list       show every profile
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
export DOTFILES
# shellcheck source=lib.sh
source "$DOTFILES/lib.sh"

case "${1:-}" in
  -h | --help)
    sed -n '2,6p' "$DOTFILES/install.sh" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  -l | --list)
    list_profiles
    exit 0
    ;;
esac

if [ "$(id -u)" -eq 0 ]; then
  die "run this as your normal user, not root. It asks for sudo when it needs it."
fi

if [ $# -eq 0 ]; then
  set -- default
fi

# Check every name first, so a typo does not stop a run halfway.
for profile in "$@"; do
  if [[ ! "$profile" =~ ^[a-z0-9][a-z0-9_-]*$ ]] ||
    [ ! -f "$DOTFILES/profiles/$profile/install.sh" ]; then
    die "unknown profile: $profile (see: install.sh --list)"
  fi
done

ensure_mise

for profile in "$@"; do
  log "profile: $profile"
  # A subshell keeps one profile's variables and functions away from the next.
  (source "$DOTFILES/profiles/$profile/install.sh")
done

log "done. Open a new terminal to pick up the changes."
