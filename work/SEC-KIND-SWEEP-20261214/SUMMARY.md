# SEC-KIND-SWEEP-20261214: Summary

Re-judged the kind (`sec` vs. `bug`) and priority of all **182** live open audit issues and pull requests authored by `faycalbaklouti` whose titles end in `[bug:*]` (74 issues, 108 pull requests; GitHub search `author:faycalbaklouti is:open` on 2026-12-14, excluding the 7 unrelated graphics-project PRs). Reconciled against `docs/submissions.md` (2026-12-14 05:45 UTC, 184 open `[bug:*]` rows): `James333666999/qubes-core-wg#1` and `#2` are now closed, `QubesOS/qubes-core-admin-linux#254` is already `[sec:mid]`, and `QubesOS/qubes-manager#487` (`[bug:low]`) opened after the snapshot.

## Key decisions

- **`QubesOS/qubes-issues#11350` (and fix PRs `QubesOS/qubes-builder-archlinux#83`, `QubesOS/qubes-core-agent-linux#712`):** upgraded from `[bug:high]` to **`[sec:high]`** (matching maintainers' `security` and `P: major` labels on `#11350`).
  - **Why it was filed as `bug`:** `SFX/judge.py` line 28 (`SFX/decisions.json` line 1913, `SFX/plan.md` line 58) wrote: `"Published Arch template ships the pacman master secret key; maintainers labelled it P: major. Not \`sec\`: marmarek said community templates are outside security support."` It conflated lack of Qubes security support (no QSB) with lack of security impact.
  - **Four grounds:** anyone who copies the leaked pacman master secret key from the public Arch template RPM and intercepts mirror traffic, or any AppVM sharing that template, can sign packages trusted by `pacman` (`SigLevel = Required`) across all 8 published R4.2, R4.3, and devel Arch templates; proven live on bare-metal Qubes OS 4.3.2 with signed `qubes-template-archlinux-4.3.0-202608190001`.
- **Full sweep counts (182 open `[bug:*]` items):**
  - **44 upgraded to `sec` and queued as `retitle` manifests:** 5 `[sec:high]` (3 `bug:high` -> `sec:high`, 2 `bug:mid` -> `sec:high` for `#11391`/`qubes-builderv2#273`), 23 `[sec:mid]`, and 16 `[sec:low]` (including 2 `bug:mid` -> `sec:low` on `#11358`/`qubes-core-admin-client#543` to align with `qubes-core-admin#1032` `[sec:low]` and `PRIO-PARANOID`, plus 14 `bug:low` -> `sec:low`).
  - **138 kept as `bug`** (0 `bug:high`, 56 `bug:mid`, 82 `bug:low`): functional, UI, packaging, CI, doc, DoS-only (D4.1), dom0-local, intra-VM, or undemonstrated hardening items.
- **Systemic root causes (detailed in `ROOT-CAUSE.md`):**
  1. Equating QSB/security-support coverage with `sec` (4 items)
  2. Using tracker `folder 02` or absence of a tracker advisory as a proxy for `bug` (12 items)
  3. Blanket fallback of pre-suffix `[low priority]` tags to `bug:low` in `SFX/judge.py:140-141` (8 items)
  4. Stale pre-E2E `SFX` tags never re-judged after live Windows 11, TPM 2.0 VM, dom0, and real-Tor Whonix proofs landed (13 items)
  5. Demoting kind instead of lowering priority for opt-in, narrow, or community scope (7 items)
- **Rule fixes:** `ROOT-CAUSE.md` provides exact drop-in rule text for both the priority judge's instructions (`AGENTS.md` rule 7b, `BRIEF.md`, `JUDGE-QUEUE/README.md`) and `/root/.omo/agent/skills/qubes-description-quality/SKILL.md` (D4.1, D4.2, and D6 row 11).
- **Pending queue overlap noted for judges:** `QubesOS/qubes-gui-daemon#201` also has a pending body-only tightening item (`JUDGE-QUEUE/items/TIGHTEN-POSTS-20261214-r13-QubesOS-qubes-gui-daemon-201.json`); our `retitle` manifest notes this so the judge combines or sequences both edits cleanly. No duplicate `retitle` items existed in `JUDGE-QUEUE`.

## Deliverables on `aws` (`boot_id: 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725`)

- `/srv/qubes-lab/runs/completion-20261212/SEC-KIND-SWEEP-20261214/SWEEP.md` (182-row audit table)
- `/srv/qubes-lab/runs/completion-20261212/SEC-KIND-SWEEP-20261214/ROOT-CAUSE.md` (#11350 analysis, 5 systemic causes, exact rule text for priority judge and D4/D6)
- `/srv/qubes-lab/runs/completion-20261212/SEC-KIND-SWEEP-20261214/planned/*.md` (44 planned retitle + `Security grounds:` insertion specs, all <= 70 words, <= 3 sentences, 0 banned terms, preserving all existing and human-quoted text)
- `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/SEC-KIND-SWEEP-20261214-*.json` (44 `kind: "retitle"` manifests)
- `/srv/qubes-lab/runs/completion-20261212/SEC-KIND-SWEEP-20261214/SUMMARY.md` (this file)
- `/srv/qubes-lab/runs/completion-20261212/SEC-KIND-SWEEP-20261214/STATUS` (written last: `done`)

## Model attribution

- **`openai/gpt-6.3-astra`:** initial investigation (loading workspace/writing skills, inspecting `QubesOS/qubes-issues#11350` live body/timeline/comments/proof, tracing `SFX/judge.py:28` and `SFX/decisions.json`, enumerating the live open audit items via anonymous GitHub search, and initial `JUDGE-QUEUE` inspection) before a provider refusal triggered fallback.
- **`ai-gateway/gemini/gemini-4-neon` (thinking xhigh):** full read and classification of all 182 open `[bug:*]` items against live bodies, comments (`STYLE-DATA-20261214`, `LBL/comments.json`, and post-reset anonymous GitHub GETs), tracker proofs, and `JUDGE-QUEUE/done/` records; drafting and D2.2/D4.1/D6 validation of all 44 `Security grounds:` paragraphs; writing `SWEEP.md`, `ROOT-CAUSE.md`, 44 `planned/*.md` files, 44 `JUDGE-QUEUE/items/SEC-KIND-SWEEP-20261214-*.json` manifests, `SUMMARY.md`, and `STATUS`; and running final remote verification on `aws`.

## Constraints check

Read-only toward GitHub (anonymous GETs only; zero posts, edits, comments, pushes, or mails). Zero subagents spawned. Nothing posted on Matrix.
