#!/bin/sh
# edge-watch.sh: zero-token conditional trigger gatekeeper implementing the
# spec/03-triggers.md stdin/stdout stateful check protocol. Plain POSIX sh.
#
# Protocol:
#   stdin:  {"now": "...", "slot": "...", "state": <prev_state_or_null>}
#   stdout: {"ready": true|false, "state": {...}, "key"?: "...", "payload"?: {...}}
#
# Usage:
#   edge-watch.sh [--fire-on-init] [--] COMMAND [ARGS...]
#
# Behavior:
#   - Executes COMMAND [ARGS...] directly without shell word-splitting.
#   - First run (incoming state has no digest): records baseline and returns
#     ready:false (or ready:true when --fire-on-init is set and output is non-empty).
#   - Unchanged output: returns ready:false with updated state (0 LLM tokens).
#   - Changed output:   returns ready:true with new state, idempotency key, and
#                       payload.context.{previous,current}.
#   - Command failure:  writes diagnostic to stderr and exits 1 so the scheduler
#                       leaves the previous state cursor untouched.

fire_on_init=false

while [ $# -gt 0 ]; do
  case $1 in
    --fire-on-init) fire_on_init=true; shift ;;
    --)             shift; break ;;
    -*)             echo "edge-watch: unknown option $1" >&2; exit 2 ;;
    *)              break ;;
  esac
done

[ $# -gt 0 ] || { echo "edge-watch: missing command" >&2; exit 2; }

if [ -t 0 ]; then
  in_json='{"state":null}'
else
  in_json=$(cat)
  [ -n "$in_json" ] || in_json='{"state":null}'
fi

cur_out=$("$@") || { echo "edge-watch: command failed: $1" >&2; exit 1; }

if command -v sha256sum >/dev/null 2>&1; then
  cur_digest=$(printf '%s' "$cur_out" | sha256sum | awk '{print $1}')
elif command -v shasum >/dev/null 2>&1; then
  cur_digest=$(printf '%s' "$cur_out" | shasum -a 256 | awk '{print $1}')
else
  cur_digest=$(printf '%s' "$cur_out" | cksum | awk '{print $1 ":" $2}')
fi

IN_JSON=$in_json CUR_OUT=$cur_out CUR_DIGEST=$cur_digest FIRE_ON_INIT=$fire_on_init awk '
  function json_escape(s,    out, i, c, code, n) {
    out = ""
    n = length(s)
    for (i = 1; i <= n; i++) {
      c = substr(s, i, 1)
      if (c == "\\")      out = out "\\\\"
      else if (c == "\"") out = out "\\\""
      else if (c == "\n") out = out "\\n"
      else if (c == "\r") out = out "\\r"
      else if (c == "\t") out = out "\\t"
      else if (c == "\b") out = out "\\b"
      else if (c == "\f") out = out "\\f"
      else if ((c in ord) && ord[c] < 32) {
        out = out sprintf("\\u%04x", ord[c])
      } else {
        out = out c
      }
    }
    return out
  }

  function extract_json_string(src, key,    pat, rest, out, i, c, esc) {
    pat = "\"" key "\"[ \t\r\n]*:[ \t\r\n]*\""
    if (!match(src, pat)) return ""
    rest = substr(src, RSTART + RLENGTH)
    out = ""
    esc = 0
    for (i = 1; i <= length(rest); i++) {
      c = substr(rest, i, 1)
      if (esc) {
        if (c == "n")      out = out "\n"
        else if (c == "r") out = out "\r"
        else if (c == "t") out = out "\t"
        else if (c == "b") out = out "\b"
        else if (c == "f") out = out "\f"
        else               out = out c
        esc = 0
      } else if (c == "\\") {
        esc = 1
      } else if (c == "\"") {
        return out
      } else {
        out = out c
      }
    }
    return out
  }

  function cap_preview(s, limit) {
    if (length(s) <= limit) return s
    return substr(s, 1, limit) "...[truncated]"
  }

  BEGIN {
    for (i = 1; i < 32; i++) {
      ord[sprintf("%c", i)] = i
    }

    in_json      = ENVIRON["IN_JSON"]
    cur_out      = ENVIRON["CUR_OUT"]
    cur_digest   = ENVIRON["CUR_DIGEST"]
    fire_on_init = ENVIRON["FIRE_ON_INIT"]

    prev_digest = extract_json_string(in_json, "digest")
    prev_value  = extract_json_string(in_json, "value")
    cur_preview = cap_preview(cur_out, 4000)

    state_json = sprintf("{\"digest\":\"%s\",\"value\":\"%s\"}",
      json_escape(cur_digest), json_escape(cur_preview))

    if (prev_digest == "") {
      if (fire_on_init == "true" && cur_out != "") {
        printf "{\"ready\":true,\"state\":%s,\"key\":\"%s\",\"payload\":{\"context\":{\"previous\":null,\"current\":\"%s\"}}}\n",
          state_json, json_escape(cur_digest), json_escape(cur_preview)
      } else {
        printf "{\"ready\":false,\"state\":%s}\n", state_json
      }
      exit 0
    }

    if (prev_digest == cur_digest) {
      printf "{\"ready\":false,\"state\":%s}\n", state_json
      exit 0
    }

    printf "{\"ready\":true,\"state\":%s,\"key\":\"%s\",\"payload\":{\"context\":{\"previous\":\"%s\",\"current\":\"%s\"}}}\n",
      state_json, json_escape(cur_digest), json_escape(prev_value), json_escape(cur_preview)
  }
'
