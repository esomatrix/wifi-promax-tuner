#!/bin/bash
# Builds report.html from data.csv (macOS) and opens it in your browser.
# Usage: bash report.sh [--data-dir DIR] [--no-open]
# The page loads one charting library from cdnjs.cloudflare.com. Your data stays in the file on this Mac.
. "$(cd "$(dirname "$0")" && pwd)/common.sh"
HERE="$(cd "$(dirname "$0")" && pwd)"
OPEN=1
while [ $# -gt 0 ]; do
  case "$1" in
    --data-dir) WT_DATA=$2; shift 2 ;;
    --no-open)  OPEN=0; shift ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done
csv="$WT_DATA/data.csv"; out="$WT_DATA/report.html"; tpl="$HERE/report-template.html"
[ -f "$csv" ] && [ "$(wc -l < "$csv")" -ge 2 ] || { echo "No data yet - run monitor.sh first."; exit 0; }
[ -f "$tpl" ] || { echo "report-template.html is missing next to this script." >&2; exit 1; }

json=$(mktemp -t wifituner) || exit 1
trap 'rm -f "$json"' EXIT
# CSV -> JSON text. Every value is written as a quoted string; the page turns numbers back into numbers.
tr -d '\r' < "$csv" | awk -F',' '
  function rep(s, from, to,   o, i) { o = ""; while ((i = index(s, from)) > 0) { o = o substr(s, 1, i - 1) to; s = substr(s, i + length(from)) } return o s }
  function q(v) { gsub(/^"|"$/, "", v); gsub(/[\001-\037]/, " ", v); v = rep(v, "\\", "\\\\"); v = rep(v, "\"", "\\\""); v = rep(v, "<", "\\u003c"); return "\"" v "\"" }
  NR == 1 { n = NF; for (i = 1; i <= n; i++) { h[i] = $i; gsub(/^"|"$/, "", h[i]) } printf "["; next }
  NF      { printf "%s{", (c++ ? "," : ""); for (i = 1; i <= n; i++) printf "%s%s:%s", (i > 1 ? "," : ""), q(h[i]), q($i); printf "}" }
  END     { print "]" }' > "$json"

awk -v f="$json" 'BEGIN { getline d < f }
  { i = index($0, "__DATA__"); if (i) $0 = substr($0, 1, i - 1) d substr($0, i + 8); print }' "$tpl" > "$out"
echo "Report: $out"
[ "$OPEN" = 1 ] && open "$out"
exit 0
