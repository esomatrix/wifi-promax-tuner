# Router notes

## Huawei HiLink LTE routers (B311, B315, B525, B535, B618, E5186, E5576, many ISP-branded "4G CPE")
Gateway usually `192.168.8.1`. Detected by `/api/webserver/SesTokInfo` returning `<TokInfo>`.

### API (same-origin, user signed in in the browser)
| Purpose | Endpoint | Notes |
|---|---|---|
| Token | `GET /api/webserver/token` | use last 32 chars as `__RequestVerificationToken` header |
| Login state | `GET /api/user/state-login` | `State` 0 = in, −1 = out |
| Signal | `GET /api/device/signal` | rsrp, rsrq, sinr, band, pci, cell_id, dlbandwidth |
| Status | `GET /api/monitoring/status` | ConnectionStatus 901 = connected; CurrentNetworkTypeEx 101 = LTE |
| Device info | `GET /api/device/information` | firmware; **hide** Imei/Imsi/Iccid/Msisdn/Serial in any output |
| Band mode | `GET/POST /api/net/net-mode` | `<NetworkMode>` 00 auto, 03 LTE only; `<LTEBand>` hex mask |
| Feature flags | `GET /api/net/net-feature-switch` | `lteband_switch=0` = UI hides band lock (API often still works) |
| Wi-Fi basic | `GET/POST /api/wlan/basic-settings` | WifiChannel 0 = auto; ISP firmware may ignore POST |
| DHCP/DNS | `GET/POST /api/dhcp/settings` | ISP firmware may ignore DNS changes |

Error codes: `100003` no permission (not signed in, or setup wizard pending), `125002` missing/bad token, `100002` not supported.

### LTE band mask (hex, bit n-1 = Band n)
| Band | Freq | Mask |
|---|---|---|
| 1 | 2100 MHz | `1` |
| 3 | 1800 MHz | `4` |
| 7 | 2600 MHz | `40` |
| 8 | 900 MHz | `80` |
| 20 | 800 MHz | `80000` |
| 28 | 700 MHz | `8000000` |
| 38/40/41 | TDD 2600/2300/2500 | `2000000000` / `8000000000` / `10000000000` |
Combine with OR, e.g. Band 1+3 = `5`. `HT.maskFor([1,3])` computes it. `HT.supportedBands(originalMask)` lists what the router allows.

### Common bands by operator (verify against the router's own `band` reading)
- Egypt — Vodafone/Orange/Etisalat/WE: 1, 3, 8 (some 7/20/28/40 in places)
- Europe: 1, 3, 7, 8, 20, 28
- Gulf: 1, 3, 7, 8, 20, 28, 40
Test only bands the router supports **and** the operator plausibly uses; an absent band = ~90 s outage before revert.

### Quirks learned the hard way
- A pending **first-time setup wizard** blocks all settings APIs. Typing a URL to skip it **logs the user out**. Ask permission to press Next only when it re-saves the values already shown; the user types any new password.
- Session times out after ~5 idle minutes → `125002`/`100003`. Ask the user to sign in again; batch your work.
- Vodafone EG firmware: Wi-Fi channel list is 5–13 only (with 40 MHz Auto); POSTs to wlan basic-settings and DHCP DNS reply `OK` but are ignored. Bandwidth change through the menu works (Advanced → Wi-Fi → Wi-Fi Advanced Settings).
- Band change takes ~8–10 s to reconnect on an available band.

## TP-Link / Asus / Netgear / ISP fiber & cable routers
No standard API — use the web menu with the browser tools. Typical useful settings: Wi-Fi channel & width (2.4 GHz: 20 MHz on 1/6/11; 5 GHz: 80 MHz on a free non-DFS channel), separate 2.4/5 GHz SSIDs or band steering, official firmware update (menu → System/Firmware → Check), QoS/Smart QoS/SQM if present. Never touch WAN/PPPoE/VLAN settings.
