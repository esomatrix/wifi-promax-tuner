# Shared helpers for the macOS scripts. Sourced by the others, not run on its own.
# Everything here only reads information. Nothing is changed and nothing is sent anywhere
# except pings, DNS lookups and requests to your own router.
export LC_ALL=C
PATH=/usr/bin:/bin:/usr/sbin:/sbin

WT_DATA="${WIFITUNER_DATA:-$HOME/Library/Application Support/WifiTuner}"

wt_gateway()  { route -n get default 2>/dev/null | awk '/gateway:/{print $2; exit}'; }
wt_iface()    { route -n get default 2>/dev/null | awk '/interface:/{print $2; exit}'; }
wt_wifi_dev() { networksetup -listallhardwareports 2>/dev/null | awk '/Hardware Port: (Wi-Fi|AirPort)/{getline; print $2; exit}'; }

# Network service name for a device, e.g. en0 -> Wi-Fi
wt_service_for() {
  networksetup -listnetworkserviceorder 2>/dev/null | awk -v d="$1" '
    /^\([0-9*]+\) / { name = $0; sub(/^\([0-9*]+\) /, "", name) }
    index($0, "Device: " d ")") { print name; exit }'
}

# True if the value looks like a plain IPv4 address (so it is safe to put in a URL).
wt_is_ipv4() { case "$1" in ''|*[!0-9.]*) return 1 ;; *.*.*.*) return 0 ;; *) return 1 ;; esac; }

# wt_ping TARGET COUNT -> "median avg max jitter loss%"  ("-" where there is no value)
wt_ping() {
  ping -c "$2" -i 0.3 -W 2000 "$1" 2>/dev/null | awk -v n="$2" '
    / time=/ { v = $0; sub(/.*time=/, "", v); sub(/ ms.*/, "", v); t[++k] = v + 0 }
    END {
      loss = int(100 * (n - k) / n + 0.5)
      if (!k) { print "- - - - " loss; exit }
      sum = 0; max = 0; jit = 0
      for (i = 1; i <= k; i++) { sum += t[i]; if (t[i] > max) max = t[i]; if (i > 1) { d = t[i] - t[i-1]; jit += (d < 0 ? -d : d) } s[i] = t[i] }
      if (k > 1) jit = jit / (k - 1)
      for (i = 2; i <= k; i++) { x = s[i]; j = i - 1; while (j >= 1 && s[j] > x) { s[j+1] = s[j]; j-- } s[j+1] = x }
      printf "%.0f %.0f %.0f %.0f %d\n", s[int(k / 2) + 1], sum / k, max, jit, loss
    }'
}

# Saves the Mac's Wi-Fi details (as JSON) to the file $1. Takes a few seconds.
wt_wifi_snapshot() { system_profiler SPAirPortDataType -json 2>/dev/null > "$1" && [ -s "$1" ]; }

# wt_wifi_current FILE DEVICE -> one line, tab separated:
#   ssid  channel  band  width  rssi_dBm  noise_dBm  tx_rate_Mbps  phy  security
# Needs jq (built into macOS 15 and later). Prints nothing if jq is missing or Wi-Fi is off.
wt_wifi_current() {
  command -v jq >/dev/null 2>&1 || return 1
  jq -r --arg dev "$2" '
    .SPAirPortDataType[0].spairport_airport_interfaces[]? | select(._name == $dev)
    | .spairport_current_network_information // empty
    | [ (._name // ""), (.spairport_network_channel // ""), (.spairport_signal_noise // ""),
        (.spairport_network_rate // "" | tostring), (.spairport_network_phymode // ""),
        ((.spairport_security_mode // "") | sub("spairport_security_mode_"; "")) ] | @tsv' "$1" 2>/dev/null |
  awk -F'\t' '{
      ch = $2; sub(/ .*/, "", ch)
      band = ""; width = ""
      if (match($2, /\(.*\)/)) { inner = substr($2, RSTART + 1, RLENGTH - 2); n = split(inner, p, /, */); band = p[1]; if (n > 1) width = p[2] }
      rssi = $3; sub(/ dBm.*/, "", rssi)
      noise = $3; if (noise ~ /\//) { sub(/.*\/ */, "", noise); sub(/ dBm.*/, "", noise) } else noise = ""
      printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", $1, ch, band, width, rssi, noise, $4, $5, $6
  }'
}

# wt_wifi_others FILE DEVICE -> nearby networks, tab separated: band  channel  width  rssi  security  name
wt_wifi_others() {
  command -v jq >/dev/null 2>&1 || return 1
  jq -r --arg dev "$2" '
    .SPAirPortDataType[0].spairport_airport_interfaces[]? | select(._name == $dev)
    | (.spairport_airport_other_local_wireless_networks // [])[]
    | [ (.spairport_network_channel // ""), (.spairport_signal_noise // ""),
        ((.spairport_security_mode // "") | sub("spairport_security_mode_"; "")), (._name // "") ] | @tsv' "$1" 2>/dev/null |
  awk -F'\t' '{
      ch = $1; sub(/ .*/, "", ch)
      band = ""; width = ""
      if (match($1, /\(.*\)/)) { inner = substr($1, RSTART + 1, RLENGTH - 2); n = split(inner, p, /, */); band = p[1]; if (n > 1) width = p[2] }
      rssi = $2; sub(/ dBm.*/, "", rssi); if (rssi == "") rssi = "-"
      printf "%s\t%s\t%s\t%s\t%s\t%s\n", band, ch, width, rssi, $3, $4
  }' | sort -t "$(printf '\t')" -k1,1 -k2,2n
}

# Reads one XML value from stdin: wt_xml TagName
wt_xml() { tr -d '\r\n' | sed -n "s:.*<$1>\([^<]*\)</$1>.*:\1:p" | head -1; }

# Huawei 4G routers ("HiLink") answer a few status questions without a login.
# wt_huawei_init GATEWAY -> sets WT_HW_TOKEN / WT_HW_COOKIE, or returns 1 if this is not such a router.
wt_huawei_init() {
  local x
  x=$(curl -s -m 4 "http://$1/api/webserver/SesTokInfo" 2>/dev/null) || return 1
  WT_HW_TOKEN=$(printf '%s' "$x" | wt_xml TokInfo)
  [ -n "$WT_HW_TOKEN" ] || return 1
  WT_HW_COOKIE=$(printf '%s' "$x" | wt_xml SesInfo)
  WT_HW_COOKIE=${WT_HW_COOKIE#SessionID=}
}
wt_huawei_get() { curl -s -m 4 -H "__RequestVerificationToken: $WT_HW_TOKEN" -b "SessionID=$WT_HW_COOKIE" "http://$1/$2" 2>/dev/null; }
