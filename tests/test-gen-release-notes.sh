#!/usr/bin/env bash
# Unit tests for scripts/gen-release-notes.sh.
# Uses a temporary git repo with known commits so output is deterministic.
set -euo pipefail

SCRIPT="$(cd "$(dirname "$0")/.." && pwd)/scripts/gen-release-notes.sh"
PASS=0
FAIL=0

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

setup_repo() {
  local dir
  dir="$(mktemp -d)"
  git -C "$dir" init -q
  git -C "$dir" config user.email "test@example.com"
  git -C "$dir" config user.name "Test"
  printf '%s' "$dir"
}

teardown_repo() { rm -rf "$1"; }

add_commit() {
  local dir="$1" msg="$2"
  git -C "$dir" commit --allow-empty -m "$msg" -q
}

run_script() {
  local dir="$1" base="$2" head="${3:-HEAD}"
  (cd "$dir" && bash "$SCRIPT" "$base" "$head" "https://github.com/example/repo" 2>/dev/null)
}

assert_contains() {
  local name="$1" haystack="$2" needle="$3"
  if printf '%s' "$haystack" | grep -qF "$needle"; then
    printf '[PASS] %s\n' "$name"
    PASS=$(( PASS + 1 ))
  else
    printf '[FAIL] %s\n  expected to find: %s\n' "$name" "$needle"
    FAIL=$(( FAIL + 1 ))
  fi
}

assert_not_contains() {
  local name="$1" haystack="$2" needle="$3"
  if ! printf '%s' "$haystack" | grep -qF "$needle"; then
    printf '[PASS] %s\n' "$name"
    PASS=$(( PASS + 1 ))
  else
    printf '[FAIL] %s\n  expected NOT to find: %s\n' "$name" "$needle"
    FAIL=$(( FAIL + 1 ))
  fi
}

# ---------------------------------------------------------------------------
# Test cases
# ---------------------------------------------------------------------------

test_groups_feat_and_fix() {
  local dir
  dir="$(setup_repo)"
  add_commit "$dir" "chore: initial commit"
  local base
  base="$(git -C "$dir" rev-parse HEAD)"
  add_commit "$dir" "feat: add login page"
  add_commit "$dir" "fix(auth): handle empty password"
  add_commit "$dir" "docs: update README"

  local out
  out="$(run_script "$dir" "$base")"
  teardown_repo "$dir"

  assert_contains "feat section heading" "$out" "### Features"
  assert_contains "feat entry" "$out" "add login page"
  assert_contains "fix section heading" "$out" "### Bug Fixes"
  assert_contains "fix entry with scope" "$out" "**auth:**"
  assert_contains "docs section heading" "$out" "### Documentation"
}

test_breaking_change_surfaced() {
  local dir
  dir="$(setup_repo)"
  add_commit "$dir" "chore: initial commit"
  local base
  base="$(git -C "$dir" rev-parse HEAD)"
  add_commit "$dir" "feat!: redesign public API"

  local out
  out="$(run_script "$dir" "$base")"
  teardown_repo "$dir"

  assert_contains "breaking changes section" "$out" "BREAKING CHANGES"
  assert_contains "breaking change entry" "$out" "redesign public API"
}

test_no_commits_message() {
  local dir
  dir="$(setup_repo)"
  add_commit "$dir" "chore: initial commit"
  local head
  head="$(git -C "$dir" rev-parse HEAD)"

  local out
  out="$(run_script "$dir" "$head")"
  teardown_repo "$dir"

  assert_contains "no-commits message" "$out" "no commits found"
}

test_non_conventional_goes_to_other() {
  local dir
  dir="$(setup_repo)"
  add_commit "$dir" "chore: initial commit"
  local base
  base="$(git -C "$dir" rev-parse HEAD)"
  add_commit "$dir" "Merge branch 'hotfix'"

  local out
  out="$(run_script "$dir" "$base")"
  teardown_repo "$dir"

  assert_contains "other section" "$out" "### Other"
  assert_contains "non-conventional entry" "$out" "Merge branch"
}

test_commit_links_included() {
  local dir
  dir="$(setup_repo)"
  add_commit "$dir" "chore: initial commit"
  local base
  base="$(git -C "$dir" rev-parse HEAD)"
  add_commit "$dir" "feat: new widget"

  local out
  out="$(run_script "$dir" "$base")"
  teardown_repo "$dir"

  assert_contains "commit link present" "$out" "https://github.com/example/repo/commit/"
}

test_perf_and_refactor_sections() {
  local dir
  dir="$(setup_repo)"
  add_commit "$dir" "chore: initial commit"
  local base
  base="$(git -C "$dir" rev-parse HEAD)"
  add_commit "$dir" "perf(db): add index on user_id"
  add_commit "$dir" "refactor: extract helper function"

  local out
  out="$(run_script "$dir" "$base")"
  teardown_repo "$dir"

  assert_contains "perf section" "$out" "### Performance"
  assert_contains "refactor section" "$out" "### Refactoring"
}

# ---------------------------------------------------------------------------
# Run all tests
# ---------------------------------------------------------------------------

test_groups_feat_and_fix
test_breaking_change_surfaced
test_no_commits_message
test_non_conventional_goes_to_other
test_commit_links_included
test_perf_and_refactor_sections

printf '\n%d passed, %d failed\n' "$PASS" "$FAIL"
[[ "$FAIL" -eq 0 ]]
