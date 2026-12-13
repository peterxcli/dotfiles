# desc: SDKMAN, to install and switch Java and other JVM tools

if [ -s "$HOME/.sdkman/bin/sdkman-init.sh" ]; then
  log "SDKMAN is already installed"
else
  # SDKMAN needs zip and unzip. macOS has both.
  if is_linux; then
    if ! has zip; then brew_install zip; fi
    if ! has unzip; then brew_install unzip; fi
  fi
  log "installing SDKMAN"
  # rcupdate=false stops the installer from editing ~/.zshrc. The zshrc file
  # next to this one loads SDKMAN instead.
  run_remote bash "https://get.sdkman.io?rcupdate=false"
fi

log "open a new terminal, then try: sdk list java"
