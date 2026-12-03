#!/bin/bash
# Quick speed test via Cloudflare for macOS: 2 downloads + 1 upload + 10 pings. About 10 MB of data.
# Usage: bash speedtest.sh [--down BYTES] [--up BYTES] [--runs N]
. "$(cd "$(dirname "$0")" && pwd)/common.sh"
DOWN=4000000; UP=2000000; RUNS=2
while [ $# -gt 0 ]; do
  case "$1" in
    --down) DOWN=$2; shift 2 ;;
    --up)   UP=$2;   shift 2 ;;
    --runs) RUNS=$2; shift 2 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done
case "$DOWN$UP$RUNS" in *[!0-9]*) echo "Options must be whole numbers." >&2; exit 2 ;; esac

runs=''; sum=0; n=0; fast=0
i=0
while [ "$i" -lt "$RUNS" ]; do
  i=$((i + 1))
  r=$(curl -s -m 120 -o /dev/null -w '%{size_download} %{time_starttransfer} %{time_total} %{http_code}' "https://speed.cloudflare.com/__down?bytes=$DOWN" 2>/dev/null)
  mbps=$(printf '%s\n' "$r" | awk '{ d = $3 - $2; if ($4 == 200 && $1 > 0 && d > 0) printf "%.1f", $1 * 8 / 1e6 / d; else printf "0.0" }')
  dur=$(printf '%s\n' "$r" | awk '{ printf "%.2f", $3 - $2 }')
  [ "$(printf '%s\n' "$dur" | awk '{ print ($1 > 0 && $1 < 0.3) ? 1 : 0 }')" = 1 ] && fast=1
  runs="$runs${runs:+, }$mbps"
  sum=$(awk -v a="$sum" -v b="$mbps" 'BEGIN { printf "%.3f", a + b }'); n=$((n + 1))
done
dl=$(awk -v s="$sum" -v n="$n" 'BEGIN { if (n) printf "%.1f", s / n; else printf "0.0" }')

ul='n/a'
if [ "$UP" -gt 0 ]; then
  r=$(head -c "$UP" /dev/zero | curl -s -m 120 -o /dev/null -X POST -H 'Content-Type: application/octet-stream' --data-binary @- \
        -w '%{size_upload} %{time_pretransfer} %{time_total} %{http_code}' 'https://speed.cloudflare.com/__up' 2>/dev/null)
  u=$(printf '%s\n' "$r" | awk '{ d = $3 - $2; if ($4 == 200 && $1 > 0 && d > 0) printf "%.1f", $1 * 8 / 1e6 / d }')
  [ -n "$u" ] && ul=$u
fi

set -- $(wt_ping 1.1.1.1 10)
if [ "$1" = "-" ]; then pingavg='n/a'; lost=10; else pingavg="$2"; lost=$(awk -v l="$5" 'BEGIN { printf "%d", l / 10 + 0.5 }'); fi

echo "Download $dl Mbps (runs: $runs) | Upload $ul Mbps | Ping avg $pingavg ms | loss $lost/10"
[ "$fast" = 1 ] && echo "Note: the download finished in under 0.3 s, so the number is rough. For a fast line rerun with: --down 25000000"
exit 0
