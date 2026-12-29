#!/bin/sh
# sync-prompt.sh: synthesize prompt/system-static.md and prompt/system-dynamic.md
# into the root AGENTS.md atomically and idempotently. Plain POSIX sh.
#
# Run ONLY at new session start or idle session-rotation/compaction boundaries
# (with zero active workers) so prefix prompt caching remains intact during turns.
#
# Usage: sync-prompt.sh [--static PATH] [--dynamic PATH] [--output PATH]

static_file=./prompt/system-static.md
dynamic_file=./prompt/system-dynamic.md
output_file=./AGENTS.md

while [ $# -gt 0 ]; do
  case $1 in
    --static)  static_file=$2; shift 2 ;;
    --dynamic) dynamic_file=$2; shift 2 ;;
    --output)  output_file=$2; shift 2 ;;
    *)         echo "sync-prompt: unknown option $1" >&2; exit 2 ;;
  esac
done

[ -r "$static_file" ] || { echo "sync-prompt: missing static source $static_file" >&2; exit 1; }
[ -r "$dynamic_file" ] || { echo "sync-prompt: missing dynamic source $dynamic_file" >&2; exit 1; }

out_dir=$(dirname "$output_file")
mkdir -p "$out_dir" || exit 1
tmp_file="$out_dir/.AGENTS.md.tmp.$$"
trap 'rm -f "$tmp_file"' EXIT HUP INT TERM

awk '
  function trim(s) {
    sub(/^[ \t\n]+/, "", s)
    sub(/[ \t\n]+$/, "", s)
    return s
  }
  NR == FNR {
    if ($0 ~ /^##[ \t]+Dynamic Work Calibrations/) { sec = "work"; next }
    if ($0 ~ /^##[ \t]+Dynamic Interaction Calibrations/) { sec = "inter"; next }
    if ($0 ~ /^##[ \t]+/) { sec = ""; next }
    if ($0 ~ /^[ \t]*<!--.*-->[ \t]*$/) { next }
    if (sec == "work") { work = (work == "" ? $0 : work "\n" $0) }
    else if (sec == "inter") { inter = (inter == "" ? $0 : inter "\n" $0) }
    next
  }
  FNR == 1 {
    work = trim(work)
    inter = trim(inter)
  }
  $0 == "{{DYNAMIC_WORK_PRINCIPLES}}" {
    if (work != "") { printf "\n%s\n", work }
    next
  }
  $0 == "{{DYNAMIC_INTERACTION}}" {
    if (inter != "") { printf "\n%s\n", inter }
    next
  }
  { print }
' "$dynamic_file" "$static_file" > "$tmp_file" || exit 1

if [ -f "$output_file" ] && cmp -s "$tmp_file" "$output_file"; then
  rm -f "$tmp_file"
  exit 0
fi

mv "$tmp_file" "$output_file"
