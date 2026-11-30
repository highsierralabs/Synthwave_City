#!/bin/sh
# git-governance kit 1.0: public-safety scan (baseline rule 12).
# USAGE:  public-safety.sh [<rev>]      default HEAD
# OUTPUT: one line per finding, "public-safety: <path>:<line> <what>". The matched
#         text is never printed. Exit 0 when clean, 1 on any finding.
# Scans the tracked text files of <rev>. This machine's own name and account name are
# read at run time and never stored. Lines matching a pattern in safety-allow (one
# extended regular expression per line, tested against "path:line:text") are skipped.
# Validates only; never stages or writes.

here=$(cd "$(dirname "$0")" && pwd)
rev=${1:-HEAD}
top=$(git rev-parse --show-toplevel) || exit 2
cd "$top" || exit 2

allow=
if [ -f "$here/safety-allow" ]; then
  allow=$(mktemp)
  grep -v '^#' "$here/safety-allow" | grep -v '^[[:space:]]*$' | tr -d '\r' > "$allow"
fi

found=0
scan() { # scan <what> <git-grep-options...>
  what=$1
  shift
  hits=$(git grep -I -n "$@" "$rev" -- . 2>/dev/null | sed 's/^[^:]*://')
  if [ -n "$hits" ] && [ -n "$allow" ] && [ -s "$allow" ]; then
    hits=$(printf '%s\n' "$hits" | grep -v -E -f "$allow")
  fi
  if [ -n "$hits" ]; then
    printf '%s\n' "$hits" | sed -n 's/^\([^:]*:[0-9]*\):.*/\1/p' | sed "s|^|public-safety: |; s|\$| $what|"
    found=1
  fi
}

scan 'user-home path' -E -e '[A-Za-z]:[\\/]+Users[\\/]+[A-Za-z0-9._-]' -e '/Users/[A-Za-z0-9._-]'
scan 'tailnet name' -E -e '\.ts\.net'
scan 'tailnet address' -E -e '(^|[^0-9.])100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.[0-9]{1,3}\.[0-9]{1,3}'
scan 'hardware address' -E -e '(^|[^0-9A-Fa-f:])([0-9A-F]{2}:){5}[0-9A-F]{2}([^0-9A-Fa-f:]|$)'
scan 'private key' -E -e '-----BEGIN [A-Z ]*PRIVATE KEY-----'
scan 'credential' -E -e 'gh[opsu]_[A-Za-z0-9]{20,}' -e 'github_pat_[A-Za-z0-9_]{20,}' -e 'sk-ant-[A-Za-z0-9_-]{10,}' -e 'AKIA[0-9A-Z]{16}'

host=$(hostname 2>/dev/null | tr -d '\r')
if [ "${#host}" -ge 4 ]; then
  scan 'machine name' -i -F -e "$host"
fi
user=${USERNAME:-${USER:-}}
case "$user" in
  root|user|admin|runner|'') ;;
  *)
    if [ "${#user}" -ge 4 ]; then
      scan 'account name' -i -F -e "$user"
    fi ;;
esac

if [ -n "$allow" ]; then rm -f "$allow"; fi
if [ "$found" -eq 1 ]; then
  echo "public-safety: FAIL at $rev"
  exit 1
fi
exit 0
