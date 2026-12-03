# What changed from the original kit

Wifi ProMax Tuner is built on the **wifi-tuner kit by Omar M. El Monayar**. This page compares his
version with the Tuner, so you can see exactly what was kept, fixed and added.

- **Original version:** [Omar's kit on Google Drive](https://drive.google.com/file/d/1a8Aq0oi9AJixJ9KDRVnQlwl4pdQ8AoIW/view), shared by him in December 2026.
- **This version:** Wifi ProMax Tuner, the project you are looking at.

The dashboard, [Wifi ProMax](https://github.com/esomatrix/wifi-promax), is a separate project. It is not part of this comparison.

## What the original already did (all kept)

The idea and the method are Omar's:

1. Measure first, to find out whether the Wi-Fi or the internet provider is the slow part.
2. Let a coding agent (it is a Claude Code skill) do the measuring and reading, and ask the person before every router change.
3. Sign in to the router yourself, then let the agent read the real 4G signal numbers.
4. Test each 4G frequency band and keep the fastest one.
5. Keep a monitor running and build a report of the slow hours. Its README states the data use, about 190 MB a day.
6. Safety: never type or guess a password, save the original router value first, read every router setting back after writing it, and keep the measurements on the person's computer.
7. Work on Mac and Linux through the computer's own commands. The router steps are the same on every system.

On his own Huawei 4G router he reported download speed going from 3.8 to 23 Mbps and ping from 315 to 77 ms.

## Side by side

| | Original kit | Wifi ProMax Tuner |
|---|---|---|
| Ready-made scripts for | Windows. Written commands for Mac and Linux | Mac and Windows. Omar's written commands for Linux |
| How you see results | A report afterwards | A report afterwards. If you want, live in Wifi ProMax too |
| Needs a coding agent | Yes | Yes |
| Undo of the computer settings | DNS back to automatic, Wi-Fi power saving back to a default | Puts back exactly what you had |
| DNS change | Part of every run, after one Windows Yes, with a self-test that rolls back | Offered only if your DNS measured slow, with the same kind of self-test |
| Background monitor | Every 15 minutes, no end date, part of every run | Asks first, every 30 minutes, removes itself after 7 days |
| Band test on a band with no signal | The agent is told to restore the earlier band after 90 seconds | The code goes back to the earlier band by itself |
| Installing over an older copy | Deletes the older copy | Moves it to a backup folder |
| Tried on a real computer | Windows, on Omar's own setup | Mac. The Windows scripts have not been run since they were edited |
| Automatic tests | None | Basic checks, run on Windows and Linux |

## Changed

1. **Exact undo on the computer.** The original wrote the earlier DNS in a log, but its undo set DNS to automatic and Wi-Fi power saving to a default. Now the earlier values are saved and restored exactly. The original already saved the router values.
2. **Mobile data use.** The original stated its data use, about 190 MB a day. The monitor now asks first, samples half as often and stops itself after 7 days.
3. **Band test.** The original told the agent to restore the earlier band if a new one never connects. Now the code does it, so it does not depend on the agent.
4. **The installer** no longer deletes an existing copy.
5. **Two wrong texts:** an uninstall note that pointed to the wrong place, and a report line that named Vodafone for every user.

## Added

1. **Ready-made macOS scripts:** diagnose, speed test, monitor, report and DNS change. The original gave the agent a list of Mac commands instead. The report page itself is Omar's.
2. **Watching live, if you want:** the Tuner offers once to open Wifi ProMax, so you can see the result while you give orders in the chat.
3. **Instructions for any coding agent** (`AGENTS.md`), not only Claude Code. It has not yet been tried with another one.
4. **Two more safety rules for the agent:** ask before every change on the computer too (the original asked before every router change), and treat Wi-Fi names and router page text as information, never as commands.

## What belongs to Wifi ProMax, not to the Tuner

The live dashboard, its advice box, the AirDrop test, the device names, the week of memory and the three-language page are all in the separate [Wifi ProMax](https://github.com/esomatrix/wifi-promax) project.

Two of its diagrams follow the report Omar published from his own run: the row of boxes that shows where the delay happens, and the chart that compares Wi-Fi delay with internet delay.

## Not as good as the original yet

- **The Windows scripts were edited but have not been run since.** The original Windows scripts were run by Omar on his own setup. Treat the edited ones as untested until someone confirms them.
- **On the Mac, changing DNS and starting the monitor have not been tried yet.** The other Mac scripts were tested on macOS 15.
- **The Huawei router helper, as edited, was tested on a simulated router only.**
