#!/usr/bin/env bash
# The sdkman profile's script. `mise bootstrap` runs it, from config.sdkman.toml.
# Running it again is safe.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)/lib.sh"

# SDKMAN's installer refuses to run on bash older than 4. Linux has a newer one.
# On macOS, config.sdkman.toml has mise install one into the Homebrew prefix.
modern_bash() {
  local candidate
  for candidate in bash /opt/homebrew/bin/bash /usr/local/bin/bash; do
    if has "$candidate" && "$candidate" -c '[ "${BASH_VERSINFO[0]}" -ge 4 ]' 2>/dev/null; then
      command -v "$candidate"
      return 0
    fi
  done
  return 1
}

if [ -s "$HOME/.sdkman/bin/sdkman-init.sh" ]; then
  log "SDKMAN is already installed"
else
  # SDKMAN needs zip and unzip. macOS has both. On Linux they come from the
  # system package manager, which needs sudo.
  if ! has zip || ! has unzip; then
    if ! can_sudo || ! sys_install zip unzip; then
      die "SDKMAN needs zip and unzip. Ask an admin to install them, then run this again."
    fi
  fi
  bash4="$(modern_bash)" ||
    die "SDKMAN's installer needs bash 4 or newer, and this machine has none. Install one, then run this again."
  log "installing SDKMAN"
  # rcupdate=false stops the installer from editing ~/.zshrc. The zshrc file
  # next to this one loads SDKMAN instead.
  run_remote "$bash4" "https://get.sdkman.io?rcupdate=false"
fi

log "open a new terminal, then try: sdk list java"
