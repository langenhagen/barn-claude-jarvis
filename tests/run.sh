#!/usr/bin/env bash
# Run every tests/test-*.sh and exit non-zero if any of them fails.
#
# author: andreasl

set -uo pipefail

status=0
for test_file in "$(dirname "${BASH_SOURCE[0]}")"/test-*.sh; do
    printf '== %s\n' "$(basename "${test_file}")"
    bash "${test_file}" || status=1
done
exit "${status}"
