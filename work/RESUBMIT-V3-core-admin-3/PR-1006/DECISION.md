# QubesOS/qubes-core-admin#1006: decision

Decision: **rewrite needed; planned and reviewed in this lane, not implemented; no queue item.** Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3) on 16 Dec 2026.

## The PR today

"qmemman: do not re-balance surplus on every meminfo update [perf:mid]", head 8b194aea, two commits (tests of existing behaviour, then the change with its tests, as ben-grande asked on 10 Dec), +222 -21 production and +996 test lines. It conflicts with main since ben-grande's 7b50ef36 and 4db39d6c. ben-grande's comment of 10 Dec (split the commits; write the description and commit messages instead of an AI) was answered the same day; nothing since (GitHub snapshot of 16 Dec 03:03 UTC). The held rebase of lane REBASE-1006 (d5ecd3e8 + 556875ea on main e4f81ba1, tree 1f3fc017; main hasn't touched qmemman since) is the starting point; its code was written by Claude Opus 5.5 (the original PR, attribution.json; the rebase lane's edits, its transcripts), and the Gemini fallback in that lane edited none of the three files.

## Why a rewrite

- Shape round on the rebased tree (COUNCIL/RESUBMIT-V3-core-admin-3-PR-1006-shape round 1, GPT 6.3 Astra): shrink, five blocking points (an armed reservation timer isn't moved earlier for a postponed balance; urgency decided twice; `mem_info()` three times; the request handler's refresh rule changed beyond the bug; tests far above the budget).
- `style-check --kind shape`: FAIL test-ratio (785 test code lines for 151 non-test lines, 5.2), WARN size (266 changed non-test lines), four `test-copy` and four `same-stmt` warnings.
- Plan round 1 (COUNCIL/RESUBMIT-V3-core-admin-3-PR-1006-plan, GPT 6.3 Astra) sharpened the plan: keep the raised-maximum rule (the PR's own measurements show a regression without it), test the timer fix by observing the earlier balance, share one `mem_info()` result between `algo.balance()` and `do_balance()`, keep the existing significance rule under memory pressure unless a failing case justifies the change, use three commits, and send no new reply. PLAN.md and both rounds' RESPONSES.md hold the triage.

## Why it stops here

1. It is a redesign of the change and its tests across `qubes/qmemman/algo.py`, `systemstate.py`, `qubes/tools/qmemmand.py` and a test file of about 1,000 lines, not a commit split. Rushing it at the end of this lane would repeat what the maintainers objected to in #999.
2. The production code changes, so the PR's performance claim and its regression checks (start under memory pressure, release of an unclaimed reservation, the growth scenario with swap reset, no OOM kill) need a new run on a KSM-free bare-metal Qubes OS 4.3.2 host. The only one free of other work, perf3bm, ran about 30 qubes of other lanes at 04:46 UTC; swapping qmemman there would disturb them and make the balance counts meaningless. The REBASE-1006 scripts can be reused once a quiet window exists.

## What an implementation lane gets

- PLAN.md (options, the choice B, the commit layout) and the two council rounds with RESPONSES.md, all points accepted as requirements.
- The rebased branch: bundle `REBASE-1006/revision/qubes-core-admin-1006-rebased.bundle` on the lab host (ref `rb1006v3`, 556875ea, needs e4f81ba1), also in this lane's clone as `refs/reuse/1006`.
- The live proof scripts and earlier runs: `REBASE-1006/proof-for-publish/QubesOS__qubes-core-admin__1006-rebased/` (scripts, raw runs 1, 3 and 4, builds).
- The open thread: no reply is owed; the next push should come with the body written again from the final diff.

The held items REBASE-1006-revision and the PR's old body stay as they are; nothing from this lane replaces them.
