#!/usr/bin/env bash
# Shared helpers for the hook script tests. Sourced by tests/test-*.sh.
#
# Each test file gets a scratch HOME under .tmp/ and a fake qtts on PATH that
# logs its arguments instead of playing audio, so tests never touch the real
# ~/.cache state and make no noise. The scratch directory, and .tmp/ once
# empty, are removed on exit.
#
# author: andreasl

# shellcheck shell=bash
# shellcheck disable=SC2034  # SC2034: variable appears unused; the sourcing tests use them

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
scripts_dir="${repo_dir}/scripts"
failures=0

mkdir -p "${repo_dir}/.tmp"
scratch_dir="$(mktemp --directory "${repo_dir}/.tmp/test.XXXXXX")"
# rmdir removes .tmp/ only when empty, so a parallel test run is not disturbed.
trap 'rm -rf "${scratch_dir}"; rmdir "${repo_dir}/.tmp" 2>/dev/null || true' EXIT

export HOME="${scratch_dir}/home"
test_state_dir="${HOME}/.cache/barn-claude-jarvis"
qtts_log="${scratch_dir}/qtts.log"

mkdir -p "${scratch_dir}/bin"
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >>"%s"\n' "${qtts_log}" >"${scratch_dir}/bin/qtts"
chmod +x "${scratch_dir}/bin/qtts"
export PATH="${scratch_dir}/bin:${PATH}"

# Start a test from a clean state: no mode, no message files, no qtts calls.
reset_state() {
    rm -rf "${HOME}/.cache" "${qtts_log}"
    mkdir -p "${test_state_dir}"
}

set_mode() {
    printf '%s\n' "$1" >"${test_state_dir}/mode"
}

current_mode() {
    cat "${test_state_dir}/mode" 2>/dev/null || echo none
}

qtts_calls() {
    if [ -f "${qtts_log}" ]; then wc -l <"${qtts_log}" | tr -d ' '; else echo 0; fi
}

# check <description> <expected> <actual>
check() {
    if [ "$2" = "$3" ]; then
        printf 'ok    %s\n' "$1"
    else
        printf 'FAIL  %s\n      expected: %s\n      actual:   %s\n' "$1" "$2" "$3"
        failures=$((failures + 1))
    fi
}

# Like check, for a known bug: a mismatch is expected and passes. A match
# fails, so a fixed bug gets noticed and the test gets promoted to check.
xfail() {
    if [ "$2" = "$3" ]; then
        printf 'XPASS %s (bug fixed; use check)\n' "$1"
        failures=$((failures + 1))
    else
        printf 'xfail %s (known bug)\n' "$1"
    fi
}

# Exit status for the test file: non-zero if any check failed.
finish() {
    [ "${failures}" -eq 0 ]
}
