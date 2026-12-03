# Where this project came from

This project started from the "wifi-tuner" kit for coding agents made by **Omar M. El Monayar**.
He shared it publicly as a zip file in December 2026, for anyone to hand to a coding agent such as
Claude Code. Thank you, Omar: the idea, the skill's phases and the router work are his.
[CHANGES-FROM-ORIGINAL.md](CHANGES-FROM-ORIGINAL.md) compares his version with this one.

## Files that come from Omar's kit (edited since)

- `wifi-promax/SKILL.md`
- `wifi-promax/reference/routers.md`, `wifi-promax/reference/signal.md`, `wifi-promax/reference/other-os.md`
- `wifi-promax/scripts/*.ps1`, except `open-dashboard.ps1`
- `wifi-promax/scripts/huawei-lte.js`
- `wifi-promax/scripts/mac/report-template.html` (his Windows report page, almost unchanged)
- `install.ps1`

## Files rewritten for macOS, based on his Windows scripts

- The other files in `wifi-promax/scripts/mac/`. They do the same jobs as his scripts and share a few lines with them.

## Files written new for this project

- `AGENTS.md`, `install.sh`, `.github/`
- `wifi-promax/scripts/open-dashboard.sh` and `open-dashboard.ps1`

## License

The MIT license in `NEW-FILES-TERMS.txt` covers the files written new for this project, and our own work in the macOS scripts.

The files from Omar's kit remain his. The kit itself carried no written license. They are included
here with credit, on the understanding that he shared them for everyone to use. If he asks for a
different credit, different terms, or their removal, that will be done.
