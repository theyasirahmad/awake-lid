# Why this repo has AI memory files (AGENTS.md and CLAUDE.md)

## What they are

AI coding agents read a project file automatically when they start working in a repo:

| File | Read by |
|---|---|
| `AGENTS.md` | Open, tool-neutral convention: Codex, Cursor, Copilot agents and many others |
| `CLAUDE.md` | Claude Code. Ours imports `AGENTS.md` (`@AGENTS.md`) and adds a few Claude-specific rules |

Think of them as the onboarding brief you'd give a new contractor on day one: what the
project is, how to build and test it, and the rules that must not be broken.

## Why AwakeLid needs them

More and more open-source contributions are written with an AI agent. That's great for
speed, but an agent only knows what's in the code and what it's told. Some of AwakeLid's
most important rules **cannot be inferred from the code**:

- The sudoers rule must allow *exactly* two commands. A well-meaning agent "adding
  `pmset sleepnow` for convenience" would quietly widen root access on users' Macs.
- Background code paths must *never* show a password dialog: under a closed lid nobody can
  answer it, and the app would hang while the battery drains.
- Every path must end with normal sleep restored.

Without the memory files, each of these is a review comment *after* the damage is written.
With them, the agent knows before it starts.

## What it gives us

1. **Safer contributions.** The safety invariants travel with the repo, so every agent session sees them.
2. **Faster onboarding.** One page tells a human or an agent how to build, test, release and where code belongs.
3. **Fewer review cycles.** PRs arrive with tests, changelog entries and the right structure because the rules were known up front.
4. **Maintainer leverage.** I can hand a GitHub issue to an agent ("fix #12, follow AGENTS.md") and expect a reviewable result.
5. **Consistency over time.** Conventions don't depend on who (or what) wrote the last commit.

## How to keep them useful

- Keep them short. Agents and people both skim.
- Put **rules that aren't obvious from the code** first (safety, security, scope).
- Update them in the same PR that changes a convention or command.
- Don't duplicate the README; link to it.
