# DOCS-ADV-01-A2: plan

## Problem

Fourteen pages of the tracker (folder `advisories/01-in-qubes-threat-model-qsb/`, its README, and folder `advisories/03-community-vpn-guides-leaks/`) are hard to read on GitHub. Their tables carry 400 to 1,700 characters per row, internal finding IDs fill the prose, and several status lines are out of date. For example, 02-HIGH still says `qubes-gui-daemon` 4.3.20 is "not yet in current", 08-MEDIUM says no bulletin exists, and the folder README gives PR #198 an old head. The owner of the tracker asked for "better prose and visual design for clarity of the rendered markdown".

## Options

| Option | What it means | Trade-off |
|---|---|---|
| A. Edit the pages on `main` in place | Keep the current structure, fix stale lines, shorten sentences | Small diff, but the dense tables and run-on rows stay; does not meet the request |
| B. Start from the held texts of DOCS-ADV-01 (parts A to D) | Those texts were written to the plan chosen in DOCS-ADV-01 council round 1 (effect first, what to do, a short facts table, "what was shown and what was not", mechanism, evidence folded, fix, history, references) and fact-checked in rounds 2 to 10. Merge the 17 Dec status edits from `main`, refresh every status line to 18 Dec, and smooth the prose where it is choppy | Large diff (most lines change), but the content has ten rounds of fact checks behind it, and only the 8 points of round 10 were open, all fixed in the held patch |
| C. Rewrite from scratch | New text from the sources | Discards the fact checks; round 10 showed that every rewording of a claim's scope is a new chance for an error (all 8 blocking points of round 10 were such errors) |

## Choice

Option B. The preference of the tracker's owner is the request itself plus the tracker rules (AGENTS.md section 4: plain English, most important first, verbatim traces kept). Option B delivers the restructured pages that option A cannot, without the risk of option C. Rules for the work:

- Every verbatim trace and command block stays byte for byte (a script compares each block with `main`).
- No file is renamed, moved or deleted; no link target of `main` is dropped except where it was broken.
- Status lines are corrected only from sources: `advisories/UPSTREAM-STATUS.md` (18 Dec 05:57 UTC), `docs/submissions.md` (18 Dec 06:02 UTC), the GitHub snapshot (18 Dec 06:46 UTC), the queue's done notes, the proof records of the revised pull requests, QSB-131 and QSB-132, and the yum.qubes-os.org r4.3 index (18 Dec 07:23 UTC).
- The 8 points of round 10 stay fixed: each claim keeps the scope that its source gives (which qube a command runs in, what a check covers, when a test started the qube).
- No lab host names, lab qube names or lane names in the prose; model names only in the model line.

Council: one prose council, DOCS-ADV-01-A2, on the combined `docs.patch`, at most three rounds, one critic per round from another model family. The plan of DOCS-ADV-01 had its own council round (COUNCIL/DOCS-ADV-01/round-1); this plan follows it and adds no new structure.
