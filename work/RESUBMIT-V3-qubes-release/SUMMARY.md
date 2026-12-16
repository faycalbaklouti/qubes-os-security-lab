# SUMMARY RESUBMIT-V3-qubes-release (16 Dec 2026)

Lane model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`), the writer gate's pick while Fable 5.2 access is constrained. Every assistant message of both runs of this lane was `claude-opus-5-5` (80 in attempt 1, which ended at 02:30 UTC on 21 provider errors "502 all tunnels failed"; this session after it).

| PR | Keep or rewrite | Commits | Diff against main, before and after | Tests | Proof | Queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-qubes-release#38](https://github.com/QubesOS/qubes-qubes-release/pull/38) `[sec:mid]` | Rewrite: a revision of the PR's one commit | 1 commit, `82e72a9` (tree `f125f303`), replaces `b15804d`. No test commits: the repository has no unit tests (guide: "Fixtures: none"). | Before (PR head): 1 file, +14 -6. After: 1 file, +13 -3. | CI's build job on main and release4.3 (exit 0); file lists equal stock (25 and 26 files); both scriptlets pass `sh -n` and ShellCheck; 7 container arms; CI's install job; live run on Qubes OS 4.3.2 with the real timers: stock accepts the devel build, the revision refuses it, the R4.3 build and a Fedora 41 package are still accepted, qubes-repo-devel installed during the delay keeps its key, reverting to stock accepts the devel build again | `proof-for-publish/QubesOS__qubes-qubes-release__38/` (README by Claude Opus 5.5) | `JUDGE-QUEUE/items/RESUBMIT-V3-qubes-release-PR-38.json`, kind `pr-revision` |

## What changed and why

The PR head had to go: its commit carried a forbidden `Co-authored-by` tool trailer, its `%install` filter added a second place that decides what a new install trusts, its `import_keys` change went beyond the bug, and its `qubes-repo-devel` check ran 5 minutes before the removal, so a qubes-repo-devel installed in that window lost its key (container arm `r43-pr-head-repo-devel-during`). The 15 Dec rework fixed those, but its council ended on one blocking point: the `%if` guarded only half of the devel-key logic. This revision moves the whole devel-key decision inside the `%if`, so main's scriptlet has no devel part and ShellCheck is clean on both builds. Details: `PR-38/DECISION.md`, `PR-38/PLAN.md`.

The title changes to the commit subject plus the tag: `Remove unused signing keys from rpmdb [sec:mid]` (`PR-38/title.txt`). The body is new (`PR-38/body.md`), ends with `Related to QubesOS/qubes-issues#11404` and the one-sentence disclosure. No reply: nobody asked for the change.

## Councils (one critic per round, another family than the author)

| Round | Kind | Critic | Result |
|---|---|---|---|
| `COUNCIL/RESUBMIT-V3-qubes-release-PR-38/round-1` | plan | GPT 6.3 Astra | clean, chose option B |
| `COUNCIL/RESUBMIT-V3-qubes-release-PR-38/round-2` | patch | GPT 6.3 Astra | clean; the commit message was reworded, tree unchanged |
| `COUNCIL/RESUBMIT-V3-qubes-release-PR-38-shape/round-1` | shape (removal-only) on tree `f125f303` | GPT 6.3 Astra | clean, VERDICT ship, nothing to delete; `TREE.txt` recorded |
| `COUNCIL/RESUBMIT-V3-qubes-release-PR-38-prose/round-1` | prose (cut-only, plus reader) | GPT 6.3 Astra | clean, 15 cuts, 0 open reader points |

Every round has its `RESPONSES.md`. In the prose round I took the cut text with four restorations: "controls" (a security-grounds slot), "still" (the delay is unchanged), "dom0 doesn't need the removed keys:" (a claim a cut dropped), and two testing sentences that the cuts had made inaccurate. I deleted the three sentences the reader skimmed, and one testing sentence that repeated the lead, so the testing fold has five sentences.

## Style checks

| Text | Result |
|---|---|
| `PR-38/body.md` (`--kind pr-body`, with the title) | 0 failures, 0 warnings |
| commit message (`--kind commit-msg`) | 0 failures, 0 warnings |
| branch (`--kind shape`) | 0 failures, 0 warnings; tree `f125f303` |
| proof README (`--kind issue`) | 0 failures, 1 warning |

The one warning, S6 long_sentence on the proof README's `Models used:` line: that line is one sentence by its required form, which lists every step with its model.

## Models, per step (from the lane transcripts, the council records and the attribution record of 14 Dec)

| Step | Model |
|---|---|
| Finding (12 Dec) | Claude Fable 5.2 |
| First verification (12 Dec) | Gemini 4 Carbon |
| First patch and text of the PR (12 Dec) | Claude Opus 5.5 |
| Rework of 15 Dec (code, builds, container arms, live run) | Claude Opus 5.5; reviewed by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon |
| This revision: decision, code, commit message, builds, container arms, install job, live run, FACTS.md, proof README, push.md | Claude Opus 5.5 |
| Reviews of this revision: plan, patch, shape | GPT 6.3 Astra |
| PR body | Claude Opus 5.5 (prose_writer.py, clean context); cut-only edits and reader by GPT 6.3 Astra; restorations and the disclosure sentence by Claude Opus 5.5 (this lane) |

No refusal fallback answered any step of this lane.

## For the judge and the orchestrator

- Push per `PR-38/push.md`: check the tree and the identity, sign, `--force-with-lease` against `b15804d`, then one edit of title and body. Publish the proof folder as `proofs/QubesOS__qubes-qubes-release__38/` and put the permalink of its README where the body says `PROOF_URL`.
- The state was read at 03:33 UTC: PR head `b15804d` on upstream and on the fork branch, main `f5da609`, no comment or review (snapshot of 03:03 UTC).
- The packages of the 16 Dec runs were built from `48c75bc` (main) and `954066e` (release4.3), whose trees equal the final commits' trees. Only the changelog entry inside the packages carries the earlier subject; the proof page says so.
- Untested scope, stated in the body or on the proof page: a devel dom0 live, a real R4.2-to-R4.3 upgrade, and a template install after the cleanup. For the last, qvm-template verifies templates against the repository key in a temporary RPM database, so this is source-level evidence from upstream main `e0746d6`.
- Related items agree: the installer half QubesOS/qubes-anaconda#42 has its own item. The body edit of QubesOS/qubes-issues#11404 (`RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11404`) names this PR as the fix for existing installs.
- Package freshness on the lab dom0: qubes-release 4.3-6 and qubes-core-dom0-linux 4.3.26 are the newest on their release4.3 branches. Other dom0 packages were not compared with security-testing.
- The first writer run (03:03 UTC) produced its text but never exited. Its copy of prose_writer.py predated the 03:10 fix for idle runs, so I stopped that run and ran the writer again. The stopped run's text was not used (`PR-38/writer-attempt-1/`).

## Duplicate check

No queue item, claimed, done or held record targets QubesOS/qubes-qubes-release#38. The two items that mention it (R1-254, the old qi-7 issue edit) only name it as related. The 15 Dec rework (lane RESUBMIT-CODE-qubes-release) was never queued; this item supersedes it.

## Tracker notes (noticed, not submitted)

- `tracker-notes/qubes-cached-repo-gpgkey.md` (new): the local update repository of qubes-core-admin-linux names `RPM-GPG-KEY-qubes-4-primary`, which no package has shipped since b2387d6. It is harmless in normal use.
- The other three side findings are already in `RESUBMIT-CODE-qubes-release/tracker-notes/qubes-release-key-lists.md` (15 Dec): main imports the R4.3 key files, main lacks `RPM-GPG-KEY-qubes-devel-unstable`, and release4.3 ships the devel host key file.

## Labs

The live run used the shared nested `dom0` lab (KSM on at the host; nothing here depends on timing or memory), 02:15-02:33 UTC under `/root/e2e/LOCK`, with START, SWAP, REVERT, END and NOTE lines in its `SWAP.log`. At 03:35 UTC it was back on stock qubes-release 4.3-6 with `rpm -V` clean, no pending timer, qubes-repo-devel removed, the fresh-install key set, the UpdateVM download script unmounted, and no file of this lane left. No VM or qube was created. No container or scratch file is left on aws2.
