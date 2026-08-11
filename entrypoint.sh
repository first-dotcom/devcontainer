#!/usr/bin/env bash
# Container startup, run as ROOT by the compose `command`. Order matters.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 1. Default-deny egress firewall (needs root + NET_ADMIN/NET_RAW).
bash "$HERE/firewall/init.sh"

# 2. Managed settings at the HIGHEST precedence tier, so they beat any
#    project-scope .claude/settings.json in the repo you copied this into.
mkdir -p /etc/claude-code
cp "$HERE/claude/settings.json" /etc/claude-code/managed-settings.json

# 3. ccstatusline's widget config. Lives outside the claude_home volume, so it is
#    rewritten every start (a fresh container would otherwise have none).
mkdir -p /home/node/.config/ccstatusline
cat > /home/node/.config/ccstatusline/settings.json <<'JSON'
{
  "version": 3,
  "colorLevel": 2,
  "powerline": { "enabled": false, "separators": [""], "separatorInvertBackground": [false], "startCaps": [], "endCaps": [], "theme": "galaxy", "autoAlign": false, "continueThemeAcrossLines": false },
  "lines": [
    [
      { "id": "1", "type": "model" },
      { "id": "2", "type": "separator" },
      { "id": "3", "type": "context-percentage" },
      { "id": "4", "type": "separator" },
      { "id": "5", "type": "session-cost" },
      { "id": "6", "type": "separator" },
      { "id": "7", "type": "session-clock" }
    ],
    [
      { "id": "8", "type": "git-branch" },
      { "id": "9", "type": "separator" },
      { "id": "10", "type": "git-worktree" }
    ]
  ]
}
JSON

# 4. Mirror the host's plugins into the writable claude_home volume.
mkdir -p /home/node/.claude
bash "$HERE/claude/plugin-sync.sh"

# 5. Claude Code reads ~/.claude.json (project state, MCP approvals) from $HOME
#    directly — that path is NOT in the claude_home volume, so it would be lost on
#    every recreate. Symlink it into the volume to persist it.
ln -sf /home/node/.claude/claude.json /home/node/.claude.json

# 6. Register ccstatusline as Claude's statusLine command (in the volume).
bash "$HERE/claude/statusline-setup.sh"

# 7. Copy repo-root/ OUT to the repo root — Claude reads CLAUDE.md,
#    .mcp.json and .claude/skills/ from there, not from this folder. `-n` never
#    overwrites, so this is a no-op on every start after the first, and it can
#    never clobber your edits. Loud on purpose: files appearing in your repo
#    that you can't explain are a bug.
if [ -d "$HERE/repo-root" ]; then
  cp -rn "$HERE/repo-root/." /workspace/ 2>/dev/null || true
  echo "[repo-root] CLAUDE.md / .mcp.json / .claude/skills/ are at the repo root"
fi

# 7b. Carry the host's git identity in. Without it the FIRST commit an agent
#     makes dies with "Committer identity unknown", mid-task, and it has to stop
#     and work around it. Copied, not mounted, so git can still write config
#     inside the container. Signing is stripped: your GPG/SSH key is not in here,
#     and gpgsign=true turns every commit into a failure that looks like a git
#     bug rather than a missing key.
if [ -f /seed/gitconfig ]; then
  cp /seed/gitconfig /home/node/.gitconfig
  chown node:node /home/node/.gitconfig
  su node -c 'git config --global --unset-all commit.gpgsign; \
              git config --global --unset-all tag.gpgsign; \
              git config --global --unset-all gpg.format; \
              git config --global --unset-all user.signingkey' 2>/dev/null || true
  su node -c 'git config --global --add safe.directory "*"' 2>/dev/null || true
  echo "[git] identity: $(su node -c 'git config --global user.name') <$(su node -c 'git config --global user.email')> (signing stripped)"
else
  echo "[git] WARNING: no ~/.gitconfig on the host — commits will fail until you set user.name/user.email"
fi

# 7c. Say where the datastores are. They're always running, and an agent that
#     doesn't know they exist writes a docker-compose.yml it cannot run — there
#     is no docker CLI or socket in here on purpose.
echo "[services] postgres://${POSTGRES_USER:-app}:${POSTGRES_PASSWORD:-app}@postgres:5432/${POSTGRES_DB:-app} · redis://redis:6379"
echo "[services] not exported as DATABASE_URL/REDIS_URL — an export beats a project's own .env; put them in the project's env file"

# 8. Empty named volumes mount ROOT-OWNED; hand them to `node`. So are the
#    repo-root/ files copied above, since this script runs as root.
#    - /usr/local/lib/node_modules + /usr/local/bin: repeated from the Dockerfile
#      because THIS SERVICE RUNS AS ROOT, so any `docker exec` npm install
#      re-creates root-owned files and re-breaks Claude Code's self-update.
#    - /home/node/.claude/settings.json is named EXPLICITLY: the chown below is
#      non-recursive on purpose (the volume holds thousands of session/history
#      files and -R is slow), so a fresh volume would otherwise leave that file
#      root-owned and Claude couldn't persist theme/statusline changes.
chown -R node:node /home/node/.config
chown -R node:node /home/node/.claude/plugins
chown -R node:node /usr/local/lib/node_modules /usr/local/bin
chown node:node /home/node/.claude /home/node/.claude/settings.json /workspace/node_modules
chown -R node:node /workspace/CLAUDE.md /workspace/.mcp.json /workspace/.claude 2>/dev/null || true

# 9. Nothing to serve — the container is a shell you attach to.
exec sleep infinity
