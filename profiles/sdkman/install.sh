# desc: SDKMAN, to install and switch Java and other JVM tools

if [ -s "$HOME/.sdkman/bin/sdkman-init.sh" ]; then
  log "SDKMAN is already installed"
else
  # SDKMAN needs zip and unzip. macOS has both, and mise does not carry them,
  # so on Linux they come from the system package manager.
  if ! has zip || ! has unzip; then
    if ! can_sudo || ! sys_install zip unzip; then
      die "SDKMAN needs zip and unzip. Ask an admin to install them, then run this again."
    fi
  fi
  log "installing SDKMAN"
  # rcupdate=false stops the installer from editing ~/.zshrc. The zshrc file
  # next to this one loads SDKMAN instead.
  run_remote bash "https://get.sdkman.io?rcupdate=false"
fi

log "open a new terminal, then try: sdk list java"
