#!/usr/bin/env bash
# Generates a markdown release-notes body from conventional commits.
# Usage: gen-release-notes.sh <base-ref> <head-ref> [<repo-url>]
#   base-ref  previous tag or commit SHA (exclusive lower bound)
#   head-ref  HEAD or a tag (inclusive upper bound)
#   repo-url  GitHub repo URL for commit links (optional; auto-detected)
set -euo pipefail

BASE_REF="${1:?base-ref required}"
HEAD_REF="${2:?head-ref required}"
REPO_URL="${3:-}"

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

detect_repo_url() {
  local remote
  remote="$(git remote get-url origin 2>/dev/null)" || return 0
  # Strip .git suffix and convert SSH remote to HTTPS
  remote="${remote%.git}"
  remote="${remote/#git@github.com:/https://github.com/}"
  printf '%s' "$remote"
}

commit_url() {
  local sha="$1"
  if [[ -n "$REPO_URL" ]]; then
    printf '[%s](%s/commit/%s)' "${sha:0:7}" "$REPO_URL" "$sha"
  else
    printf '%s' "${sha:0:7}"
  fi
}

# ---------------------------------------------------------------------------
# Parse commits
# ---------------------------------------------------------------------------

[[ -z "$REPO_URL" ]] && REPO_URL="$(detect_repo_url)"

# Collect commits: <sha> <full subject line>
# git log with %x1f (unit separator) as a safe field delimiter
mapfile -t COMMITS < <(
  git log --format="%H%x1f%s" "${BASE_REF}..${HEAD_REF}" 2>/dev/null \
  || git log --format="%H%x1f%s" "${HEAD_REF}"
)

if [[ ${#COMMITS[@]} -eq 0 ]]; then
  printf '*(no commits found between %s and %s)*\n' "$BASE_REF" "$HEAD_REF"
  exit 0
fi

# ---------------------------------------------------------------------------
# Bucket commits by type
# ---------------------------------------------------------------------------

declare -A BUCKETS        # type -> newline-separated lines
declare -a BREAKING=()    # breaking change descriptions
declare -a UNKNOWN=()     # lines that don't match the convention

# Field separator used by git log format (%x1f = ASCII unit separator)
FS=$'\x1f'

for entry in "${COMMITS[@]}"; do
  sha="${entry%%"$FS"*}"
  subject="${entry#*"$FS"}"

  link="$(commit_url "$sha")"

  # Detect breaking change marker in the subject
  breaking=false
  if [[ "$subject" =~ \!: ]]; then
    breaking=true
  fi

  # Match type(scope): description  OR  type: description
  CONV_RE='^([a-z]+)(\([^)]+\))?(!)?: '
  if [[ "$subject" =~ $CONV_RE ]]; then
    type="${BASH_REMATCH[1]}"
    scope="${BASH_REMATCH[2]}"          # may be empty
    scope="${scope#(}"; scope="${scope%)}"
    # Strip the conventional prefix to get the description
    desc="${subject#*: }"
    line="- ${desc} (${link})"
    [[ -n "$scope" ]] && line="- **${scope}:** ${desc} (${link})"
    BUCKETS["$type"]+="${line}"$'\n'
    if $breaking; then
      BREAKING+=("$desc")
    fi
  else
    UNKNOWN+=("- ${subject} (${link})")
  fi
done

# ---------------------------------------------------------------------------
# Render markdown
# ---------------------------------------------------------------------------

render_section() {
  local heading="$1" key="$2"
  local content="${BUCKETS[$key]:-}"
  [[ -z "$content" ]] && return
  printf '### %s\n\n%s\n' "$heading" "$content"
}

if [[ ${#BREAKING[@]} -gt 0 ]]; then
  printf '## BREAKING CHANGES\n\n'
  for b in "${BREAKING[@]}"; do
    printf -- '- %s\n' "$b"
  done
  printf '\n'
fi

render_section "Features"          feat
render_section "Bug Fixes"         fix
render_section "Performance"       perf
render_section "Refactoring"       refactor
render_section "Documentation"     docs
render_section "Tests"             test
render_section "CI / Build"        ci
render_section "CI / Build"        build
render_section "Chores"            chore
render_section "Reverts"           revert
render_section "Style"             style

# Any leftover recognised types
for key in "${!BUCKETS[@]}"; do
  # shellcheck disable=SC2194
  case " feat fix perf refactor docs test ci build chore revert style " in
    *" $key "*) ;;
    *) render_section "Other: $key" "$key" ;;
  esac
done

if [[ ${#UNKNOWN[@]} -gt 0 ]]; then
  printf '### Other\n\n'
  for u in "${UNKNOWN[@]}"; do
    printf '%s\n' "$u"
  done
  printf '\n'
fi
