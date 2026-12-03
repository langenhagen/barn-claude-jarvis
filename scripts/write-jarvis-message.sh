#!/usr/bin/env bash
# Claude Code Stop hook: write everything Claude wrote since the user's last
# message to ~/.cache/barn-claude-jarvis/last-jarvis-message.txt, then read it
# aloud, so TTS gets the full reply instead of a stale or truncated fragment.
# Does nothing unless the mode is jarvis (see mode-hook.sh). A turn without
# text leaves the previous message alone and is not spoken. `qtts` blocks
# until playback ends.
#
# Reads the hook's JSON payload on stdin (has `.transcript_path`), finds the
# last genuine typed user message, and concatenates every assistant text
# block written after that point.
#
# A real user message is a `type: "user"` entry that is neither a
# tool-result (those carry a `toolUseResult` key a typed message never has)
# nor a harness-synthesized entry such as a slash-command echo or a
# <task-notification> (those wrap their content in a leading `<tag>`).
#
# The hook fires once per turn, ~15-20ms after the reply is produced -
# before the transcript's final assistant line is reliably flushed to disk.
# Reading immediately therefore usually yields the turn's text minus its
# last block, or nothing at all. So poll until the extracted text is
# non-empty and unchanged across two consecutive reads, which also covers a
# turn whose text arrives as several separately-flushed blocks. If nothing
# ever shows up, skip the write and the speech rather than clobbering the
# previous real message with an empty file or speaking it again.
#
# author: andreasl

set -euo pipefail

# shellcheck source=SCRIPTDIR/paths.sh
source "$(dirname "${BASH_SOURCE[0]}")/paths.sh"

mode_is jarvis || exit 0

settle_interval_seconds=0.1
settle_max_attempts=20

transcript_path="$(jq -r '.transcript_path')"

# Text blocks of the last turn: a genuine user message resets the list.
extract_message() {
    jq -rs '
        def user_text:
            .message.content // ""
            | if type == "string" then .
              else map(select(.type == "text") | .text) | join("")
              end;

        reduce .[] as $entry ([];
            if $entry.type == "user"
                and ($entry | has("toolUseResult") | not)
                and ($entry | user_text | ltrimstr(" ") | startswith("<") | not)
            then []
            elif $entry.type == "assistant"
            then . + [$entry.message.content[]? | select(.type == "text") | .text]
            else .
            end)
        | join("\n\n")
    ' "${transcript_path}"
}

sleep 0.1 # give Claude time to write the final reply to the transcript first

previous_message=""
for _ in $(seq "${settle_max_attempts}"); do
    # The transcript is being appended to as this runs, so a read can land
    # on a half-written line and make jq fail; retry instead of aborting.
    message="$(extract_message || true)"
    if [ -n "${message}" ] && [ "${message}" = "${previous_message}" ]; then
        break
    fi
    previous_message="${message}"
    sleep "${settle_interval_seconds}"
done

[ -n "${message}" ] || exit 0

printf '%s\n' "${message}" >"${jarvis_message_file}"
speak "${jarvis_message_file}"
