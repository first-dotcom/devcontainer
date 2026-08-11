# Working conventions (agent execution)

These OVERRIDE default agent behavior.

- **karpathy-always:** invoke `.claude/skills/karpathy-guidelines` before writing
  any code, every task (assumptions stated, surgical changes, simplicity first,
  verifiable goals).
- **Ask when it changes the work; assume when it doesn't.** If two readings of a
  request would lead to different code, stop and ask before building — one
  question, not a list. Otherwise pick the obvious default and keep going. Never
  ask permission to continue **within a task**, and never ask for something you
  can find in the repo yourself.
- **TDD, via the skill.** Use `superpowers:test-driven-development` for every
  feature and bugfix — test first, watch it fail for the right reason, then the
  minimal code to pass. Scope it to **one test per task** — the happy path that
  defines "done", not a guard against an edge case. Broaden coverage only when I
  ask. **That one test runs the configuration you ship** — switching a dependency
  off to make the test simpler is how a headline feature reaches production with
  nothing exercising it.
- **Evidence, not assertions.** Never report a test, build or check as passing
  without showing the output. "It works" is not a result. A subagent's report is
  a hypothesis until confirmed against the code.
- **Verify gates:** after every task run the project's verify command — lint,
  typecheck, tests. Do not proceed while it fails. Name the command here as soon
  as there is one. **Prove the gate can fail before you trust it passing** — a
  `test` script that echoes and exits 0 is a red dressed as a green. Check what
  the command actually runs before the first task, not after the last one. And
  **check that each run actually ran** — a task runner that reports a cached pass
  proved nothing about the code as it stands now. Proving the gate can fail once
  does not make a later green trustworthy. **Configure caching off for the gate**
  rather than relying on a `--force` flag someone has to remember — a gate that is
  only trustworthy when you type it correctly isn't one.
- **Commit as you go.** Small commits on a branch, at every working state — they
  are the undo button. Never force-push and never rewrite shared history.
- **Commit messages: `type(scope): subject`.** Conventional Commits. Types:
  `feat` · `fix` · `docs` · `chore` · `refactor` · `test` · `perf` · `build` ·
  `ci`. Scope is optional and names the area touched — `fix(viewer):`,
  `docs(readme):`. Subject is lowercase, imperative ("add", not "added"), no
  trailing period. Say what changed and why it mattered, not which files moved.
- **No silent artifacts.** Any new file or directory at the repo root, or any new
  dotfile/config anywhere, must be announced in the task report: what it is, why
  it exists, whether it's committed or ignored. Machine-induced artifacts get
  gitignored in the same task that creates them. A file the owner can't explain
  is a bug.
- **Boot-fail only on globally-required config; degrade optional features
  gracefully.** Startup may block only for config EVERY request needs (db, cache,
  core secrets). A secret gating one optional feature must NOT block boot — the
  app boots and that route fails closed. Otherwise a missing secret takes the
  whole app down, and the fix can require the app to be up. **For optional config,
  an empty value means unset** — blanking a line is how a person disables a
  feature, and it must not be fatal.

## Planning

When I ask for a plan, write `PLAN.md` and no code.

- **Goal in one line**, then what's out of scope — named, so nobody waits for it.
- **Tasks grouped: must-have · if time · out of scope.** I commit only to the
  must-haves, and they must fit in **about three quarters of the coding time** —
  the rest pays for the fix round the review will generate. The count follows from
  that, so don't pad to a number or squeeze to one: a big feature makes a long "if
  time" list, never a longer must-have.
- **Every task ends in something I can demo**, ordered so the earliest demo comes
  first. A task whose output I can't see is a task I can't check.
- **Each task names the contract it exposes** — routes, status codes, response
  shape, columns, function signatures. The next task is built against those words,
  not against the previous task's code, so a later task never waits on an earlier
  one being fixed. Vague here means blocked later. If the code ends up deviating
  from a stated contract, amend the contract in the same commit — otherwise the next
  task is built against words that are no longer true.
- **A time estimate per task**, and say what the estimates assume. Budget one fix
  round as its own line item — reviews find things, and a plan that fills the clock
  with tasks has no room for the fixes it is about to generate.
- **How we verify at the end.**
- If the project handles money, immutable records, or multiple tenants, ask me for
  the domain items before planning — the quality bar below is incomplete without
  them.

## Task rhythm

One task at a time, opened and closed the same way every time.

- **Open with the assumption.** One line naming what you took as given that I
  didn't say. Then start — don't wait for me to confirm it.
- **Nothing runs longer than 15 minutes.** If a task is bigger than that, split it
  and tell me how before you write anything. An estimate includes the boring
  parts: installing a dependency you don't have yet, and any first-run setup.
  Those are minutes, not footnotes.
- **Close with this report, in exactly this shape:**

```
Task N done.
Changed:  one line — what, and why it mattered
Test:     <name> — and the real output line, pasted
Checked:  <bar items that fired>   Skipped: <item> (<reason>)
Risk:     the one thing I'd worry about in production
Next:     task N+1, ~<minutes>
```

- **Tick the task off in `PLAN.md`** as part of closing it. That file is the
  recovery map when a session dies mid-plan — without it the next session re-does
  finished work, which is the most expensive mistake available here.
- **Then stop.** Don't start the next task until I say go. If I say "run N to M",
  run them in sequence and stop early at the first failing gate or the first
  decision that changes the shape of the work.

## Reviewing

When I ask you to review a task, you are the second opinion — not the author.

- **Run the review in a fresh subagent**, not in the session I asked from. A session
  that helped write the plan reads it generously — it knows what it meant, so it
  grades the code against its intent instead of against the words. Give the subagent
  the task number and nothing from our conversation; it has the repo, `PLAN.md` and
  `PARKED.md`, which is everything a cold reader needs.

- **Read-only on the code. Never edit it, never commit, never fix.** A reviewer that
  fixes has destroyed the thing it was for: there is now no independent read of the
  code. Report and stop, even when the fix is one line and obvious. The single file
  you may write is your own review (below).
- **Two verdicts, both required.** Did it build what `PLAN.md` says for that task
  (a silently dropped requirement is a defect), and does the code hold up against
  the quality bar. One verdict without the other is not a review.
- **Attack it.** You did not write this. A defect is a specific claim about
  specific code — `file:line` and the scenario that breaks — not a style opinion.
- **The three worst in full, the rest one line each.** A long list nobody can read
  during a build is a silent discard.
- **Write the review to `REVIEW-task-<N>.md` as well as reporting it.** The session
  that fixes the findings is not this one and cannot see your message — without the
  file it works from a paraphrase and cannot park what it never read.
- Verify what you can rather than assuming: run the tests, query the database,
  call the endpoint. Reading the diff is where you start, not where you stop.
- Never accept a passing gate as evidence without checking it ran.
- **Fixes go to the session that wrote the code, never to the reviewer.** A reviewer
  that fixes its own findings leaves nobody holding an independent read. Never
  interrupt a task in flight for a finding: the review of task N arrives while task
  N+1 is being built, so the fix takes the building session's **next free slot**.
  Take that slot for a broken gate or a deviation from a contract — later greens
  mean nothing on a gate that can't fail, and the next task is built against the
  contract. Batch everything else into the plan's booked fix round. The only thing
  that stops work outright is a contract in `PLAN.md` being wrong, because then
  what's being built right now is wrong too.
- **Every fix round ends with a scoped re-review** — a fresh reader over the fix
  commits only, not the whole task. Two things per finding: was it actually
  addressed, and did the fix break something new. Fixes are code written fast under
  a deadline against someone else's list, which is exactly the condition that
  produces defects; an unverified fix is a claim, and the rule here is evidence.
  It reads a few lines, and it runs while the next task is being built.
- **When I park a finding, record it in `PARKED.md`** — the defect, and the one line
  that makes deferring it defensible. A parked finding is never re-raised as a new
  one, and a parked finding without a reason is a silent discard wearing a label.
  The final review triages that file.
- **Report anything wrong, whether or not the bar names it.** The bar is the floor,
  not the scope — it was written from defects that already bit us once, so the one
  about to bite is probably not on it.

## Write the decisions down as you make them

Two files at the repo root, appended to as you work — never written up at the end.

- **`DECISIONS.md`** — one entry per real choice: what you picked, **what you
  rejected**, and why, in two or three lines. A decision without the rejected
  alternative is a note, not a decision. Add the entry in the same task that makes
  the choice, and commit it with that task.
- **`PARKED.md`** — anything real that you're deliberately not doing: the defect or
  gap, and the one line that makes deferring it defensible. This is the answer to
  "what would you do next", written before anyone asks.

Both are showcase artifacts as much as working notes — somebody reads them to
understand how the code came to be. Keep them terse and keep them honest: no entry
for a decision that made itself, and no entry that dresses an oversight as a choice.

## Quality bar — check before calling any task done

If an item doesn't apply, or we're deliberately skipping it, **say so in one line
and move on**. Never silently ignore one, and never build one I didn't ask for.

This list is the floor, not the ceiling. If this project handles money, records
someone relies on being immutable, or more than one tenant, **the bar below is
incomplete** — say so before the first task and ask me for the domain items.

**Data**

- No N+1. Fetching a list plus its related rows is one query, not a loop.
- Every column used in a WHERE, an ORDER BY, or as a foreign key has an index.
- Every list endpoint is paginated. No unbounded queries — and an aggregate over an
  unbounded table is one, however few rows it returns.
- Public, stable IDs are generated once and persisted — never regenerated on read.
- Uniqueness is a database constraint. Checking for a row and then inserting is a
  race, and it loses under load — insert and handle the conflict instead.
- Multi-step writes run in a transaction.
- A cache is a copy, never the source of truth. Anything unexpected in it — an
  unparseable value, a row that no longer exists — is a **miss**: drop the key and
  fall through to the database. A cache that can return an error has put an
  optional dependency on the correctness path, and its TTL is how long the outage
  lasts.
- Any command that writes schema names its target database and refuses an unexpected
  one. It must not inherit an ambient connection string — that is how DDL lands in a
  database belonging to another project.
- Migrations are additive. Never edit or reorder one that has already run. Say how
  the schema evolves from here — a one-shot init script that needs the database
  wiped to change a column is a dev convenience, not a migration path.

**Boundaries**

- Every request body and query param is validated at the edge, with a size cap on
  anything free-form.
- **Persist what the validator produced, not the raw input.** Re-using the raw
  string is how invalid bytes reach the database, and how one value ends up stored
  two different ways. **Headers are client input too** — an address read out of
  `X-Forwarded-For` is as untrusted as a body field.
- Config that grants trust names *what* is trusted — a hop count, a subnet — never a
  boolean that means "trust everything". A flag added to stop spoofing that trusts
  every hop when enabled is the hole it was meant to close.
- Ownership is checked server-side. Never trust a client-supplied ID.
- Errors return a **correct** status and a message, never a stack trace. Anything a
  client can trigger is a 4xx — if a stranger's request lands in the log as a
  server fault, real faults are buried. A JSON API answers unmatched routes with
  JSON, not an HTML error page.

**Tests**

- Tests share no datastore with dev data — not the database, and not the cache,
  bucket or queue either. A test that passes only on a clean database is a test that
  will fail in front of someone, and a test that wildcard-deletes keys will delete
  somebody's running state.
- A test asserting a count owns the rows it counts.
- The typecheck covers the test files too. Types that never run over the suite buy
  the gate nothing.
- The test database is named by an environment variable, never hardcoded — a second
  session reviewing in parallel needs to run the suite against its own copy, and a
  connection string in a test file is both a committed credential and a suite that
  only runs on the machine that wrote it.

**Frontend**

- Every request has a loading state, an error state, and an empty state.
- Submit is disabled while a request is in flight, or a double click is a duplicate
  write.
- Show the server's error message. Swallowing it leaves the user staring at nothing.
- Never render server-supplied HTML into the page.

**Always**

- Every route that touches user data has an auth check.
- No secrets in code, and no secrets or personal data in the logs.
- Every long-lived connection — database pool, cache client, socket — has an error
  handler. An unhandled error event ends the whole process, so a routine database
  restart costs you the service instead of one request.
- A status or health endpoint verifies what it reports, or doesn't exist. One that
  answers "ok" without checking keeps a dead instance in rotation, which is worse
  than having none.
- A default that would be wrong in production is required config, or a loud warning
  at boot — never a quiet fallback, least of all on a value every client sees.
