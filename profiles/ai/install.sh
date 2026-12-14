# desc: AI coding CLIs: Claude Code, Antigravity (agy) and Codex, in auto mode

# A tool that is already here stays as it is, whoever installed it. So a
# Claude Code from its own installer is not replaced by a second copy.
mise_tool claude
mise_tool agy antigravity-cli
mise_tool codex

# ------------------------------------------------- default permission mode
#
# Each tool has a mode where a reviewer approves routine actions for you and
# still stops on risky ones. Claude Code and Antigravity call it auto mode,
# Codex calls it "Approve for me". Make it the default on this machine.
#
# A mode you already picked on this machine is left as it is. None of these
# is the "skip all permissions" switch.

# Create a settings file and its folder when missing, readable only by you.
new_private_file() {
  mkdir -p "$(dirname "$1")"
  if [ ! -e "$1" ]; then
    (umask 077 && : >"$1")
  fi
}

# json_default <file> <jq path> <json value>
# Set a key in a JSON settings file, unless the file already has it.
json_default() {
  local file=$1 key=$2 value=$3 tmp
  new_private_file "$file"
  if [ ! -s "$file" ]; then
    echo '{}' >"$file"
  fi
  if ! jq -e 'type == "object"' "$file" >/dev/null 2>&1; then
    warn "$file is not plain JSON, so I left it alone. Set $key to $value yourself."
    return 0
  fi
  if jq -e "$key != null" "$file" >/dev/null; then
    return 0
  fi
  tmp="$(mktemp)"
  jq "$key = $value" "$file" >"$tmp"
  cat "$tmp" >"$file" # writes in place, so the file keeps its permissions
  rm -f "$tmp"
  log "set $key to $value in $file"
}

# toml_root_has <root keys> <key>
toml_root_has() { printf '%s\n' "$1" | grep -qE "^[[:space:]]*$2[[:space:]]*="; }

# Codex reads these keys only above the first [table] of its config, so new
# lines go at the top of the file.
codex_auto_review() {
  local file=$1 root add tmp
  new_private_file "$file"
  root="$(awk '/^[[:space:]]*\[/ { exit } { print }' "$file")"
  if toml_root_has "$root" approvals_reviewer; then
    return 0
  fi
  add='approvals_reviewer = "auto_review"'
  if ! toml_root_has "$root" approval_policy; then
    add="$add"$'\n''approval_policy = "on-request"'
  fi
  # Codex rejects default_permissions next to the older sandbox settings.
  if ! toml_root_has "$root" default_permissions &&
    ! toml_root_has "$root" sandbox_mode &&
    ! grep -qE '^[[:space:]]*\[sandbox_workspace_write\]' "$file"; then
    add="$add"$'\n''default_permissions = ":workspace"'
  fi
  tmp="$(mktemp)"
  {
    printf '%s\n\n' "$add"
    cat "$file"
  } >"$tmp"
  cat "$tmp" >"$file"
  rm -f "$tmp"
  log "set Codex to \"Approve for me\" in $file"
}

mise_tool jq
json_default "$HOME/.claude/settings.json" .permissions.defaultMode '"auto"'
json_default "$HOME/.gemini/antigravity-cli/settings.json" .agentMode '"auto"'
codex_auto_review "$HOME/.codex/config.toml"

log "each tool asks you to sign in the first time you run it: claude, agy, codex"
