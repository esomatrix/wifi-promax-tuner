#!/bin/bash
# Installs the "wifi-promax" skill for Claude Code on macOS or Linux (current user). No password needed.
# Usage, from the unzipped folder:  bash install.sh
# If an older copy is already installed, it is moved aside as a backup, not deleted.
src="$(cd "$(dirname "$0")" && pwd)/wifi-promax"
dest="$HOME/.claude/skills/wifi-promax"
[ -f "$src/SKILL.md" ] || { echo "SKILL.md not found next to this script." >&2; exit 1; }
mkdir -p "$HOME/.claude/skills" || exit 1
if [ -e "$dest" ]; then
  # Backups live outside the skills folder so Claude Code does not load them as a second skill.
  backup="$HOME/.claude/skill-backups/wifi-promax-$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$HOME/.claude/skill-backups" && mv "$dest" "$backup" || exit 1
  echo "Existing copy moved to $backup"
fi
cp -R "$src" "$dest" || exit 1
echo "Installed to $dest"
echo "Open Claude Code (any folder) and say:  tune my wifi"
