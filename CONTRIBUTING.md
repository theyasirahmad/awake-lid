# Contributing

Thanks for helping. AwakeLid stays small on purpose: one job, no daemon, no network.

## Quick start

```bash
git clone https://github.com/YOUR_GITHUB_USERNAME/AwakeLid.git && cd AwakeLid
swift test              # core tests
scripts/install.sh      # build and run the real app
```

## Good first contributions

- Compatibility reports: your Mac model, chip, macOS version and result (see `docs/COMPATIBILITY.md`).
- Bug fixes with a test in `Tests/AwakeLidCoreTests`.
- Clearer wording in the UI or docs.

## Pull requests

- One change per PR, with a short "what and why".
- New logic belongs in `AwakeLidCore` with tests. The app layer should stay thin.
- Must keep the **safety invariants** in [AGENTS.md](AGENTS.md).
- `swift test` and `make lint` must pass. Add a line to `CHANGELOG.md` under "Unreleased".

Using an AI agent is welcome; it reads `AGENTS.md`/`CLAUDE.md` automatically. You are still
responsible for reviewing and testing what it produces on a real Mac.

## Maintainers

See [MAINTAINERS.md](MAINTAINERS.md). Changes to anything that runs with administrator
rights (see .github/CODEOWNERS) need a maintainer's review.

## Code of conduct

Be kind and constructive. See [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).
