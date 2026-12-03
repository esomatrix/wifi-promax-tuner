#!/bin/bash
# One-shot network diagnosis for macOS. Read-only: changes nothing.
# Usage: bash diagnose.sh        (takes about 30 seconds)
. "$(cd "$(dirname "$0")" && pwd)/common.sh"
H() { printf '\n=== %s ===\n' "$1"; }

tmp=$(mktemp -t wifituner) || exit 1
trap 'rm -f "$tmp"' EXIT

gw=$(wt_gateway); ifc=$(wt_iface); dev=$(wt_wifi_dev)

H 'Wi-Fi link'
if [ "$ifc" != "$dev" ]; then echo "Note: the internet is going through '$ifc', not Wi-Fi ('$dev'). Wi-Fi numbers below may not describe the connection in use."; fi
if wt_wifi_snapshot "$tmp"; then
  cur=$(wt_wifi_current "$tmp" "$dev")
  if [ -n "$cur" ]; then
    printf '%s\n' "$cur" | awk -F'\t' '{
      printf "Name (SSID)   : %s\nChannel       : %s\nBand          : %s\nChannel width : %s\nSignal (RSSI) : %s dBm\nNoise         : %s dBm\nTransmit rate : %s Mbps\nRadio type    : %s\nSecurity      : %s\n", $1, $2, $3, $4, $5, $6, $7, $8, $9
      if ($5 != "" && $6 != "") printf "Signal-to-noise: %d dB  (25+ good, under 15 poor)\n", $5 - $6 }'
    case "$cur" in *'<redacted>'*) echo "(macOS hides Wi-Fi names from command-line tools unless Location Services is allowed. Channels and signal are still correct.)";; esac
  elif ! command -v jq >/dev/null 2>&1; then
    echo "jq is not installed, so here is the raw text instead:"
    system_profiler SPAirPortDataType 2>/dev/null | sed -n '/Current Network Information:/,/Other Local Wi-Fi Networks:/p' | head -20
  else
    echo "Wi-Fi is off or not connected."
  fi
else
  echo "Could not read Wi-Fi details."
fi

H 'Gateway / DNS'
echo "Interface : $ifc"
echo "Gateway   : $gw"
svc=$(wt_service_for "$ifc")
set_dns=$(networksetup -getdnsservers "$svc" 2>/dev/null | tr '\n' ' ')
case "$set_dns" in *"aren't any"*|'') set_dns='automatic (from the router)';; esac
echo "DNS setting: $set_dns"
echo "DNS in use : $(scutil --dns 2>/dev/null | awk '/nameserver\[/{print $3}' | awk '!seen[$0]++' | head -4 | tr '\n' ' ')"

H 'Router identification'
if wt_is_ipv4 "$gw"; then
  url="http://$gw/"
  page=$(curl -s -m 5 -L --max-redirs 3 "$url" 2>/dev/null)
  # Some routers only answer on https, with a self-made certificate (-k accepts it for this local address only).
  if [ -z "$page" ]; then url="https://$gw/"; page=$(curl -s -k -m 5 -L --max-redirs 3 "$url" 2>/dev/null); fi
  if [ -n "$page" ]; then
    echo "Admin page : $url"
    title=$(printf '%s' "$page" | tr '\r\n' '  ' | sed -n 's:.*<[Tt][Ii][Tt][Ll][Ee][^>]*>\([^<]*\)</.*:\1:p' | tr -cd '[:print:]' | cut -c1-80)
    echo "HTTP title : $title"
    echo "Server     : $(curl -s -k -m 5 -I "$url" 2>/dev/null | tr -d '\r' | awk -F': ' 'tolower($1)=="server"{print $2; exit}' | tr -cd '[:print:]' | cut -c1-80)"
  else
    echo "No admin web page at http://$gw/ or https://$gw/."
    echo "That is normal for a phone hotspot or a managed access point. The router steps (Phase 4-5) will not apply on this network."
  fi
  if wt_huawei_init "$gw"; then
    echo "Huawei HiLink API detected"
    for p in api/device/basic_information api/net/current-plmn api/monitoring/status; do
      x=$(wt_huawei_get "$gw" "$p")
      for k in devicename FullName SignalIcon CurrentNetworkTypeEx CurrentWifiUser TotalWifiUser ConnectionStatus PrimaryDns; do
        v=$(printf '%s' "$x" | wt_xml "$k"); [ -n "$v" ] && printf '  %-22s: %s\n' "$k" "$(printf '%s' "$v" | tr -cd '[:print:]' | cut -c1-60)"
      done
    done
    echo "  (CurrentNetworkTypeEx 101 = LTE/4G, 1011 = LTE+; ConnectionStatus 901 = connected)"
  fi
else
  echo "No IPv4 gateway found - is the Mac connected?"
fi

H 'Latency: router (Wi-Fi) vs internet (ISP)'
for target in "$gw" 1.1.1.1 8.8.8.8; do
  [ -n "$target" ] || continue
  set -- $(wt_ping "$target" 20)
  if [ "$1" = "-" ]; then printf '%-15s no replies\n' "$target"
  else printf '%-15s median %4s ms | avg %4s | max %4s | loss %s%%\n' "$target" "$1" "$2" "$3" "$5"; fi
done

H 'DNS lookup time (uncached names)'
for d in "$gw" 1.1.1.1 8.8.8.8; do
  [ -n "$d" ] || continue
  ms=$(dig @"$d" "t$RANDOM$RANDOM.cloudflare.com" +tries=1 +time=2 2>/dev/null | awk '/Query time:/{print $4}')
  printf '%-15s %5s ms\n' "$d" "${ms:-timeout}"
done

H 'Nearby Wi-Fi networks (channel congestion)'
others=$(wt_wifi_others "$tmp" "$dev")
if [ -n "$others" ]; then
  printf '%-7s %-8s %-7s %-9s %-22s %s\n' Band Channel Width 'RSSI dBm' Security Name
  printf '%s\n' "$others" | awk -F'\t' '{ printf "%-7s %-8s %-7s %-9s %-22s %s\n", $1, $2, $3, $4, $5, $6 }'
  echo "2.4 GHz channels in use by neighbours: $(printf '%s\n' "$others" | awk -F'\t' '$1 ~ /^2/ { c[$2]++ } END { for (k in c) printf "ch%sx%d ", k, c[k] }')"
  echo "5 GHz channels in use by neighbours  : $(printf '%s\n' "$others" | awk -F'\t' '$1 ~ /^5/ { c[$2]++ } END { for (k in c) printf "ch%sx%d ", k, c[k] }')"
  echo "(Your own network is not in this list. See 'Wi-Fi link' above for its channel.)"
else
  echo "No nearby networks listed (none seen, or jq is missing)."
fi
