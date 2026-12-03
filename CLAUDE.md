Claude Code plugin built from bash hook scripts. README.md has more information.

## Layout

- `hooks/hooks.json`: hook wiring. After editing it, bump `version` in
  `.claude-plugin/plugin.json`; see README "Development".
- `scripts/`: one script per hook command; `Stop` chains two with `&&`.
  `paths.sh` sets all shared paths and defaults. Source it, do not
  duplicate paths. Change a default in `paths.sh` and `config.sh.sample`.
- `commands/`: slash command stubs. Switching happens in `mode-hook.sh`,
  which also holds the model-facing mode rules in its `printf` strings.
- `voices/<name>/`: `reference.wav`, `transcript.txt`, `README.md`.

## Token Efficiency

- Never read `voices/*/reference.wav`; it is binary.
- Do not read `config.sh`; it is local and git-ignored.
- Read the script you change, `scripts/paths.sh` and, for wiring changes,
  `hooks/hooks.json`. Scripts share state through files in
  `~/.cache/barn-claude-jarvis/`, so check the header comments of scripts
  that use the same file.
- Run `tests/run.sh` after script changes; it uses a scratch `HOME` and a
  fake `qtts`. Do not run hook scripts by hand: they change `~/.cache` and
  `qtts` plays audio. Add a test for new script behavior.
- On touched scripts only, run `shellcheck -x --exclude SC2059` and
  `shfmt --indent 4 --write`.
- Update README.md when behavior, hook wiring or settings change.
