# CLAUDE.md

@AGENTS.md

## Claude Code notes

- Treat the "Safety invariants" in AGENTS.md as hard rules. If a request conflicts with one, stop and ask.
- Never run `sudo` yourself. Changing sleep settings needs the user to answer the macOS dialog; say so instead.
- Never change the user's live power settings to "test" something (`pmset` writes). Read-only `pmset -g` is fine.
- On a compile error in `Sources/AwakeLid/`, fix it minimally and keep behaviour identical; then rebuild with `scripts/build-app.sh`.
- Prefer editing existing files over adding new ones; keep the app small.
