# Wifi ProMax Tuner

Give this to a coding agent. It finds out why your internet is slow and, with your yes, makes it better.

**Did it help you?** Please press **Star** at the top of this page. It helps other people find it.

Built on the wifi-tuner kit by **Omar M. El Monayar**. See [what changed from his original](CHANGES-FROM-ORIGINAL.md) and [which files are his](NOTICE.md).

Only want to see what is wrong, without AI? Use the separate [Wifi ProMax](https://github.com/esomatrix/wifi-promax) project instead.

## How to use it

You do not download this part yourself. Copy one sentence and give it to your coding agent:

| Language | Sentence |
|---|---|
| English | `Open https://github.com/esomatrix/wifi-promax-tuner, read AGENTS.md and follow it on this computer. Find out why my internet is slow. Measure first, and ask me before every change.` |
| العربية | `افتح https://github.com/esomatrix/wifi-promax-tuner واقرأ AGENTS.md ونفّذه على هذا الكمبيوتر. شوف سبب بطء الإنترنت عندي. قيس أول، واسألني قبل أي تغيير.` |
| Svenska | `Öppna https://github.com/esomatrix/wifi-promax-tuner, läs AGENTS.md och följ instruktionerna på den här datorn. Ta reda på varför mitt internet är långsamt. Mät först och fråga mig före varje ändring.` |

The agent must run **on your own computer**, like Claude Code or Codex. A normal chat website cannot reach your network.

**Claude Code users** can also install it once and then say **`tune my wifi`**. From this folder, run `bash install.sh` (macOS) or `.\install.ps1` (Windows). It goes to `~/.claude/skills/wifi-promax`. An older copy is moved to `~/.claude/skill-backups`, not deleted.

What the agent does, in order:

1. **Diagnose.** Finds out whether the slowness is your Wi-Fi or your internet provider. Changes nothing.
2. **Live dashboard.** Asks if you want to watch the result live. If you say yes, it opens [Wifi ProMax](https://github.com/esomatrix/wifi-promax) in your browser, and downloads it first if needed (about 50 KB). You control everything from the chat. The dashboard only shows.
3. **DNS change.** Offered only if your router's DNS measured slow. Saves the old setting and can put it back exactly.
4. **Background monitor.** Optional. Asks first, samples every 30 minutes, removes itself after 7 days.
5. **Router tuning.** You sign in to the router yourself. The agent reads the signal and, on Huawei 4G routers, tests which frequency band is fastest.
6. **Report.** Before and after numbers, and how to undo each change.

It helps most on 4G routers, especially Huawei. On other routers it mainly finds the problem.

## Safety

- It asks before every change, saves the old value, and tells you how to undo it.
- It never types or stores a password. You sign in to the router yourself.
- No unofficial firmware and no factory resets.

## What has been tested

| Part | Status |
|---|---|
| macOS scripts | Tested on macOS 15, except changing DNS and starting the background job |
| Windows scripts | Edited, and **not run since** |
| Huawei router helper | Tested against a simulated router only |
| Agents | Written for any coding agent. **Not yet tried with one other than Claude Code** |

## License

[NEW-FILES-TERMS.txt](NEW-FILES-TERMS.txt) (MIT) covers the new files only. Omar's files remain his. [NOTICE.md](NOTICE.md) lists them.
