# barn-claude-jarvis

Claude Code TTS plugin, using my `qtts` script from [qttsserv](https://github.com/langenhagen/qttsserv).

It has 3 reply modes: `jarvis`, `shortmode` and `friday`.

- `friday`: replies on screen stay normal, but Claude also writes a short
  spoken conversational version to a file that gets read aloud via audio.
- `jarvis`: replies get terse and get read aloud via audio.
- `shortmode`: replies get terse, nothing is spoken.

## Prerequisites

- [`jq`](https://jqlang.org)
- `qtts` on `PATH`, from [qttsserv](https://github.com/langenhagen/qttsserv)

## Installation

```bash
claude plugin marketplace add langenhagen/barn-claude-jarvis
claude plugin install barn-claude-jarvis@barn-claude-jarvis
```

Or from a local clone, run inside the repository:

```bash
claude plugin marketplace add ./
claude plugin install barn-claude-jarvis@barn-claude-jarvis
```

## Usage

Modes can be set or toggled via slash commands `/barn-claude-jarvis:<mode> [on|off]`:
```
/barn-claude-jarvis:friday
/barn-claude-jarvis:friday on
/barn-claude-jarvis:friday off

/barn-claude-jarvis:jarvis
/barn-claude-jarvis:jarvis off
/barn-claude-jarvis:jarvis off

/barn-claude-jarvis:shortmode
/barn-claude-jarvis:shortmode on
/barn-claude-jarvis:shortmode off
```

Only one mode is on at a time. The marker file `~/.cache/barn-claude-jarvis/mode`
holds the active mode's name. No file means no mode.

In jarvis and friday mode, Claude also knows it can switch the cloned voice
or change how much `qtts` prebuffers before it starts playing, and that any
request naming audio as the destination ("send a longer text to audio",
"give me a poem on audio", ...) means writing that content straight to the
mode's message file instead of just replying on screen.

## Configuration

Local settings live in [`config.sh`](config.sh), which
[`scripts/paths.sh`](scripts/paths.sh) sources. The file is git-ignored, so
changes stay out of version control. To create it, copy the sample:

```bash
cp config.sh.sample config.sh
```

It sets:

- `voice_name`: the TTS voice, matching the name of a direct subfolder of
  `voices/`.
- `qtts_prebuffer_seconds`: how much audio `qtts` buffers before playback.
  Defaults to `0`.

Without `config.sh`, the defaults apply.

## Hooks

- `UserPromptSubmit` runs [`scripts/mode-hook.sh`](scripts/mode-hook.sh),
  which switches the mode and restates the active mode's rule beside every
  prompt.
- `PreToolUse` on `Write` runs
  [`scripts/approve-friday-message-write.sh`](scripts/approve-friday-message-write.sh),
  which approves writes to `~/.cache/barn-claude-jarvis/last-friday-message.txt`
  always without a permission prompt. Means, it also can write to it in manual mode.
  An `if` filter in `hooks.json` starts it only for that file.
- `PostToolUse` on `Write` runs
  [`scripts/friday-speak.sh`](scripts/friday-speak.sh), which speaks
  `~/.cache/barn-claude-jarvis/last-friday-message.txt` in Friday mode right
  after Claude writes it. An `if` filter starts it only for that file.
- `Stop` runs two hooks in parallel:
  - [`scripts/write-jarvis-message.sh`](scripts/write-jarvis-message.sh)
    writes the reply to `~/.cache/barn-claude-jarvis/last-jarvis-message.txt`
    and speaks that file in Jarvis mode.
  - [`scripts/ensure-friday-message.sh`](scripts/ensure-friday-message.sh)
    checks in Friday mode that Claude wrote the Friday file.

All hook scripts take their file paths from [`scripts/paths.sh`](scripts/paths.sh).

## Development

Installed from a local clone, the hooks run the scripts in the clone, so
script edits take effect immediately on the next hook run. Claude Code reads
[`hooks/hooks.json`](hooks/hooks.json) from its cached copy of the plugin,
though. After changing that file:

1. Bump `version` in
   [`.claude-plugin/plugin.json`](.claude-plugin/plugin.json).
2. Run `claude plugin update barn-claude-jarvis@barn-claude-jarvis` for each
   install, with `--scope user` or `--scope project`.
3. Start a fresh Claude Code session. `/exit` can leave a background session
   running with the old hooks; end that process too.

## Testing

```bash
tests/run.sh
```

The tests in [`tests/`](tests) run each hook script with sample JSON input.
They use a scratch `HOME` under `.tmp/` and a fake `qtts` that logs its
calls, so they touch no real state and play no audio. Known bugs are marked
`xfail` and become failures once fixed, so the test gets promoted to a normal
check.

## License

See [LICENSE](LICENSE) file.
