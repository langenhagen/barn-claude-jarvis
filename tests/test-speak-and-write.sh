#!/usr/bin/env bash
# Tests for scripts/friday-speak.sh, scripts/jarvis-speak.sh and
# scripts/write-jarvis-message.sh. qtts is a fake that logs its calls.
#
# author: andreasl

set -uo pipefail
# shellcheck source=SCRIPTDIR/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

friday_file="${test_state_dir}/last-friday-message.txt"
jarvis_file="${test_state_dir}/last-jarvis-message.txt"
transcript="${scratch_dir}/transcript.jsonl"

friday_speak() {
    jq --compact-output --null-input --arg path "$1" '{tool_input: {file_path: $path}}' |
        "${scripts_dir}/friday-speak.sh"
}

write_message() {
    jq --compact-output --null-input --arg path "${transcript}" '{transcript_path: $path}' |
        "${scripts_dir}/write-jarvis-message.sh"
}

reset_state
set_mode friday
friday_speak "${friday_file}"
check "friday-speak: speaks the Friday file in friday mode" 1 "$(qtts_calls)"
friday_speak "${HOME}/other.txt"
check "friday-speak: ignores other paths" 1 "$(qtts_calls)"
set_mode jarvis
friday_speak "${friday_file}"
check "friday-speak: silent in another mode" 1 "$(qtts_calls)"

reset_state
set_mode jarvis
"${scripts_dir}/jarvis-speak.sh"
check "jarvis-speak: speaks in jarvis mode" 1 "$(qtts_calls)"
set_mode friday
"${scripts_dir}/jarvis-speak.sh"
check "jarvis-speak: silent in another mode" 1 "$(qtts_calls)"

# Only the last turn counts. Tool results and the text between them belong to
# it; a slash-command echo (leading "<") is not a typed message.
cat >"${transcript}" <<'JSONL'
{"type":"user","message":{"content":"old question"}}
{"type":"assistant","message":{"content":[{"type":"text","text":"old answer"}]}}
{"type":"user","message":{"content":"new question"}}
{"type":"assistant","message":{"content":[{"type":"text","text":"first"},{"type":"tool_use","name":"Read"}]}}
{"type":"user","toolUseResult":{},"message":{"content":[{"type":"tool_result","content":"data"}]}}
{"type":"assistant","message":{"content":[{"type":"text","text":"second"}]}}
JSONL
reset_state
set_mode friday
write_message
check "write-jarvis-message: writes nothing outside jarvis mode" none "$([ -e "${jarvis_file}" ] && echo present || echo none)"
set_mode jarvis
write_message
check "write-jarvis-message: joins the last turn's text blocks" $'first\n\nsecond' "$(cat "${jarvis_file}")"

# A turn without text keeps the previous message; the real hook chain then
# speaks it again, which is the known bug.
cat >"${transcript}" <<'JSONL'
{"type":"user","message":{"content":"question"}}
{"type":"assistant","message":{"content":[{"type":"tool_use","name":"Write"}]}}
JSONL
reset_state
set_mode jarvis
printf 'previous reply\n' >"${jarvis_file}"
write_message && "${scripts_dir}/jarvis-speak.sh"
check "write-jarvis-message: empty turn keeps the previous file" "previous reply" "$(cat "${jarvis_file}")"
xfail "hook chain: empty turn does not speak the previous reply" 0 "$(qtts_calls)"

finish
