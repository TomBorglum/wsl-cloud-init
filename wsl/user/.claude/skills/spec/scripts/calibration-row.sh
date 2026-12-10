#!/bin/sh
# Usage: calibration-row.sh [--totals <file>]
# POSIX sh and awk only: python3, jq and node are each absent on some provisioned distros.
set -eu

die() {
  echo "calibration-row.sh: $*" >&2
  exit 1
}

# Reads only the top level of each "usage" object: its "iterations" array and
# "output_tokens_details" object repeat keys, so no key is taken by first match or by sum.
scan() {
  awk -v U='"usage":{' -v M='"model":"' '
    BEGIN {
      want["input_tokens"] = 1
      want["output_tokens"] = 1
      want["cache_read_input_tokens"] = 1
      want["cache_creation_input_tokens"] = 1
    }
    {
      p = index($0, U)
      if (!p) next
      n = length($0)
      depth = 0; expkey = 0; key = ""; ok = 0
      split("", cnt); found = 0
      for (i = p + length(U) - 1; i <= n; i++) {
        c = substr($0, i, 1)
        if (c == "\"") {
          j = i + 1
          while (j <= n) {
            d = substr($0, j, 1)
            if (d == "\\") j += 2
            else if (d == "\"") break
            else j++
          }
          if (j > n) break
          if (depth == 1 && expkey) key = substr($0, i + 1, j - i - 1)
          i = j
        } else if (c == "{" || c == "[") {
          depth++
          if (depth == 1) expkey = 1
        } else if (c == "}" || c == "]") {
          depth--
          if (depth == 0) { ok = 1; break }
        } else if (depth == 1) {
          if (c == ":") expkey = 0
          else if (c == ",") expkey = 1
          else if (!expkey && c ~ /[-0-9]/) {
            j = i
            while (substr($0, j + 1, 1) ~ /[-+.eE0-9]/) j++
            if (key in want) { cnt[key] = substr($0, i, j - i + 1) + 0; found++ }
            i = j
          }
        }
      }
      if (!ok || !found) next

      pre = substr($0, 1, p - 1)
      model = ""
      pos = 0
      while ((k = index(substr(pre, pos + 1), M)) > 0) {
        pos += k
        rest = substr(pre, pos + length(M))
        e = index(rest, "\"")
        if (e) model = substr(rest, 1, e - 1)
      }
      if (model == "") next

      tin[model] += cnt["input_tokens"]
      tout[model] += cnt["output_tokens"]
      tcr[model] += cnt["cache_read_input_tokens"]
      tcc[model] += cnt["cache_creation_input_tokens"]
      msgs[model]++
    }
    END {
      for (m in msgs)
        printf "%s in=%.0f out=%.0f cache_read=%.0f cache_create=%.0f messages=%d\n",
          m, tin[m], tout[m], tcr[m], tcc[m], msgs[m]
    }
  ' "$@" | LC_ALL=C sort -k1,1
}

if [ "${1:-}" = "--totals" ]; then
  [ $# -eq 2 ] || die "--totals needs exactly one file argument"
  [ -f "$2" ] || die "file not found: $2"
  scan "$2"
  exit 0
fi
[ $# -eq 0 ] || die "unknown argument: $1 (expected --totals <file> or no arguments)"

config=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
sid=${CLAUDE_CODE_SESSION_ID:-}
[ -n "$sid" ] || die "CLAUDE_CODE_SESSION_ID is not set"

# CLAUDE_CODE_PROJECT_DIR_NAME can rename the project directory, so find it by the transcript.
project=
for d in "$config"/projects/*/; do
  if [ -f "$d$sid.jsonl" ]; then
    project=${d%/}
    break
  fi
done
[ -n "$project" ] || die "no $sid.jsonl under $config/projects"

set -- "$project/$sid.jsonl"
for f in "$project/$sid"/subagents/*.jsonl; do
  [ -f "$f" ] && set -- "$@" "$f"
done

lines=$(scan "$@")
[ -z "$lines" ] || printf '%s\n' "$lines"
printf '%s\n' "$lines" | awk '
  function group(s,   g) {
    g = ""
    while (length(s) > 3) { g = "," substr(s, length(s) - 2) g; s = substr(s, 1, length(s) - 3) }
    return s g
  }
  NF {
    name = $1
    sub(/^claude-/, "", name)
    for (i = 2; i <= 5; i++) sub(/^[a-z_]+=/, "", $i)
    out = out (out == "" ? "" : "; ") name " in=" group($2) " out=" group($3) \
      " cache_read=" group($4) " cache_create=" group($5)
  }
  END { print "cell=" out }
'
