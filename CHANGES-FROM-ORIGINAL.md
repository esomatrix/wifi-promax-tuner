# What changed from the original kit

Wifi ProMax Tuner is built on the **wifi-tuner kit by Omar M. El Monayar**. This page compares his
version with the Tuner, so you can see exactly what was kept, fixed and added.

- **Original version:** [Omar's kit on Google Drive](https://drive.google.com/file/d/1a8Aq0oi9AJixJ9KDRVnQlwl4pdQ8AoIW/view), shared by him in December 2026.
- **This version:** Wifi ProMax Tuner, the project you are looking at.

The dashboard, [Wifi ProMax](https://github.com/esomatrix/wifi-promax), is a separate project. It is not part of this comparison.

## What the original already did (all kept)

The idea and the method are Omar's:

1. Measure first, to find out whether the Wi-Fi or the internet provider is the slow part.
2. Let a coding agent do the measuring and reading, and ask the person before changing settings.
3. Sign in to the router yourself, then let the agent read the real 4G signal numbers.
4. Test each 4G frequency band and keep the fastest one.
5. Keep a monitor running and build a report of the slow hours.

On his own Huawei 4G router he reported download speed going from 3.8 to 23 Mbps and ping from 315 to 77 ms.

## Side by side

| | Original kit | Wifi ProMax Tuner |
|---|---|---|
| Has scripts for | Windows | Mac and Windows |
| How you see results | A report afterwards | A report afterwards. If you want, live in Wifi ProMax too |
| Needs a coding agent | Yes | Yes |
| Undo of the DNS change | Sets DNS back to automatic | Puts back exactly what you had |
| DNS change | Always applied | Offered only if your DNS measured slow |
| Background monitor | Every 15 minutes, no end date | Asks first, every 30 minutes, removes itself after 7 days |
| Band test on a band with no signal | Could leave the router offline until fixed by hand | Goes back to the earlier band by itself |
| Installing over an older copy | Deletes the older copy | Moves it to a backup folder |
| Tried on a real computer | Windows, on Omar's own setup | Mac. The Windows scripts have not been run since they were edited |
| Automatic tests | None | Basic checks, run on Windows and Linux |

## Fixed

1. **Exact undo.** The original remembered nothing about your earlier DNS and power settings, so undo meant "automatic". Now the earlier values are saved first and restored exactly.
2. **Mobile data use.** The monitor used about 190 MB a day on a 4G plan without saying so. It now states its data use, asks first, samples half as often and stops itself.
3. **Outages during the band test.** A band that never connects no longer leaves you offline.
4. **The installer** no longer deletes an existing copy.
5. **Two wrong texts:** an uninstall note that pointed to the wrong place, and a report line that named Vodafone for every user.

## Added

1. **macOS support:** diagnose, speed test, monitor, report and DNS change. The report page itself is Omar's.
2. **Watching live, if you want:** the Tuner offers once to open Wifi ProMax, so you can see the result while you give orders in the chat.
3. **Instructions for any coding agent** (`AGENTS.md`), not only Claude Code. It has not yet been tried with another one.
4. **Safety rules for the agent:** ask before every change on the computer too, never type a password, and treat Wi-Fi names and router page text as information, never as commands.

## What belongs to Wifi ProMax, not to the Tuner

The live dashboard, its advice box, the AirDrop test, the device names, the week of memory and the three-language page are all in the separate [Wifi ProMax](https://github.com/esomatrix/wifi-promax) project.

Two of its diagrams follow Omar's own report: the row of boxes that shows where the delay happens, and the chart that compares Wi-Fi delay with internet delay.

## Not as good as the original yet

- **The Windows scripts were edited but have not been run since.** The original Windows scripts were run by Omar on his own setup. Treat the edited ones as untested until someone confirms them.
- **On the Mac, changing DNS and starting the monitor have not been tried yet.** The other Mac scripts were tested on macOS 15.
- **The Huawei router helper, as edited, was tested on a simulated router only.**
