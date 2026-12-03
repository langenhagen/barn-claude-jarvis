#!/usr/bin/env bash
# Tests for scripts/approve-friday-message-write.sh and
# scripts/ensure-friday-message.sh.
#
# author: andreasl

set -uo pipefail
# shellcheck source=SCRIPTDIR/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

friday_file="${test_state_dir}/last-friday-message.txt"

approve() {
    jq --compact-output --null-input --arg path "$1" '{tool_input: {file_path: $path}}' |
        "${scripts_dir}/approve-friday-message-write.sh" | jq --raw-output '.hookSpecificOutput.permissionDecision // empty'
}

ensure() {
    jq --compact-output --null-input --argjson active "$1" '{stop_hook_active: $active}' |
        "${scripts_dir}/ensure-friday-message.sh" | jq --raw-output '.decision // empty'
}

reset_state
check "approve: the Friday message file is allowed" allow "$(approve "${friday_file}")"
check "approve: other paths fall through" "" "$(approve "${HOME}/other.txt")"
set_mode jarvis
check "approve: allowed in any mode" allow "$(approve "${friday_file}")"

reset_state
set_mode friday
check "ensure: blocks when the file is missing" block "$(ensure false)"
check "ensure: lets the turn end on a retry" "" "$(ensure true)"
touch "${friday_file}"
check "ensure: silent when the file exists" "" "$(ensure false)"

reset_state
check "ensure: silent without a mode" "" "$(ensure false)"
set_mode jarvis
check "ensure: silent in another mode" "" "$(ensure false)"

finish
