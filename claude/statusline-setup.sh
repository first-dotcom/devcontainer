#!/usr/bin/env bash
# Register ccstatusline as Claude Code's status line on EVERY container start —
# including a freshly-created (empty) claude_home volume — with no manual step.
#
# Background: ccstatusline is installed globally in the image and its widget
# config is written by entrypoint.sh. Neither makes Claude Code actually CALL it.
# The missing piece is the "statusLine" command object in Claude's own settings,
# which lives in ~/.claude/settings.json — inside the claude_home volume, and a
# brand-new volume starts empty. So we (re)write it here on every start.
#
# The command is the bare "ccstatusline" (the global binary) — no npx, so it
# needs no network and survives the default-deny egress firewall.
#
# Runs as ROOT from entrypoint.sh; the caller chowns the file afterward.
set -euo pipefail

SETTINGS=/home/node/.claude/settings.json

# MERGE into any existing settings so a user-set theme (or other keys) survives a
# recreate; create the file if the volume is fresh.
mkdir -p /home/node/.claude
node -e '
  const fs = require("fs");
  const p = process.argv[1];
  let s = {};
  try { s = JSON.parse(fs.readFileSync(p, "utf8")); } catch {}
  s.statusLine = { type: "command", command: "ccstatusline", padding: 0 };
  fs.writeFileSync(p, JSON.stringify(s, null, 2) + "\n");
' "$SETTINGS"
