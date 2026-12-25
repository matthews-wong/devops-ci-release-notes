# devops-ci-release-notes

Generates GitHub releases automatically from [Conventional Commits](https://www.conventionalcommits.org/) using pure shell — no external actions required beyond the GitHub CLI.

## What it does

On every push of a version tag (`v*.*.*`), the release workflow:

1. Parses `git log` between the previous tag and `HEAD`.
2. Groups commits by type (`feat`, `fix`, `perf`, `docs`, `chore`, …) using `scripts/gen-release-notes.sh`.
3. Creates a GitHub release with the generated notes and marks it as the latest release.

A separate CI workflow runs `actionlint` on all workflows and `shellcheck` on the generation script on every push and pull request.

## Usage

```bash
# Cut a release
git tag -a v1.2.0 -m "release v1.2.0"
git push origin v1.2.0
# GitHub Actions picks it up and creates the release automatically.
```

## Validate locally

```bash
make validate        # actionlint + shellcheck
make test            # unit tests for gen-release-notes.sh
```

### Requirements

- `actionlint` — downloaded by `make validate` if absent (pinned version).
- `shellcheck` — `apt install shellcheck` or `brew install shellcheck`.
- Bash 4+, GNU coreutils.

## Script

`scripts/gen-release-notes.sh` takes two arguments — a base ref (previous tag or commit SHA) and HEAD — and writes markdown to stdout:

```bash
./scripts/gen-release-notes.sh v1.1.0 HEAD
```

Output groups commits by type, includes breaking-change footers, and links each commit SHA to GitHub.

## Design notes

- **No third-party action** for changelog generation: a 120-line shell script is simpler to audit and runs with only `git` and `awk`.
- All third-party Actions in the workflows are pinned by commit SHA (supply-chain safety).
- The release step uses `gh release create` from the pre-installed GitHub CLI — no token juggling needed beyond the standard `GITHUB_TOKEN`.
