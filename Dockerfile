# Debian-based image that already ships Node 20 + npm and a non-root `node` user
# (uid 1000). Claude Code's --dangerously-skip-permissions is blocked when run as
# root, so interactive use runs as that non-root user.
#
# Deliberately minimal: this image is the Claude Code runtime, not your project's
# toolchain. Add language runtimes / browsers / CLIs here as the project needs
# them (see README "Adding to the image").
FROM node:20-bookworm

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    git \
    curl \
    unzip \
    ca-certificates \
    iptables \
    ipset \
    dnsutils \
    iproute2 \
  && rm -rf /var/lib/apt/lists/*

# Claude Code itself — the agent this devcontainer exists to run.
# Installed globally as root so the non-root node user can invoke `claude`.
#
# PINNED, and deliberately so. Unpinned, this layer is cached at whatever version
# was current the day the image was first built and NEVER moves again — and
# because `docker compose up --force-recreate` rebuilds the container from the
# IMAGE, every recreate throws away the running container's self-update and drops
# back to that stale version. The symptom is silent: no error, just newer models
# missing from /model until the background auto-update lands ~12 min later.
#
# Bump this when the baseline drifts far from your host (`claude --version` on
# both). Between bumps the chown below lets Claude's own auto-update carry the
# container forward, so this pin is a floor, not a ceiling.
RUN npm install -g @anthropic-ai/claude-code@2.1.219

# ccstatusline — the statusline renderer Claude Code invokes (its config is
# written to the claude_home volume at startup). Baked into the image here so it
# survives `up --force-recreate`; a hand-install inside the container is lost on
# recreate and the statusline silently breaks.
RUN npm install -g ccstatusline

# Hand the global npm tree to `node`. Claude Code self-updates by re-running
# `npm install -g @anthropic-ai/claude-code@<version>` AS THE INVOKING USER,
# which is `node` (devcontainer.json remoteUser). Left root-owned, every update
# dies with {"outcome":"failed","status":"no_permissions"} in
# ~/.claude/.last-update-result.json and the container silently rots on whatever
# version the image was built with. Nothing surfaces this in the UI.
#
# NOTE: the compose service runs as root, so a `docker exec` npm install
# re-creates root-owned files here and re-breaks updates. entrypoint.sh repeats
# this chown on every start for exactly that reason.
RUN chown -R node:node /usr/local/lib/node_modules /usr/local/bin

USER node
WORKDIR /workspace
