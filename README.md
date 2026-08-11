# Claude Code devcontainer template

Drop this into any repo and Claude Code runs in a container: full permissions,
but it can only reach hosts you allowlisted. Your host's plugins come along, and
you log in once.

One container. No database, no services, no framework — add those when the
project has an opinion.

## Use it

1. Copy this folder into your repo as `.devcontainer/`
2. Open `.devcontainer/.env` and change `changeme` to the project name

That's the only edit.

**VS Code:** open the repo → *Reopen in Container* → run `claude` → `/login`.

**Terminal:**

```sh
docker compose -f .devcontainer/docker-compose.yml up -d --build
docker compose -f .devcontainer/docker-compose.yml exec -u node app bash
claude
```

First build takes ~2 min. `/login` once — it survives rebuilds. Claude starts in
bypass-permissions mode already; no flag.

Startup drops `CLAUDE.md`, `.mcp.json` and `.claude/skills/` at the repo root
(that's where Claude reads them). It never overwrites a file you already have.

Later: same commands with `up -d` to start and `stop` to stop.

## Check it works

```sh
claude --version                    # matches the pin in the Dockerfile
curl -m 5 https://example.com       # hangs, then fails — firewall is on
curl -m 5 https://api.anthropic.com # connects — allowlist works
```

Then rebuild the container (`up -d --force-recreate`) and run `claude` again:
still logged in, plugins still there. That's the whole point of the design.

## What's inside

```
.devcontainer/
├── .env                  ← the only thing you edit: the project name
├── devcontainer.json       VS Code's entry point
├── docker-compose.yml      the one container: its volumes and mounts
├── Dockerfile              Node 20 + a pinned Claude Code + ccstatusline
├── entrypoint.sh           what runs at startup, as root, before dropping to node
│
├── claude/               ── Claude Code's own setup
│   ├── settings.json         permissions + which plugins are on
│   ├── plugin-sync.sh        copies your Mac's plugins in, every start
│   └── statusline-setup.sh   registers the statusline
│
├── firewall/             ── what the container is allowed to reach
│   ├── allow-domains.txt     the allowlist — append here
│   └── init.sh               applies it; shouldn't need edits
│
└── repo-root/            ── NOT container config — copied OUT to your repo root
    ├── CLAUDE.md             your working rules — ready to use, nothing to fill in
    ├── .mcp.json             MCP servers (sequential-thinking)
    └── .claude/skills/       karpathy-guidelines, stop-slop, docs-memory-cleanup
```

`claude/` and `firewall/` stay inside the container. `repo-root/` is the odd one
out: `entrypoint.sh` copies its contents to your repo root on first start,
because Claude reads `CLAUDE.md`, `.mcp.json` and `.claude/skills/` from there,
not from here. Delete the folder if you don't want them.

## Full permissions is on

`claude/settings.json` sets `bypassPermissions` at the managed tier, which beats
any project-level settings. That's what makes this frictionless — and the
firewall is what makes it safe, since the agent can't reach anything you didn't
allowlist. Widen the allowlist carelessly and you've widened this too.

## Something hangs? It's the firewall

A blocked host doesn't error — it **hangs**, then times out. That's the tell. You
don't have to know your hosts up front; fixing it live takes seconds.

Open a root shell (the container runs as root; `-u node` is what makes it not):

```sh
docker compose -f .devcontainer/docker-compose.yml exec app bash
```

Then either add the host:

```sh
echo "api.whatever.com" >> /workspace/.devcontainer/firewall/allow-domains.txt
bash /devcontainer/firewall/init.sh          # re-applies; safe to repeat
```

…or, turn the firewall off for now:

```sh
iptables -P OUTPUT ACCEPT
```

That lasts until the container restarts, which puts it back on. Use it to get
unstuck, then add the real host afterwards.

Not sure which host to add? Watch what's timing out — `curl -m 5 https://<host>`
tells you immediately whether a host is reachable.

## Editing it

| I want to… | edit |
|---|---|
| reach a new host | `firewall/allow-domains.txt` — append a line |
| add a tool to the image | `Dockerfile`, before `USER node` |
| change what runs at startup | `entrypoint.sh` |
| turn off full permissions | `claude/settings.json` |
| add an MCP server | `.mcp.json` at the repo root |
| stop the copied-out files appearing | delete `repo-root/` |

`firewall/init.sh`, `claude/plugin-sync.sh` and `claude/statusline-setup.sh`
shouldn't need edits.

## How plugins, skills and MCP get in

Three mechanisms, three different silent failures.

**Plugins** (superpowers, context7, code-simplifier, stripe, …) come from your
host's `~/.claude/plugins`, mounted read-only and copied in on every start. Your
host is the source of truth: install on the Mac, restart the container, they're
in. Anything installed only inside the container is wiped next start. The list in
`claude/settings.json` is just a fallback for a machine that doesn't have them —
there, run `/plugins` once and the marketplaces clone from github.

**Skills** live in the repo's `.claude/skills/`, per project. The three you wrote
ship in `repo-root/`. Third-party ones are one command each, from the repo root:

```sh
npx skills add pbakaus/impeccable        # frontend design / UI critique
npx skills add https://docs.stripe.com   # stripe-docs, best-practices, …
```

Reinstalling **replaces** the skill directory — local edits to one are lost.

**MCP servers** come from `.mcp.json` at the repo root — `repo-root/` puts
sequential-thinking there. `enableAllProjectMcpServers` auto-approves them, so
no trust prompt.

All three need the firewall. Enable something without allowlisting its endpoint
and it fails *silently* — tools appear, then every call hangs.

## Traps this encodes (each one fails silently)

- **Pinned Claude Code version.** Unpinned, the image layer caches at whatever
  was current on first build and never moves. Every `--force-recreate` then
  throws away the container's self-update and drops back to it. No error — just
  newer models missing from `/model`. Bump the pin when it drifts from your host.
- **`chown` on `/usr/local/lib/node_modules`.** Claude self-updates by running
  `npm install -g` *as the invoking user*. Root-owned, every update fails with
  `"status":"no_permissions"` in `~/.claude/.last-update-result.json` and the
  container rots. The Dockerfile does it; `entrypoint.sh` redoes it, because a
  `docker exec` npm install as root re-breaks it.
- **`claude_home` is a named volume.** macOS keeps Claude auth in the Keychain,
  not a file, so no bind mount can carry your login in. This volume is why you
  `/login` once instead of every rebuild.
- **`~/.claude.json` is symlinked into that volume.** It sits at `$HOME`, outside
  it, and would otherwise be lost on every recreate.
- **Plugins mount read-only at `/seed`, then get copied.** Claude refreshes a
  marketplace by rm+re-clone, so a read-only mount at the real plugins path fails
  with EROFS and the marketplace silently doesn't activate.
- **Host PIDs get scrubbed from the plugin cache.** `.in_use/<pid>` is a refcount;
  copied in, a low host PID collides with a real container process and pins a
  stale version forever. See `claude/plugin-sync.sh`.
- **The firewall flushes only the `filter` table.** Flushing `nat` kills Docker's
  embedded DNS at 127.0.0.11 and nothing resolves at all.
- **`node_modules` is a named volume.** Otherwise a host `npm install` on macOS
  puts Darwin-native binaries where the Linux container expects ELF ones. In a
  monorepo, add one volume line per package.
- **`COMPOSE_PROJECT_NAME` namespaces the volumes.** Leave it `changeme` in two
  repos and they share a Claude login and a node_modules tree.

## Postgres and Redis are already running

Both ship in `docker-compose.yml` and start with the container, whether or not
the project uses them. Reach them from the app container by hostname:

```
postgresql://app:app@postgres:5432/app
redis://redis:6379
```

From your Mac, `devcontainer.json` forwards 5432 and 6379 — so a GUI client
connects to `localhost:5432` when the container is running under VS Code or
Cursor. Nothing is published in `docker-compose.yml` on purpose: a published 5432
collides with a Postgres installed natively on the host. Using the plain
`docker compose` path instead of the editor? Add a `ports:` line yourself, on a
high host port.

**Why they're always on.** There is no docker CLI and no docker socket inside the
container, by design — so an agent cannot start a database for itself. It writes a
`docker-compose.yml` it has no way to run, and the task stalls on something that
looks like a code problem. Two idle containers cost less than that.

**They are NOT exported as `DATABASE_URL` / `REDIS_URL`.** An exported variable
beats the project's own `.env` — `node --env-file` does not override an existing
export — so an agent ends up writing wherever the shell happened to point. In
testing that put rows in an unrelated project's database and a key in its Redis.
Paste the URLs above into the *project's* env file and let the project name them.

Need a different engine? Swap the image, or add a service beside them; the
firewall already allows the compose subnet, so sidecars are reachable by hostname
with no further config.

## Adding Playwright

Not included — ~700MB and minutes of build. If you need browser tests, add to the
`Dockerfile` **before** `USER node`, pinned in lockstep with the project's
`@playwright/test`:

```dockerfile
# Browsers must live OUTSIDE node_modules — that path is a named volume and
# would mask them at runtime.
ENV PLAYWRIGHT_BROWSERS_PATH=/ms-playwright
RUN npx --yes playwright@1.61.1 install --with-deps chromium \
  && chmod -R a+rx /ms-playwright
```

Same shape for anything else: install as root before `USER node`, and keep
runtime artifacts out of any path a named volume mounts over.

## Growing the CLAUDE.md

`repo-root/CLAUDE.md` ships with what's true on day one of any project. What an
agent still gets wrong is project-specific — add these at the **top** of the file
as you learn them, and it stops guessing:

- **What this is** — one line, and who it's for.
- **Layout + stack** — where things live; the versions that actually matter.
- **Run / deploy** — dev, test and lint commands. Replace *"the project's verify
  command"* in the Verify gates rule with the real one; it ships blank on purpose.
  And say what the deploy artifact is — if a branch ships straight to production,
  say so in bold, because it changes what "merge" means.
- **Data model** — how the main tables relate, plus the two or three facts an agent
  gets wrong without being told.
- **Gotchas / not-yet-built** — what looks built and isn't, and what looks optional
  and is LIVE. This one prevents the most wasted work.
- **Read-first order** — which docs a new session opens, in what order.

Three rules to add only once they're true:

- **Monorepo** — a task touching shared code runs *every* affected package's verify
  gate. A single-package gate passes while the change is broken next door.
- **Longer than a day** — `BUGS.md` and `PATTERNS.md` alongside `DECISIONS.md` and
  `PARKED.md`, with closed entries deleted rather than archived in place. Not on day
  one: in a few hours neither collects enough to be worth reading.
- **Ships from a branch** — change *commit as you go* to **stage only, never commit
  or push**. Merging is shipping, and an agent must not be able to ship.
