#!/bin/bash
# Switches this Mac's Wi-Fi DNS to Cloudflare + Google (1.1.1.1 / 8.8.8.8), with a safety check and an exact undo.
# DNS is the service that turns website names into addresses. A slow one makes every page start slowly.
#
#   bash dns-tweak.sh --status   show the current setting (changes nothing)
#   bash dns-tweak.sh --apply    save the current setting, switch, test, and switch back by itself if the test fails
#   bash dns-tweak.sh --undo     put back exactly what was there before --apply
#
# Does not disconnect Wi-Fi. If macOS asks for an administrator password, run the same command
# yourself in Terminal with "sudo" in front. Nobody else should type that password for you.
. "$(cd "$(dirname "$0")" && pwd)/common.sh"
MODE="${1:---status}"
NEW="1.1.1.1 8.8.8.8 2606:4700:4700::1111 2001:4860:4860::8888"
state="$WT_DATA/dns-before.txt"

dev=$(wt_wifi_dev)
svc=$(wt_service_for "$dev")
[ -n "$svc" ] || { echo "Could not find the Wi-Fi network service on this Mac." >&2; exit 1; }

current() {   # prints AUTOMATIC, or the servers on one line
  local o; o=$(networksetup -getdnsservers "$svc" 2>/dev/null)
  case "$o" in *"aren't any"*|'') echo AUTOMATIC ;; *) printf '%s\n' "$o" | tr '\n' ' ' | sed 's/ *$//' ;; esac
}
set_dns() {   # $1 = AUTOMATIC or a list of servers
  if [ "$1" = AUTOMATIC ]; then networksetup -setdnsservers "$svc" empty; else networksetup -setdnsservers "$svc" $1; fi
}
own() { [ -n "$SUDO_USER" ] && chown "$SUDO_USER" "$@" 2>/dev/null; return 0; }
need_admin() {
  echo "macOS did not allow the change (it wants an administrator password)."
  echo "Nothing was changed. To do it, run this yourself in Terminal:"
  echo "  sudo bash \"$(cd "$(dirname "$0")" && pwd)/dns-tweak.sh\" $MODE"
}

case "$MODE" in
  --status)
    echo "Wi-Fi service : $svc ($dev)"
    echo "DNS setting   : $(current)"
    if [ -f "$state" ]; then echo "Saved original: $(cat "$state")  (run --undo to put it back)"; else echo "Saved original: none (--apply has not been run)"; fi
    ;;

  --apply)
    before=$(current)
    if [ "$before" = "$NEW" ]; then echo "Already set to $NEW. Nothing to do."; exit 0; fi
    # 1) Before touching anything: do the new servers answer from this network at all?
    ok=0
    for d in google.com cloudflare.com apple.com; do
      for s in 1.1.1.1 8.8.8.8; do
        if [ -n "$(dig @"$s" +short +tries=1 +time=3 "$d" 2>/dev/null | head -1)" ]; then ok=$((ok + 1)); break; fi
      done
    done
    if [ "$ok" -lt 2 ]; then echo "1.1.1.1 and 8.8.8.8 do not answer from this network ($ok/3 lookups worked). Nothing was changed."; exit 1; fi
    # 2) Save the original once. A second run must not overwrite it.
    mkdir -p "$WT_DATA" && own "$WT_DATA"
    created=0
    if [ ! -f "$state" ]; then printf '%s\n' "$before" > "$state"; own "$state"; created=1; fi
    # 3) Switch, then confirm the setting really changed.
    set_dns "$NEW" >/dev/null 2>&1
    if [ "$(current)" != "$NEW" ]; then
      [ "$created" = 1 ] && rm -f "$state"
      need_admin; exit 2
    fi
    dscacheutil -flushcache 2>/dev/null
    # 4) Self-test through the Mac's normal name lookup. If it fails, go straight back.
    ok=0
    for d in google.com cloudflare.com apple.com; do
      dscacheutil -q host -a name "$d" 2>/dev/null | grep -q 'ip_address' && ok=$((ok + 1))
    done
    if [ "$ok" -lt 2 ]; then
      set_dns "$(cat "$state")" >/dev/null 2>&1; dscacheutil -flushcache 2>/dev/null
      echo "Self-test FAILED ($ok/3) - switched back. DNS is now: $(current)"
      [ "$created" = 1 ] && rm -f "$state"
      exit 1
    fi
    echo "DNS was    : $(cat "$state")"
    echo "DNS is now : $(current)   (self-test passed $ok/3)"
    echo "Undo with  : bash \"$(cd "$(dirname "$0")" && pwd)/dns-tweak.sh\" --undo"
    ;;

  --undo)
    if [ ! -f "$state" ]; then echo "Nothing to undo: no saved original (current setting: $(current)). Nothing was changed."; exit 0; fi
    orig=$(cat "$state")
    set_dns "$orig" >/dev/null 2>&1
    if [ "$(current)" != "$orig" ]; then need_admin; exit 2; fi
    dscacheutil -flushcache 2>/dev/null
    rm -f "$state"
    echo "DNS put back to: $orig"
    ;;

  *) echo "Usage: bash dns-tweak.sh --status | --apply | --undo" >&2; exit 2 ;;
esac
