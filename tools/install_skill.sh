#!/usr/bin/env bash
# Install the robotics-lab Claude Code skill from this repo into ~/.claude/skills/robotics-lab
# and prepare the local machine (Mac or Linux). Safe to run again.
set -euo pipefail
REPO=$(cd "$(dirname "$0")/.." && pwd)
SRC="$REPO/tools/claude-skill/robotics-lab"
DST="$HOME/.claude/skills/robotics-lab"
[ -d "$SRC" ] || { echo "ERROR: $SRC not found"; exit 1; }
[ "$REPO" = "$HOME/robotics_lab" ] || echo "NOTE: the skill expects this repo at ~/robotics_lab (it is at $REPO). Set LAB_DIR=$REPO when running lab.sh, or clone it there."
mkdir -p "$HOME/.claude/skills"
rsync -a --delete "$SRC/" "$DST/"
chmod +x "$DST"/bin/* "$DST"/pod/*.sh
echo "Installed skill -> $DST"

# SSH key (used for Runpod pods); never overwrite an existing key
if [ ! -f "$HOME/.ssh/id_ed25519.pub" ]; then
  echo "No ~/.ssh/id_ed25519 found. Create one now (press Enter for no passphrase, or set one):"
  ssh-keygen -t ed25519 -f "$HOME/.ssh/id_ed25519"
fi
echo
echo "Next steps:"
echo " 1. Add this PUBLIC key to your Runpod account (console.runpod.io -> Settings -> SSH Public Keys):"
echo "    $(cat "$HOME/.ssh/id_ed25519.pub")"
echo " 2. In Claude Code, connect the Runpod MCP (see ONBOARDING.md) and run /mcp to sign in."
echo " 3. Ask Claude: \"start my robotics lab\""
