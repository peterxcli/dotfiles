# desc: AI coding CLIs: Claude Code, Antigravity (agy) and Codex

# Count a tool as installed even when it came from its own installer, which
# puts it in ~/.local/bin.
PATH="$HOME/.local/bin:$PATH"

if ! has claude; then brew_cask claude-code; fi
if ! has agy; then brew_cask antigravity-cli; fi
if ! has codex; then brew_cask codex; fi

log "each tool asks you to sign in the first time you run it: claude, agy, codex"
