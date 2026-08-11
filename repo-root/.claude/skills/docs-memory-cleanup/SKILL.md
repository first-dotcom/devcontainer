---
name: docs-memory-cleanup
description: Classify, dedupe, and prune this project's docs + agent memory (decisions.md, bugs.md, parked.md, patterns.md, audits, plans, docs/). Dry-run by default; applies only on founder approval; tracked CLOSED content is deleted (git history is the backup) with a pointer left in its canonical home, gitignored unique content is archived locally. Use whenever the founder says "clean up docs", "clean up memory", "consolidate memory", "prune bugs.md", calls the docs bloated, stale, or duplicated, complains sessions burn tokens reading memory before work starts — or when you notice a managed memory file over its size budget during unrelated work.
---

# Docs + Memory Cleanup

This repo runs on markdown memory. It grows append-only: fixed bugs stay in
`bugs.md`, superseded decisions sit next to binding ones, audits pile up after
their findings land, and every session pays the reading cost before it starts
working. This skill keeps the working context small:

- **Working context** — the small set a session reads first. Budgeted. Holds
  only LIVE content, written short, linking to the canonical source.
- **History** — git, for everything tracked. A local gitignored `archive/`
  exists only for gitignored files whose content is unique (git holds nothing
  for them).

`references/rules.md` is the normative ruleset (founder-decided 2026-07-15).

## Disposal model (the founder's rules — do not soften them back)

1. **Short + link.** A decision entry states the decision in a few lines and
   links to the canonical source (STRATEGY R-row, BACKLOG C-item, code, doc).
   Link-never-copy beats any older "self-contained mirror" instruction.
2. **Tracked CLOSED content is DELETED, not archived.** Git history is the
   backup. Remove the doc/entry and leave a one-line pointer in the canonical
   home ("superseded, see STRATEGY R12"). Copying it to an archive folder
   recreates the duplication this skill exists to kill. The evidence rule
   still gates every removal: proven captured elsewhere, or it stays LIVE.
3. **Archive ONLY gitignored files with no git history AND unique content
   worth keeping**, into a gitignored `archive/` next to them. Deleting those
   would be permanent, so doubt about uniqueness resolves to archive.
4. **`docs/superpowers/**` markdown (plans, specs, task-briefs) is throwaway
   workflow scaffolding: DELETE it.** Skill/process rationale that must
   survive lives in the skill's own `references/`, nowhere else.

## Scope

| Location | Budget (lines/file) | Lifecycle |
|---|---|---|
| `.claude/memory/*.md` + backend/frontend `.claude/memory/*.md` | 150 | LIVE entries stay, short + link; CLOSED entries deleted (tracked → git keeps them) |
| `CLAUDE.md`, `backend/CLAUDE.md`, `frontend/CLAUDE.md` | 120 | correct in place |
| `docs/PROD-STATE.md` | 150 (its own declared cap) | correct in place ("current truth" must be current) |
| `.claude/audits/*.md` (gitignored) | — | findings mirrored → archive locally if unique, else delete |
| `docs/superpowers/**/*.md` | — | delete (rule 4) |
| other `docs/**/*.md` incl. `docs/seo/articles/`, gitignored `BATCH-PLAN.md`/`SESSION-HANDOFF.md` | flag > 500 | by doc type — see the doc-type table in `references/rules.md`; tracked CLOSED → delete + pointer, gitignored CLOSED → archive-if-unique |

`archive/` subdirectories are out of scope. A gitignored file may only be
archived into gitignored territory — moving one under a tracked path would
silently start committing content the founder chose to keep out of git.

## Mode 1 — dry-run (default; the only mode that runs unattended)

1. From the repo root, run `scripts/inventory.sh` (in this skill's directory).
   It prints every managed file with line count, budget, and terminal-marker
   count. Capture the output.
2. Read each managed file and classify every dated entry (and each `docs/`
   file as a whole) using the taxonomy in `references/rules.md`:
   **LIVE · STALE · DUPLICATE · CLOSED**. Each non-LIVE call needs the
   evidence rules.md demands — a superseding entry by name, the commit that
   fixed the bug, the canonical home that captures the content. No evidence,
   no call: ambiguity resolves to LIVE.
3. Score cleanup order with `(Impact + Risk) × (6 − Effort)`, each 1–5.
   Impact = tokens saved × how often the file is read (memory files are read
   every session; a plan doc almost never). Risk = cost of the stale content
   misleading an agent (a wrong PROD-STATE outranks a fat bugs.md).
4. Write the plan to `.claude/audits/YYYY-MM-DD-docs-memory-cleanup-dryrun.md`
   using the template in `references/rules.md`. Every proposed action is one
   of: **keep · correct-in-place · shorten+link · delete-tracked (+pointer) ·
   archive-gitignored · fold-into · rename · trim/split-flag**. Include the
   line-count accounting and, per deletion, the capture evidence.
5. Stop. Present the dry-run to the founder. Do not touch any managed file.

`references/example-dry-run.md` is a real dry-run — match its shape (its
actions predate the delete-tracked rules; the action names above win).

## Mode 2 — apply (founder-gated)

Run only when the founder has approved a specific dry-run in this conversation
or names one explicitly. Approval of an older dry-run does not carry over past
new commits to the corpus: re-run the dry-run if the corpus changed.

1. Execute the approved plan, nothing more. Per action:
   - **delete-tracked**: FIRST verify git history holds the content
     (`git log --oneline -1 -- <path>` non-empty; for in-file entries, the
     file is tracked and committed). THEN verify the pointer's target really
     contains the captured content (open it, check). Only then remove, leaving
     the one-line pointer in the canonical home.
   - **shorten+link**: rewrite the entry to a few lines + link; verify the
     link target carries what was cut. Apply `stop-slop` to the rewrite.
   - **archive-gitignored**: `mv` into the location's gitignored `archive/`
     with a provenance line. Never into tracked territory.
   - **fold-into**: confirm the binding decision line exists in the decisions
     log (add it if missing), update inbound references, then delete-tracked
     the long-form.
   - **correct-in-place**: fix the stale fact; date the correction inline.
2. After all edits: `grep -rn` each deleted filename across `*.md` — no
   dangling references (updated pointers are the only mentions).
3. Refresh the index: root `CLAUDE.md` § Project map — read-first order
   (PROD-STATE → root memory → STRATEGY → package CLAUDE.md).
4. Re-run Mode 1. A correct apply produces an empty follow-up dry-run; if it
   proposes anything, the apply drifted from the plan. Investigate before
   committing.
5. Commit per context: batch worktree → commit to the batch branch; ad-hoc
   session → stage only, per root CLAUDE.md. Never push or merge — the founder
   reviews the branch.

## Hard rules

- Delete tracked content only with BOTH checks passed: git history holds it,
  and the canonical home provably contains it. Ambiguous stays LIVE.
- Never delete a gitignored file that has unique content — archive it. Doubt
  about uniqueness → archive.
- Facts about pricing, legal, public claims (`docs/BACKLOG.md` C-items), or
  prod state keep their meaning exactly — shorten around them, never reword
  the claim itself.
- No customer PII anywhere, archives included — User A/B/C stays User A/B/C.
- When you rewrite or condense prose (entries, pointers, corrected facts),
  apply the `stop-slop` skill to the result.
