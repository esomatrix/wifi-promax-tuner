# macOS and Linux

## macOS: use the scripts in `scripts/mac/`
| Task | Script | Changes anything? |
|---|---|---|
| Diagnose | `diagnose.sh` | No |
| Speed test (about 10 MB) | `speedtest.sh [--down BYTES] [--up BYTES] [--runs N]` | No |
| One monitor sample (about 2 MB) | `monitor.sh [--bytes N] [--data-dir DIR]` | Adds a line to `data.csv` |
| Background monitor | `install-monitor.sh [--every MIN] [--days N] [--bytes N]`, `--status`, `--uninstall` | Adds a login job that removes itself after `--days` |
| Report page | `report.sh [--no-open]` | Writes `report.html` |
| DNS change | `dns-tweak.sh --status`, `--apply`, `--undo` | `--apply` and `--undo` change the Wi-Fi DNS setting |

Notes:
- Data folder: `~/Library/Application Support/WifiTuner`.
- macOS 15 hides Wi-Fi names (`<redacted>`) from command-line tools unless Location Services is allowed. Channel, band, width and signal are still reported.
- Signal on a Mac is RSSI in dBm, not a percentage: −50 or better is strong, −60s fine, −70s weak, below −80 poor.
- `diagnose.sh` and `monitor.sh` read Wi-Fi details with `jq`, which is built into macOS 15 and later. Without it they print the raw text and skip those fields.
- There is no Wi-Fi power-saving switch to change on a Mac.

## Linux: no scripts, use these commands
| Task | Command |
|---|---|
| Wi-Fi link | `iw dev`, `iw dev <if> link`, `nmcli -f ACTIVE,SSID,CHAN,SIGNAL,RATE dev wifi` |
| Gateway | `ip route show default` |
| Ping | `ping -c 20 <gw>` / `ping -c 20 1.1.1.1` |
| Nearby networks | `nmcli -f SSID,CHAN,SIGNAL dev wifi list` |
| DNS timing | `dig @1.1.1.1 example.com` (Query time) |
| Speed test | `curl -o /dev/null -w '%{speed_download}' 'https://speed.cloudflare.com/__down?bytes=4000000'` (bytes/s ×8/1e6) |
| DNS change | `nmcli con mod <con> ipv4.dns "1.1.1.1 8.8.8.8" ipv4.ignore-auto-dns yes && nmcli con up <con>` (note the old value first; ask the user) |
| Monitor | `cron` / systemd timer |

Router steps (Phase 4–5) are identical on every system: they run in the browser.
