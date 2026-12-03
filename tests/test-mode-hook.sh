#!/usr/bin/env bash
# Tests for scripts/mode-hook.sh: switching modes and injecting mode rules.
#
# author: andreasl

set -uo pipefail
# shellcheck source=SCRIPTDIR/lib.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

prompt_hook() {
    jq --compact-output --null-input --arg prompt "$1" '{$prompt}' | "${scripts_dir}/mode-hook.sh"
}

reason_of() {
    jq --raw-output '.reason // empty' <<<"$1"
}

reset_state
out="$(prompt_hook '/friday')"
check "/friday turns the mode on: reason" "Friday mode: ON" "$(reason_of "${out}")"
check "/friday turns the mode on: marker file" friday "$(current_mode)"
out="$(prompt_hook '/friday')"
check "/friday again turns it off: reason" "Friday mode: OFF" "$(reason_of "${out}")"
check "/friday again turns it off: marker file" none "$(current_mode)"

reset_state
prompt_hook '/jarvis on' >/dev/null
check "/jarvis on sets jarvis" jarvis "$(current_mode)"
prompt_hook '/barn-claude-jarvis:shortmode on' >/dev/null
check "plugin-prefixed /shortmode on replaces the mode" shortmode "$(current_mode)"
out="$(prompt_hook '/jarvis off')"
check "/jarvis off when another mode is on: reason" "Jarvis mode was not on" "$(reason_of "${out}")"
check "/jarvis off when another mode is on: mode kept" shortmode "$(current_mode)"

reset_state
out="$(prompt_hook 'friday on')"
check "bare 'friday on' does not switch" none "$(current_mode)"
check "bare 'friday on' prints no rule without a mode" "" "${out}"

reset_state
set_mode jarvis
out="$(prompt_hook 'hello')"
check "jarvis mode injects its rule" "Jarvis mode:" "${out:0:12}"
set_mode shortmode
out="$(prompt_hook 'hello')"
check "shortmode injects its rule" "Shortmode is on." "${out:0:16}"

reset_state
set_mode friday
touch "${test_state_dir}/last-friday-message.txt"
out="$(prompt_hook 'hello')"
check "friday mode injects its rule" "Friday mode:" "${out:0:12}"
check "friday mode deletes the stale message file" gone "$([ -e "${test_state_dir}/last-friday-message.txt" ] && echo present || echo gone)"

finish
