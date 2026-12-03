# What changed from the original kit

Wifi ProMax Tuner is built on the **wifi-tuner kit by Omar M. El Monayar**. This page compares his
version with this one, so you can see exactly what was kept, fixed and added.

- **Original version:** [Omar's kit on Google Drive](https://drive.google.com/file/d/1a8Aq0oi9AJixJ9KDRVnQlwl4pdQ8AoIW/view), shared by him in December 2026.
- **This version:** this project, and the separate Wifi ProMax project for the dashboard.

## What the original already did (all kept)

The idea and the method are Omar's:

1. Measure first, to find out whether the Wi-Fi or the internet provider is the slow part.
2. Let a coding agent do the measuring and reading, and ask the person before changing settings.
3. Sign in to the router yourself, then let the agent read the real 4G signal numbers.
4. Test each 4G frequency band and keep the fastest one.
5. Keep a monitor running and build a report of the slow hours.

On his own Huawei 4G router he reported download speed going from 3.8 to 23 Mbps and ping from 315 to 77 ms.

## Side by side

| | Original kit | This version |
|---|---|---|
| Works on | Windows | Windows, macOS and Linux |
| How you see results | A report page built afterwards | A live dashboard, plus the report |
| Needs a coding agent | Yes | No for the dashboard, yes for the tuning |
| Undo of the DNS change | Sets DNS back to automatic | Puts back exactly what you had |
| DNS change | Always applied | Offered only if your DNS measured slow |
| Background monitor | Every 15 minutes, no end date | Asks first, every 30 minutes, removes itself after 7 days |
| Band test on a band with no signal | Could leave the router offline until fixed by hand | Goes back to the earlier band by itself |
| Installing over an older copy | Deletes the older copy | Moves it to a backup folder |
| Language | English | English, Arabic and Swedish |
| Tells you what to do | In the agent's chat | One advice box on the dashboard |
| Tests | None | 46 automatic tests, run on Windows and Linux for every change and on a Mac before each release |

## Fixed

1. **Exact undo.** The original remembered nothing about your earlier DNS and power settings, so undo meant "automatic". Now the earlier values are saved first and restored exactly.
2. **Mobile data use.** The monitor used about 190 MB a day on a 4G plan without saying so. It now states its data use, asks first, samples half as often and stops itself.
3. **Outages during the band test.** A band that never connects no longer leaves you offline.
4. **The installer** no longer deletes an existing copy.
5. **Two wrong texts:** an uninstall note that pointed to the wrong place, and a report line that named Vodafone for every user.

## Added

1. **macOS support:** diagnose, speed test, monitor, report and DNS change. The report page itself is Omar's.
2. **The live dashboard:** one plain word for your Wi-Fi's health, signal, speed, delay, the networks around you, the devices on your network, and a chart of every stall.
3. **An AirDrop test** on the Mac, because AirDrop is a common cause of short stalls.
4. **Start files you double-click,** and a demo mode with made-up data.
5. **An advice box:** one plain instruction at the top, chosen from the readings.
6. **Arabic and Swedish.** Arabic comes with right-to-left layout.
7. **Names for your devices,** and a **New device** mark on anything that joins later.
8. **A week of memory,** to show which hours of the day are roughest.
9. **Linux support** for the dashboard.
10. **The tuner offers to open the dashboard,** so you can watch the result live while you give orders in the chat.
11. **Instructions for any coding agent** (`AGENTS.md`), not only Claude Code.
12. **Safety rules for the agent:** ask before every change on the computer too, never type a password, and treat Wi-Fi names and router page text as information, never as commands.

Two of the diagrams follow Omar's own report: the row of boxes that shows where the delay happens, and the chart that compares Wi-Fi delay with internet delay. In this version both are live.

## Not as good as the original yet

- **The Windows scripts were edited but have not been run since.** The original Windows scripts were run by Omar on his own setup. Treat the edited ones as untested until someone confirms them.
- **The Windows and Linux dashboards start and pass their tests on GitHub's computers, but have not been tried on a home computer with Wi-Fi.**
