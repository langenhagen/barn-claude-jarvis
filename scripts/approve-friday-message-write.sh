#!/usr/bin/env bash
# Claude Code PreToolUse hook: let the model write
# ~/.cache/barn-claude-jarvis/last-friday-message.txt without a permission
# prompt.
#
# The model writes that file itself, every turn, so a prompt for each write
# would interrupt every reply. hooks/hooks.json runs this hook for Write calls
# to that file only (`if` filter); the path check here is a safety net. Any
# other path falls through to the normal permission flow.
#
# Reads the hook's JSON payload on stdin (`.tool_input.file_path` holds the
# absolute target path). Printing a `permissionDecision` of "allow" skips the
# prompt; printing nothing changes nothing.
#
# author: andreasl

set -euo pipefail

# shellcheck source=SCRIPTDIR/paths.sh
source "$(dirname "${BASH_SOURCE[0]}")/paths.sh"

file_path="$(jq -r '.tool_input.file_path // empty')"

[ "${file_path}" = "${friday_message_file}" ] || exit 0

cat <<'JSON'
{"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "allow", "permissionDecisionReason": "barn-claude-jarvis: spoken reply file"}}
JSON
