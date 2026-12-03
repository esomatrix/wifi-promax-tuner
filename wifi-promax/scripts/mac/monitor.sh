#!/bin/bash
# Takes one network sample on macOS and appends it to data.csv.
# Separates "Wi-Fi problem" (Mac -> router) from "internet problem" (router -> internet).
# Usage: bash monitor.sh [--bytes N] [--data-dir DIR]      (about 2 MB of data per run)
. "$(cd "$(dirname "$0")" && pwd)/common.sh"
BYTES=2000000
while [ $# -gt 0 ]; do
  case "$1" in
    --bytes)    BYTES=$2;   shift 2 ;;
    --data-dir) WT_DATA=$2; shift 2 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done
case "$BYTES" in ''|*[!0-9]*) echo "--bytes must be a whole number." >&2; exit 2 ;; esac
mkdir -p "$WT_DATA" || exit 1
csv="$WT_DATA/data.csv"

# The background job stops itself once its end date has passed, so it cannot use data forever.
LABEL=com.wifituner.monitor
until_file="$WT_DATA/monitor-until"
if [ -n "$WIFITUNER_SCHEDULED" ] && [ -f "$until_file" ]; then
  end=$(tr -cd '0-9' < "$until_file")
  if [ -n "$end" ] && [ "$(date +%s)" -gt "$end" ]; then
    echo "$(date '+%Y-%m-%d %H:%M:%S') monitoring period over - removing the background job" >> "$WT_DATA/monitor.log"
    rm -f "${WIFITUNER_AGENTS_DIR:-$HOME/Library/LaunchAgents}/$LABEL.plist" "$until_file"
    launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null
    exit 0
  fi
fi

tmp=$(mktemp -t wifituner) || exit 1
trap 'rm -f "$tmp"' EXIT
clean() { printf '%s' "$1" | tr ',"\r\n' '    '; }   # keeps the CSV to one simple line per sample
dash()  { [ "$1" = "-" ] && printf '' || printf '%s' "$1"; }

gw=$(wt_gateway); dev=$(wt_wifi_dev)

# --- Wi-Fi link (Mac side)
ssid=''; band=''; channel=''; rssi=''; tx=''
if wt_wifi_snapshot "$tmp"; then
  cur=$(wt_wifi_current "$tmp" "$dev")
  if [ -n "$cur" ]; then
    ssid=$(printf '%s' "$cur" | cut -f1); channel=$(printf '%s' "$cur" | cut -f2); band=$(printf '%s' "$cur" | cut -f3)
    rssi=$(printf '%s' "$cur" | cut -f5); tx=$(printf '%s' "$cur" | cut -f7)
  fi
fi

# --- Router status (Huawei 4G routers only; no login needed for these)
bars=''; nettype=''; users=''; rdl=''; rul=''
if wt_is_ipv4 "$gw" && wt_huawei_init "$gw"; then
  st=$(wt_huawei_get "$gw" api/monitoring/status)
  tr_=$(wt_huawei_get "$gw" api/monitoring/traffic-statistics)
  bars=$(printf '%s' "$st" | wt_xml SignalIcon | tr -cd '0-9')
  nettype=$(printf '%s' "$st" | wt_xml CurrentNetworkTypeEx | tr -cd '0-9')
  users=$(printf '%s' "$st" | wt_xml CurrentWifiUser | tr -cd '0-9')
  rdl=$(printf '%s' "$tr_" | wt_xml CurrentDownloadRate | tr -cd '0-9' | awk 'NF { printf "%.2f", $1 * 8 / 1e6 }')
  rul=$(printf '%s' "$tr_" | wt_xml CurrentUploadRate   | tr -cd '0-9' | awk 'NF { printf "%.2f", $1 * 8 / 1e6 }')
fi

# --- Latency: router vs internet  (median avg max jitter loss)
set -- $(wt_ping "${gw:-192.0.2.1}" 10); g_avg=$(dash "$2"); g_max=$(dash "$3"); g_jit=$(dash "$4"); g_loss=$5
set -- $(wt_ping 1.1.1.1 10);            n_avg=$(dash "$2"); n_max=$(dash "$3"); n_jit=$(dash "$4"); n_loss=$5

# --- DNS lookup time (random name so it isn't cached)
dns_ms=$(dig "t$RANDOM$RANDOM.cloudflare.com" +tries=1 +time=3 2>/dev/null | awk '/Query time:/{print $4}')

# --- Download speed
dl=''
if [ "$BYTES" -gt 0 ]; then
  r=$(curl -s -m 90 -o /dev/null -w '%{size_download} %{time_starttransfer} %{time_total} %{http_code}' "https://speed.cloudflare.com/__down?bytes=$BYTES" 2>/dev/null)
  dl=$(printf '%s\n' "$r" | awk '{ d = $3 - $2; if ($4 == 200 && $1 > 0 && d > 0) printf "%.2f", $1 * 8 / 1e6 / d }')
fi

header='time,ssid,band,channel,wifi_signal,rssi,link_rx,link_tx,router_ping,router_ping_max,router_jitter,router_loss,net_ping,net_ping_max,net_jitter,net_loss,dns_ms,download_mbps,lte_bars,lte_type,wifi_users,house_dl_mbps,house_ul_mbps'
[ -s "$csv" ] || printf '%s\n' "$header" > "$csv"
now=$(date '+%Y-%m-%d %H:%M:%S')
row="$now,$(clean "$ssid"),$(clean "$band"),$(clean "$channel"),,$(clean "$rssi"),,$(clean "$tx"),$g_avg,$g_max,$g_jit,$g_loss,$n_avg,$n_max,$n_jit,$n_loss,$dns_ms,$dl,$bars,$nettype,$users,$rdl,$rul"
printf '%s\n' "$row" >> "$csv"

# Show the sample as "name = value" lines
printf '%s\n%s\n' "$header" "$row" | awk -F',' 'NR == 1 { for (i = 1; i <= NF; i++) h[i] = $i; next } { for (i = 1; i <= NF; i++) if ($i != "") printf "%-16s = %s\n", h[i], $i }'
echo "Saved to: $csv"
