# Cleanup rules (normative — founder-decided 2026-07-15)

This file is the ruleset of record. Design rationale, condensed from the
retired ADR (deleted per rule 4; full text in git history of
`docs/superpowers/specs/2026-07-15-docs-memory-cleanup-design.md`):
the corpus measured ~7,700 lines on 2026-07-15 and every session paid the
reading cost up front; upkeep discipline was good but terminal entries never
left the working set. The fix is a small, budgeted, always-read working
context whose entries are short and link to canonical sources, with git
history as the backup for everything tracked.

## Disposal rules

1. **Short + link.** Decision entries state the decision in a few lines and
   link to the canonical source (STRATEGY R-row, BACKLOG C-item, doc, code).
   This defers any older "self-contained mirror" instruction — link-never-copy
   wins.
2. **Tracked CLOSED content → DELETE + pointer.** Git history is the backup.
   Remove the doc or entry and leave a one-line pointer in the canonical home,
   e.g. `Superseded — see STRATEGY R12` or
   `ENTITLEMENTS-DESIGN.md retired 2026-07-15 (git history); substance: code + this entry`.
   Never copy tracked content into an archive folder — that recreates the
   duplication this skill kills. Gate: delete only when BOTH hold —
   `git log --oneline -1 -- <path>` (or the file's tracked status, for in-file
   entries) proves git holds it, AND the pointer's target provably contains
   the captured content. Ambiguous stays LIVE.
3. **Gitignored + no git history + unique content → archive locally**, into a
   gitignored `archive/` next to the file, with a provenance line
   (`> archived YYYY-MM-DD from <path> — <reason>`). Deleting these is
   permanent, so doubt about uniqueness resolves to archive. Gitignored files
   whose content is fully mirrored elsewhere may be deleted, but only when the
   mirror is cited. Never move gitignored content under a tracked path.
4. **`docs/superpowers/**` markdown (plans, specs, task-briefs) → DELETE.**
   Throwaway workflow scaffolding. Anything from it that must survive belongs
   in a skill's `references/` or an OPERATIONAL doc — move it there first,
   then delete.

## Classification taxonomy

| Class | Meaning | Evidence required before you may assign it |
|---|---|---|
| **LIVE** | Binding now; a session acting against it would be wrong to ignore it | none — this is the default |
| **STALE** | Contradicted by the current repo/prod state | the contradicting fact, with a file:line or commit reference (e.g. CLAUDE.md says "No Stripe" while Stripe billing is merged at `d222de11`) |
| **DUPLICATE** | Same fact with more than one home | the canonical home, chosen by the memory-routing convention in root `CLAUDE.md` (scope/cost/promises → root memory; implementation → package memory; claims → BACKLOG.md) |
| **CLOSED** | Terminal — history, not working state | see per-type table below |

STALE content gets corrected in place, dated, in the file's own style.

### What counts as CLOSED

| Content | CLOSED when | Stays live when |
|---|---|---|
| `bugs.md` entry | marked FIXED/RESOLVED **and** names its test or fix | status contested, partial, or `test.fail()`-pinned regressions still being watched |
| `decisions.md` entry | a LIVE entry or canonical doc explicitly supersedes/captures it by name; or it summarizes batch work that has merged (git + PROD-CHANGELOG hold the detail) | superseded only "in spirit"; when unsure, keep |
| `parked.md` item | shipped (say where) or founder said won't-do | open, even if old |
| `patterns.md` entry | pattern no longer used in the code | still describes current code |
| audit file | every finding verified mirrored: fixed in code, or recorded in memory/BACKLOG | any finding un-mirrored — that finding itself becomes a dry-run item |
| plan/spec | always CLOSED (disposal rule 4) — but port still-needed content out first | never; content that is still needed moves, the file still goes |
| `docs/**/*.md` | per the doc-type table below | still the doc of record for anything |

## Doc-type rules for `docs/`

Classify each file by what it IS, then apply that type's lifecycle. The same
evidence bar applies: no evidence, no non-LIVE call.

| Type | Examples | Lifecycle |
|---|---|---|
| **OPERATIONAL** | STRATEGY, PROD-STATE, PROD-CHANGELOG (append log), BACKLOG, DEPLOY, RESTORE, BATCH-WORKFLOW, `articles/RETRO-LOG` | LIVE, never removed; correct-in-place when stale |
| **DESIGN** | ENTITLEMENTS-DESIGN, POSITIONING-DESIGN | delete-tracked ONLY when implemented AND the substance is captured in code/STRATEGY/decisions — cite both, leave the pointer; if the substance lives nowhere else, it stays LIVE regardless of age |
| **AUDIT / VALIDATION snapshot** | FOUNDATION-AUDIT, TEST-COVERAGE-AUDIT, ARTICLE-VALIDATION, `articles/*-gate-sheet` | delete-tracked once every finding is addressed or mirrored (pointer in the doc that carries the findings); gitignored ones follow disposal rule 3 |
| **DECISION record** | F1-SESSION-IDENTITY-DECISION | **fold-into**: confirm the binding decision line exists in the decisions log (add it if missing), update inbound references, delete the long-form |
| **BRAINSTORM with locked decisions** | TIER-COMPOSITION-BRAINSTORM | delete-tracked; pointer names where the decision now lives (e.g. STRATEGY R11/R12) |
| **SPENT PLAN** | BATCH-PLAN, SESSION-HANDOFF | retire once every batch it coordinates has merged; gitignored → disposal rule 3 |
| **ACTIVE REFERENCE** | SEO-STRATEGY, SEO-RESEARCH-KB | never remove while cited by live work; oversized → **trim/split-flag** (a proposal for the founder) |
| **`superpowers/**`** | plans, specs, task-briefs | disposal rule 4: delete |

Two of the documentation ground rules are hard rules here, not advice:
**outdated is worse than none** (a stale OPERATIONAL doc gets a dated
correction or a dated STALE banner in the same run that finds it) and **link,
don't duplicate** (short+link, fold-into, and pointers exist so a fact keeps
exactly one home).

## Size budgets

| File set | Budget | On breach |
|---|---|---|
| memory `*.md` (all three locations) | 150 lines | delete CLOSED entries first, then shorten+link; if still over, flag for founder |
| `CLAUDE.md` × 3 | 120 lines | propose moving detail to the doc it belongs to, leaving a pointer |
| `docs/PROD-STATE.md` | 150 lines (the cap the doc declares for itself) | same |
| other `docs/**/*.md` | flag at 500 | trim/split-flag; no automatic action |

Budgets trigger action on CLOSED/duplicated content only. LIVE substance is
never truncated to meet a number — over-budget LIVE content gets flagged.

## Dry-run output template

Write to `.claude/audits/YYYY-MM-DD-docs-memory-cleanup-dryrun.md`:

```markdown
# Docs + memory cleanup — DRY RUN (YYYY-MM-DD)

Corpus: <N> files, <N> lines (inventory.sh output attached at bottom).
Applies: NOTHING. Founder approval required; approval lapses if the corpus
changes before apply.

## Proposed actions (by priority score)

### <file path> — <lines>/<budget>
| Entry / item | Class | Evidence (capture / supersession) | Action | Lines out |
|---|---|---|---|---|
| "Payments = Lemon Squeezy (2026-07-07)" | CLOSED | superseded by name, "Payments = STRIPE (2026-07-12)" | delete-tracked + pointer | 4 |

## Corrections in place (STALE)
| File | Stale claim | Current fact (file:line or commit) |

## Accounting
| File | Lines before | Lines after | Deleted (git-backed) | Archived (gitignored) |
Total working-context reduction: <N> lines (~<N>k tokens).

## Recoverability statement
Every tracked deletion is recoverable from git (history verified per path);
every gitignored removal with unique content lands in a local archive/.
Pointers named per deletion.

## Skipped / kept despite markers
<entries that look closed but stay, and why — this list is what makes
the run auditable>
```

## Apply checklist (copy into the apply session)

- [ ] Founder approved THIS dry-run; corpus unchanged since (`git log` check)
- [ ] Per tracked deletion: `git log --oneline -1 -- <path>` non-empty BEFORE `git rm`
- [ ] Per deletion/shorten: pointer target verified to contain the captured content
- [ ] Dangling-reference grep clean for every deleted filename
- [ ] Gitignored moves stayed inside gitignored territory
- [ ] Index refreshed (root CLAUDE.md § Project map)
- [ ] Re-run dry-run → proposes nothing
- [ ] Committed (batch branch) or staged (ad-hoc), per context; never push/merge
