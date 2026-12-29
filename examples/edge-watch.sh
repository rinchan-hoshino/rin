#!/bin/sh
# edge-watch.sh: run a command, compare its output with the last run, and
# stay silent unless something changed. Plain POSIX sh.
#
# Usage: edge-watch.sh [--state-dir DIR] --id NAME [--once] [--] COMMAND [ARGS...]
#
#   COMMAND [ARGS...] is executed directly without re-splitting arguments.
#   When a shell pipeline or redirection is needed, pass: sh -c 'cmd1 | cmd2'
#
#   unchanged (or first run, which only records a baseline): no output, exit 0
#   changed: one JSON line on stdout, exit 0
#   --once:  after the first change, write NAME.disarmed and never fire again
#   command failed: message on stderr, exit 1 (state untouched)
#
# State files in DIR: NAME.last (latest output), NAME.prev (output before it).

state_dir=./state
id=
once=false

while [ $# -gt 0 ]; do
  case $1 in
    --state-dir) state_dir=$2; shift 2 ;;
    --id)        id=$2; shift 2 ;;
    --once)      once=true; shift ;;
    --)          shift; break ;;
    -*)          echo "edge-watch: unknown option $1" >&2; exit 2 ;;
    *)           break ;;
  esac
done

case $id in
  ''|*[!A-Za-z0-9._-]*) echo "edge-watch: --id must be non-empty, [A-Za-z0-9._-] only" >&2; exit 2 ;;
esac
[ $# -gt 0 ] || { echo "edge-watch: no command given" >&2; exit 2; }

mkdir -p "$state_dir" || exit 1
[ -e "$state_dir/$id.disarmed" ] && exit 0

cur=$("$@") || { echo "edge-watch: command failed" >&2; exit 1; }

# First run: record the baseline and stay quiet.
if [ ! -e "$state_dir/$id.last" ]; then
  printf '%s\n' "$cur" > "$state_dir/$id.last.tmp" && mv "$state_dir/$id.last.tmp" "$state_dir/$id.last"
  exit 0
fi

old=$(cat "$state_dir/$id.last")
[ "$cur" = "$old" ] && exit 0

printf '%s\n' "$old" > "$state_dir/$id.prev"
printf '%s\n' "$cur" > "$state_dir/$id.last.tmp" && mv "$state_dir/$id.last.tmp" "$state_dir/$id.last"
[ "$once" = true ] && : > "$state_dir/$id.disarmed"

printf '{"event":"changed","id":"%s","at":"%s","once":%s}\n' \
  "$id" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$once"
