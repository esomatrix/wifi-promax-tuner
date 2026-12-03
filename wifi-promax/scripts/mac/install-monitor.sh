#!/bin/bash
# Background monitor for macOS: takes a speed and ping sample every 30 minutes while you are logged in.
# It removes itself after 7 days, so it cannot keep using mobile data forever.
# Data use: about 2 MB per sample = roughly 96 MB a day if the Mac is awake all day.
#
#   bash install-monitor.sh                              install with the defaults above
#   bash install-monitor.sh --every 60 --bytes 1000000   lighter: about 24 MB a day
#   bash install-monitor.sh --days 3                     stop after 3 days
#   bash install-monitor.sh --status                     is it running, and until when?
#   bash install-monitor.sh --uninstall                  stop and remove it (your data is kept)
#
# No password is needed. macOS shows a "Background Items Added" notice the first time: that is this job.
. "$(cd "$(dirname "$0")" && pwd)/common.sh"
HERE="$(cd "$(dirname "$0")" && pwd)"
LABEL=com.wifituner.monitor
AGENTS="${WIFITUNER_AGENTS_DIR:-$HOME/Library/LaunchAgents}"
PLIST="$AGENTS/$LABEL.plist"
EVERY=30; DAYS=7; BYTES=2000000; MODE=install; LOAD=1
while [ $# -gt 0 ]; do
  case "$1" in
    --every)     EVERY=$2; shift 2 ;;
    --days)      DAYS=$2;  shift 2 ;;
    --bytes)     BYTES=$2; shift 2 ;;
    --uninstall) MODE=uninstall; shift ;;
    --status)    MODE=status;    shift ;;
    --no-load)   LOAD=0; shift ;;      # write the files but do not start the job (used for testing)
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done
case "$EVERY$DAYS$BYTES" in *[!0-9]*) echo "Options must be whole numbers." >&2; exit 2 ;; esac
uid=$(id -u)

if [ "$MODE" = status ]; then
  if launchctl print "gui/$uid/$LABEL" >/dev/null 2>&1; then echo "Monitor: running"; else echo "Monitor: not running"; fi
  [ -f "$PLIST" ] && echo "Job file: $PLIST" || echo "Job file: none"
  if [ -f "$WT_DATA/monitor-until" ]; then echo "Stops itself on: $(date -r "$(tr -cd '0-9' < "$WT_DATA/monitor-until")" '+%Y-%m-%d %H:%M')"; fi
  if [ -f "$WT_DATA/data.csv" ]; then echo "Samples so far: $(($(wc -l < "$WT_DATA/data.csv") - 1))  ($WT_DATA/data.csv)"; fi
  exit 0
fi

if [ "$MODE" = uninstall ]; then
  launchctl bootout "gui/$uid/$LABEL" 2>/dev/null
  rm -f "$PLIST" "$WT_DATA/monitor-until"
  echo "Monitor removed. Your data is kept in: $WT_DATA"
  exit 0
fi

[ "$EVERY" -lt 5 ] && EVERY=5
[ "$DAYS" -lt 1 ] && DAYS=1
mkdir -p "$WT_DATA" "$AGENTS" || exit 1
# Copy the tools next to the data, so the job keeps working even if the skill folder is removed.
for f in common.sh monitor.sh report.sh report-template.html install-monitor.sh; do cp "$HERE/$f" "$WT_DATA/$f" || exit 1; done
echo $(( $(date +%s) + DAYS * 86400 )) > "$WT_DATA/monitor-until"

esc() { printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'; }
D=$(esc "$WT_DATA"); A=$(esc "$AGENTS")
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/bash</string>
    <string>$D/monitor.sh</string>
    <string>--bytes</string>
    <string>$BYTES</string>
  </array>
  <key>EnvironmentVariables</key>
  <dict>
    <key>WIFITUNER_DATA</key><string>$D</string>
    <key>WIFITUNER_AGENTS_DIR</key><string>$A</string>
    <key>WIFITUNER_SCHEDULED</key><string>1</string>
  </dict>
  <key>StartInterval</key><integer>$((EVERY * 60))</integer>
  <key>RunAtLoad</key><true/>
  <key>ProcessType</key><string>Background</string>
  <key>StandardOutPath</key><string>/dev/null</string>
  <key>StandardErrorPath</key><string>$D/monitor-errors.log</string>
</dict>
</plist>
EOF
plutil -lint "$PLIST" >/dev/null || { echo "The job file came out invalid - nothing was started." >&2; rm -f "$PLIST"; exit 1; }

per_day=$(( (1440 / EVERY) * BYTES / 1000000 ))
if [ "$LOAD" = 1 ]; then
  launchctl bootout "gui/$uid/$LABEL" 2>/dev/null
  if launchctl bootstrap "gui/$uid" "$PLIST"; then
    echo "Monitor installed: a sample every $EVERY min for $DAYS days (up to about $per_day MB a day)."
  else
    echo "macOS refused to start the job. Nothing is running. Remove the leftovers with: bash \"$WT_DATA/install-monitor.sh\" --uninstall" >&2
    exit 1
  fi
else
  echo "Files written but the job was NOT started (--no-load): every $EVERY min for $DAYS days (up to about $per_day MB a day)."
fi
echo "Data folder : $WT_DATA"
echo "See results : bash \"$WT_DATA/report.sh\""
echo "Remove      : bash \"$WT_DATA/install-monitor.sh\" --uninstall"
