#!/bin/sh
# git-governance kit 1.0: commit message check (baseline rules 6 and 7).
# USAGE:  check-commit-msg.sh <message-file>
#         check-commit-msg.sh --range <rev-range>    audit commits already made
# OUTPUT: exit 0 when valid; exit 1 with one ASCII line per finding.
# Reads governance.conf beside this script. Validates only; never stages or writes.

here=$(cd "$(dirname "$0")" && pwd)
conf="$here/governance.conf"
cr=$(printf '\r')

setting() { # setting <key> <default>
  v=
  if [ -f "$conf" ]; then
    v=$(sed -n "s/^$1=//p" "$conf" | sed "s/$cr\$//" | sed -n 1p)
  fi
  if [ -n "$v" ]; then printf '%s' "$v"; else printf '%s' "$2"; fi
}

check_file() { # check_file <message-file>; prints findings, returns 1 if any
  bad=0
  msg=$(grep -v '^#' "$1" | sed "s/$cr\$//")
  first=$(printf '%s\n' "$msg" | sed -n 1p)
  second=$(printf '%s\n' "$msg" | sed -n 2p)
  max=$(setting subject_max 72)
  idre=$(setting id_regex '')

  if [ -z "$first" ]; then
    echo "commit-msg: empty subject"
    return 1
  fi
  if printf '%s\n' "$msg" | LC_ALL=C grep -q '[^ -~]'; then
    echo "commit-msg: non-ASCII or control byte (printable ASCII and LF only, rule 6)"
    bad=1
  fi
  if [ -n "$second" ]; then
    echo "commit-msg: line 2 must be blank (rule 6)"
    bad=1
  fi
  if [ "$(setting attribution off)" != on ]; then
    if printf '%s\n' "$msg" | grep -Eiq '^co-authored-by:.*(claude|anthropic|codex|openai|gemini|qwen|copilot)|^claude-session:|generated with .*(claude|codex|gemini|copilot)'; then
      echo "commit-msg: AI attribution is off in this repository (rule 7)"
      bad=1
    fi
  fi
  case "$first" in
    "Merge "*|"Revert \""*) return $bad ;;
  esac
  if [ "${#first}" -gt "$max" ]; then
    echo "commit-msg: subject is ${#first} characters, limit $max (rule 6)"
    bad=1
  fi
  if [ -n "$idre" ]; then
    if ! printf '%s\n' "$first" | grep -Eq -- "$idre"; then
      echo "commit-msg: subject must match $idre (rule 6)"
      bad=1
    fi
  fi
  return $bad
}

if [ "$1" = --range ]; then
  tmp=$(mktemp)
  rc=0
  for h in $(git rev-list "$2"); do
    git log -1 --format=%B "$h" > "$tmp"
    if ! out=$(check_file "$tmp"); then
      rc=1
      short=$(git rev-parse --short "$h")
      printf '%s\n' "$out" | sed "s/^commit-msg:/$short:/"
    fi
  done
  rm -f "$tmp"
  exit $rc
fi

if [ -z "$1" ] || [ ! -f "$1" ]; then
  echo "usage: check-commit-msg.sh <message-file> | --range <rev-range>" >&2
  exit 2
fi
check_file "$1"
