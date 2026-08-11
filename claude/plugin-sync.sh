#!/bin/bash
# Mirror the host's Claude Code plugins into the container on EVERY start, so a
# plugin installed/updated on the host shows up after a container restart. The
# HOST IS THE SOURCE OF TRUTH: plugins installed only inside the container are
# discarded here. Runs as root from entrypoint.sh.
set -euo pipefail

SEED_PLUGINS=/seed/claude-plugins
SEED_SETTINGS=/seed/claude-user-settings.json
DEST=/home/node/.claude/plugins
MANAGED=/etc/claude-code/managed-settings.json

# No host plugins mounted (or ~/.claude/plugins doesn't exist on the host) —
# nothing to do. Claude Code still works; you just have no plugins.
if [ ! -d "$SEED_PLUGINS" ] || [ -z "$(ls -A "$SEED_PLUGINS" 2>/dev/null)" ]; then
  echo "[plugin-sync] no host plugins at $SEED_PLUGINS — skipping"
  mkdir -p "$DEST"
else
  # rm+copy (not copy-over): Claude Code refreshes marketplaces by rm+re-clone,
  # so plugins removed on the host must not linger in the container.
  rm -rf "$DEST"
  mkdir -p "$DEST"
  cp -a "$SEED_PLUGINS/." "$DEST/"

  # Rewrite host install paths (/Users/<name>/.claude/plugins/...) to container
  # paths.
  sed -i -E 's#[^"]*/\.claude/plugins/#/home/node/.claude/plugins/#g' \
    "$DEST/installed_plugins.json" "$DEST/known_marketplaces.json" 2>/dev/null || true

  # Drop the host's PID bookkeeping — meaningless, and actively harmful, here.
  #
  # cache/<mkt>/<plugin>/<ver>/.in_use/<pid> is a refcount: one entry per LIVE
  # claude process using that cached version. The copy above drags the HOST's
  # pids into a container where they name entirely different processes:
  #   - dead pid  → the sweep garbage-collects the cached version; an enabled
  #                 plugin then reports `Plugin "x" not cached at ...` until
  #                 /plugins refetches it.
  #   - live pid  → WORSE. Container pid namespaces start at 1, so a low host pid
  #                 easily collides with a real container process, pinning a
  #                 stale cache version that never gets cleaned up.
  # A freshly-synced container has no live claude processes, so the correct state
  # is an EMPTY .in_use — what the sweep would converge on anyway.
  #
  # .last_inuse_sweep is the host's "I swept recently" timestamp; inherited, it
  # makes the container skip its own first sweep.
  find "$DEST/cache" -type d -name .in_use -exec rm -rf {} + 2>/dev/null || true
  rm -f "$DEST/.last_inuse_sweep"
fi

# Carry the host's plugin enablement + third-party marketplaces into the managed
# settings, so newly installed host plugins are enabled without hand-editing
# claude/settings.json.
#
# Skipped if the host settings file wasn't mounted as a FILE — note that Docker
# creates a DIRECTORY at the mount source when the host path is missing, so a
# host without ~/.claude/settings.json lands here silently.
if [ -f "$SEED_SETTINGS" ]; then
  node -e '
    const fs = require("fs");
    const managed = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
    const host = JSON.parse(fs.readFileSync(process.argv[2], "utf8"));
    if (host.enabledPlugins) managed.enabledPlugins = host.enabledPlugins;
    if (host.extraKnownMarketplaces) managed.extraKnownMarketplaces = host.extraKnownMarketplaces;
    fs.writeFileSync(process.argv[1], JSON.stringify(managed, null, 2) + "\n");
  ' "$MANAGED" "$SEED_SETTINGS"
else
  echo "[plugin-sync] no host settings at $SEED_SETTINGS — keeping managed defaults"
fi
