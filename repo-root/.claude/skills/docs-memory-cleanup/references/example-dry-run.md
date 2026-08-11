# Docs + memory cleanup — DRY RUN v2 (2026-07-15, post-merge with master @ Deploy #8 docs)

> Second real dry-run, produced after widening the skill to all of `docs/`
> (batch-8). It doubles as the output-format example: match this shape.
> Nothing below has been applied. Supersedes the v1 dry-run — v1's
> PROD-STATE finding was fixed by the founder's own 2026-07-15 refresh and is
> gone from this plan (that drop is the idempotency property working:
> classification always runs against current state, never a cached plan).

Corpus: 37 tracked files (6,841 lines, worktree) + gitignored working files in
the main checkout (9 audits + v1 dry-run ≈ 1,037 lines; BATCH-PLAN 295;
SESSION-HANDOFF 259). Applies: NOTHING. Founder approval required; approval
lapses if the corpus changes before apply.

## Proposed actions (by priority score, `(Impact+Risk)×(6−Effort)`)

### CLAUDE.md (root) — 60/120 — score 45 (correct-in-place ×3)
| Entry / item | Class | Evidence | Action |
|---|---|---|---|
| Gotcha "**No Stripe/payments** — `routes/upgrade.ts` returns 503" | STALE | batch-4-stripe merged (`d222de11`), shipped in Deploy #8; routes fail closed without `STRIPE_*` | correct-in-place |
| Gotcha "**Email wired but DARK** … Not sending in prod" | STALE | PROD-STATE 2026-07-15: Deploy #8 flipped `EMAIL_ENABLED=true` — email is live in prod | correct-in-place |
| "backend: ~500 Jest tests" | STALE (minor) | batch-4 entry records full suite 922/922 | correct-in-place |

### Memory files — same classifications as v1, refreshed counts — score 35–28
| File | Before | After | To archive | Basis |
|---|---|---|---|---|
| backend bugs.md (152/150 OVER) | 152 | ~24 | ~128 | 24 of 27 entries terminal (17 FIXED, 5 RESOLVED, 1 DONE, 1 SUPERSEDED); keeps PARKED + drizzle json constraint |
| frontend bugs.md | 115 | ~37 | ~78 | 12 terminal; keeps PINNED regression, OPEN @375 h-scroll, open list |
| root decisions.md (368/150 OVER) | 368 | ~315 | ~53 | 8 superseded-by-name/terminal entries (Lemon Squeezy, nginx-parked, FE-build-resolved, 07-07 session INDEX, 1f, internal-contradiction, tier brainstorms ×2) + tombstones |
| backend decisions.md (305/150 OVER) | 305 | ~284 | ~21 | 5 superseded-by-name/retracted/decided entries |
| parked ×2 | 148 | ~137 | ~11 | shipped items (CI Jest test; dead-code cluster) |

### docs/ — full classification (doc-type rules)
| File | Lines | Type → Class | Evidence | Action |
|---|---|---|---|---|
| STRATEGY.md | 220 | OPERATIONAL → LIVE | plan of record (R1–R12 current-truth table) | keep |
| PROD-STATE.md | 82/150 | OPERATIONAL → LIVE | refreshed 2026-07-15 (Deploy #8, tip `ca423a49`) — v1's stale finding is closed | keep |
| PROD-CHANGELOG.md | 289 | OPERATIONAL (append log) → LIVE | deploy history through #8 | keep |
| BACKLOG.md | 209 | OPERATIONAL → LIVE | public-claims ledger (C1–C24), promise-touching — never reworded | keep |
| DEPLOY.md · RESTORE.md · BATCH-WORKFLOW.md | 102·116·56 | OPERATIONAL → LIVE | runbooks in active use | keep |
| articles/RETRO-LOG.md | 31 | OPERATIONAL (append log) → LIVE | next-article-generation skill appends per run | keep |
| ENTITLEMENTS-DESIGN.md | 373 | DESIGN → CLOSED | implemented AND captured: batch-3 merged, Phases 1–3 shipped in Deploy #8 (PROD-STATE 07-15); substance in `entitlements` resolver code, backend decisions "Entitlements batch (2026-07-14)", STRATEGY Phase 2 | archive |
| POSITIONING-DESIGN.md | 247 | DESIGN → LIVE | positioning not fully shipped (C5 de-bot flags still false in prod); principles cited by article work | keep |
| FOUNDATION-AUDIT.md | 215 | AUDIT snapshot → LIVE | verdict gate open: NO-GO flips GO only after backfill + flag flips (§5, unchanged by Deploy #8) | keep |
| TEST-COVERAGE-AUDIT.md | 309 | AUDIT snapshot → CLOSED | 2026-07-07 baseline; suite grew 500→922 tracked in memory since | archive |
| ARTICLE-VALIDATION.md | 244 | VALIDATION snapshot → CLOSED | article #1 live in Deploy #8 incl. third-pass fixes; successor pattern = per-article gate sheets in `docs/seo/articles/` | archive |
| articles/how-to-know…-gate-sheet.md | 59 | VALIDATION snapshot → LIVE | 1 day old, article just shipped; archive on a later run once retro closes | keep |
| F1-SESSION-IDENTITY-DECISION.md | 113 | DECISION record → CLOSED | binding decision in backend decisions "F1 … COOKIELESS v1 (2026-07-12)"; STRATEGY:216 already calls it "mostly shipped; residual bits captured above" | **fold-into**: archive long-form; update 2 STRATEGY refs + 1 backend-decisions ref to the archive path |
| TIER-COMPOSITION-BRAINSTORM.md | 413 | BRAINSTORM, decisions locked → CLOSED | STRATEGY R11/R12 + BACKLOG C21–C24 carry the settled decisions | archive + tombstone "decisions live in STRATEGY R11/R12" |
| SEO-STRATEGY.md | 934/500 OVER | ACTIVE REFERENCE → LIVE | pipeline of record (§7.6, AC-14) | **trim/split-flag**: propose separating the operative pipeline from research rationale — founder call, no action |
| SEO-RESEARCH-KB.md | 388 | ACTIVE REFERENCE → LIVE | cited by every article gate sheet | keep |
| BATCH-PLAN.md (gitignored) | 295 | SPENT PLAN → CLOSED | batches 1–7 all on master (merge commits; batch-6 outcome recorded `0d63a87a`) | retire → `docs/superpowers/plans/archive/` (gitignored territory only) |
| SESSION-HANDOFF.md (gitignored) | 259 | SPENT PLAN → CLOSED | the work it coordinated shipped in Deploy #8 | retire, same containment |
| superpowers/specs: devcontainer (210) · geolocation (195) · email-threading (108) | 513 | SPENT → CLOSED | landed: devcontainer live; geo shipped Deploy #7; threading fix merged `3b8c4487` | archive |
| superpowers/specs/…-docs-memory-cleanup-design.md (145) · plans/…-cleanup-skill.md (72) | 217 | LIVE | batch-8 in flight | keep |

### .claude/audits/ (gitignored — moves only) — score 25
| File | Class | Evidence | Action |
|---|---|---|---|
| 8 audits, 2026-07-08 → 2026-07-13 | CLOSED | findings mirrored to memory/BACKLOG/fixed code (per-audit trace in v1) | move to `archive/` |
| v1 dry-run (2026-07-15, 190 lines) | CLOSED | superseded by this v2 | move to `archive/` |
| 2026-07-15-debot-signals-verification-audit.md | LIVE | batch-7 merge names 3 follow-up areas; whether all 11 queued fixes landed needs an in-file check at apply — ambiguity stays LIVE | keep |

## Renames
None. (TIER-COMPOSITION-BRAINSTORM keeps its name inside `docs/archive/`;
archival resolves the name-vs-use mismatch without breaking 6+ inbound
references.)

## Corrections in place (STALE)
Root CLAUDE.md ×3 (Stripe · email-dark · test count) — table above. No other
STALE items found this run.

## Accounting
| Group | Before | After | To archive |
|---|---|---|---|
| Memory (8 files) | 1,240 | ~949 | ~291 |
| docs/ tracked (5 files + 3 specs archived whole) | 2,165 | 0 | 2,165 |
| docs/ gitignored spent plans (2) | 554 | 0 | 554 |
| .claude/audits (9 of 10 files) | ~1,037 | 0 | ~1,037 |

Working-context reduction ≈ **4,047 lines (~48% of the ~8.4k-line live
corpus; tracked working set −36%)**. Everything lands in `archive/`; **net
deletions: 0 lines**. Gitignored content stays in gitignored territory.

## Preservation statement
Every heading listed by `inventory.sh --headings` survives in live ∪ archive
(fold-into archives the whole long-form; trim/split is a flag, not an action).
No renames. No deletions proposed.

## Skipped / kept despite markers
- **articles gate sheet** — validation snapshot with findings addressed, but
  one day old and its retro loop is still open. Kept; next run archives it.
- **2026-07-15 debot audit** — see table: 11-fix reconciliation unverified.
- **G1–G12 no-bisect warning · prod-session 2026-07-08 · quality-gate
  baseline · drizzle json constraint** — kept, same reasoning as v1.
- **POSITIONING-DESIGN** — implemented-AND-captured test fails on
  "implemented" (C5 flags off in prod). Design rule working as intended.

## Policy flags (founder decisions, not cleanup actions)
1. **SELF-CONTAINED vs link-never-copy** (unchanged from v1): root
   decisions.md:3 mandates mirroring; dedup would cut ~40 more lines but
   reverses a written rule.
2. **decisions.md budget vs batch summaries** (unchanged): recommend "batch
   summaries archive once the batch merges + one release passes" — root →
   ~200, backend → ~150.
3. **`.claude/audits/` gitignore** (unchanged): archives of gitignored files
   still have no git history; consider tracking `archive/` there.
4. **New:** SEO-STRATEGY trim/split — 934 lines, the one ACTIVE REFERENCE over
   budget. Split proposal above; needs the founder because the article skill
   cites section numbers.

---
Attach `inventory.sh` output below when generating a real run.
