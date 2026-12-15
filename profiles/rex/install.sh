#!/usr/bin/env bash
# The rex profile's script. `mise bootstrap` runs it, from config.rex.toml.
#
# mise does not have Rex, so this uses Superlogical's own downloads: the app on
# macOS, the server package on Linux. Running it again is safe.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd -P)/lib.sh"

# macOS: the app, from the same feed the app uses to update itself.
install_rex_mac() {
  local feed="https://blob.superlogical.com/public/rex-app/stable/appcast.xml"
  local url tmp ok=1
  url="$(fetch "$feed" |
    grep -oE 'url="https://blob\.superlogical\.com/[^"]+\.dmg"' |
    head -n 1 | cut -d'"' -f2)" || true
  if [ -z "$url" ]; then
    die "could not find the Rex download. Get it from https://www.superlogical.com/rex/download"
  fi

  tmp="$(mktemp -d)"
  log "downloading $url"
  fetch --progress-bar -o "$tmp/Rex.dmg" "$url"
  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$tmp/mnt" "$tmp/Rex.dmg"
  # Only install an app that Gatekeeper accepts: signed and notarized by Apple.
  if spctl --assess --type execute "$tmp/mnt/Rex.app"; then
    cp -R "$tmp/mnt/Rex.app" /Applications/
    ok=0
  fi
  hdiutil detach -quiet "$tmp/mnt"
  rm -rf "$tmp"
  if [ "$ok" -ne 0 ]; then
    die "the downloaded Rex.app did not pass the Gatekeeper check, so I did not install it"
  fi
}

if is_mac; then
  if [ -d /Applications/Rex.app ]; then
    log "Rex is already installed"
  else
    install_rex_mac
  fi
  # The app starts its own server the first time it opens.
  open -a Rex
  where="in a Rex terminal"
else
  # Without sudo, rex lands in ~/.local/bin.
  PATH="$HOME/.local/bin:$PATH"
  if ! has rex; then
    if can_sudo; then
      log "installing Rex from Superlogical's package repo"
      run_remote sh https://pkgs.superlogical.com/rex/install.sh
    else
      log "installing Rex into ~/.local/bin, since you have no sudo here"
      run_remote sh https://pkgs.superlogical.com/rex/install.sh --user
    fi
  fi
  # Start the server at boot and keep it running. Runs as you, not as root.
  # This needs systemd for your account, which some shared servers turn off.
  if ! rex server install; then
    warn "could not set the Rex server up to start at boot. Start it by hand: rex server start"
  fi
  where="here"
fi

# Signing in to Tailscale needs a browser, so it stays a manual step. Never put
# a Tailscale auth key in this repo.
log "to reach this server over Tailscale, run this $where:"
log "    rex server tailscale on"
log "then check it with: rex server status"
