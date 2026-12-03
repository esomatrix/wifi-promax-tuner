#!/bin/sh
# Opens Wifi Dashboard ProMax next to the tuning, on macOS and Linux. It only watches.
#   sh open-dashboard.sh --check   says whether it is on this computer. Changes nothing.
#   sh open-dashboard.sh           starts it and opens the browser. Downloads it first if needed (about 50 KB).
#   sh open-dashboard.sh --stop    stops the copy this script started.
PORT="${WIFITUNER_DASH_PORT:-8765}"
URL="http://127.0.0.1:$PORT/"
HOME_DIR="${WIFITUNER_DASH_HOME:-$HOME/Wifi ProMax}"
PID_FILE="$HOME/.wifi-promax-dashboard.pid"
HERE=$(cd "$(dirname "$0")/.." && pwd)
case "$(uname -s)" in Darwin) SYSTEM=mac ;; *) SYSTEM=linux ;; esac
ZIP_URL="https://github.com/esomatrix/wifi-promax/releases/latest/download/wifi-promax-$SYSTEM.zip"

answers() { curl -s --max-time 5 "$URL" 2>/dev/null | grep -q "Wifi Dashboard ProMax"; }

find_it() {
  for d in "$HERE/dashboard" "$HOME_DIR/dashboard"; do
    if [ -f "$d/server.py" ]; then echo "$d"; return 0; fi
  done
  return 1
}

show() {
  [ -n "$WIFITUNER_NO_BROWSER" ] && return 0
  if [ "$SYSTEM" = mac ]; then open "$URL"; else xdg-open "$URL" >/dev/null 2>&1; fi
  return 0
}

case "$1" in
  --check)
    if answers; then echo "RUNNING $URL"
    elif d=$(find_it); then echo "FOUND $d"
    else echo "NOT HERE. Starting it downloads about 50 KB from $ZIP_URL into \"$HOME_DIR\"."
    fi
    exit 0 ;;
  --stop)
    pid=$(cat "$PID_FILE" 2>/dev/null)
    if [ -n "$pid" ] && ps -p "$pid" -o command= 2>/dev/null | grep -q "server.py"; then
      kill "$pid" && rm -f "$PID_FILE" && echo "STOPPED"
    else
      echo "This script has not started a dashboard that is still running."
    fi
    exit 0 ;;
  "") ;;
  *) echo "Unknown option: $1"; exit 2 ;;
esac

if answers; then show; echo "RUNNING $URL (it was already on)"; exit 0; fi
if ! python3 -c "import sys" >/dev/null 2>&1; then
  echo "PYTHON MISSING. The dashboard needs Python 3. Carry on without it."
  exit 1
fi
if ! DASH=$(find_it); then
  # Not here yet: get the published package, unpack it aside, and only then put it in place.
  if [ -e "$HOME_DIR" ]; then
    echo "\"$HOME_DIR\" exists but has no dashboard in it. Nothing was changed."
    exit 1
  fi
  TMP=$(mktemp -d) || exit 1
  trap 'rm -rf "$TMP"' EXIT
  if ! curl -fsSL --proto '=https' --proto-redir '=https' --max-time 120 -o "$TMP/p.zip" "$ZIP_URL"; then
    echo "The download did not work. Carry on without the dashboard."
    exit 1
  fi
  python3 -I -m zipfile -e "$TMP/p.zip" "$TMP/out" || exit 1
  if [ ! -f "$TMP/out/Wifi ProMax/dashboard/server.py" ]; then
    echo "The download was not the dashboard. Nothing was installed."
    exit 1
  fi
  mkdir -p "$(dirname "$HOME_DIR")" && mv "$TMP/out/Wifi ProMax" "$HOME_DIR" || exit 1
  chmod +x "$HOME_DIR"/*.command "$HOME_DIR"/*.sh 2>/dev/null
  DASH="$HOME_DIR/dashboard"
  echo "DOWNLOADED to $HOME_DIR"
fi
# --no-memory: with its page closed, this copy sends nothing.
nohup python3 "$DASH/server.py" --no-memory >/dev/null 2>&1 &
echo $! > "$PID_FILE"
i=0
while [ $i -lt 40 ]; do
  if answers; then show; echo "RUNNING $URL"; exit 0; fi
  sleep 0.5; i=$((i + 1))
done
kill "$(cat "$PID_FILE")" 2>/dev/null; rm -f "$PID_FILE"
echo "The dashboard did not start. Carry on without it."
exit 1
