# RESPONSES: council RCALW2-253, round 1 (plan)

Author: Claude Opus 5.5 (this lane). Critics with valid answers: GPT 6.3 Astra, Gemini 4 Neon. Gemini 4 Carbon timed out after 900 s (not done; it gives no verdict and is not counted). RESULT: clean, 0 blocking points. Both valid critics chose C.

## GPT 6.3 Astra

1. A keeps two writers that treat an explicit administrator setting of 1024 as unset (udev rule, `%post`). Accepted. That is a defect of the PR as it stands and one more reason not to keep it; recorded in DECISION.md and in the tracker note.
2. A's updater tests check configuration strings and a modified scriptlet; they can't show which limit dom0 uses after boot. Accepted. Recorded in DECISION.md; no revision of any kind keeps that file.
3. B gives no workload that needs 256 MiB instead of 4 MiB; other domains' settings don't establish dom0's needs. Accepted. B is not pursued; the tracker note says a returning proposal needs a demonstrated capacity problem that is not a stalled clock call.
4. B's wording ("takes effect after the next initramfs rebuild", "an admin's own options ... still wins") claims more than was verified. Accepted. B is dropped; the tracker note states both points as unverified.
5. C: lead the comment with the effect in plain words. Accepted for the prose step: FACTS.md gives the effect first ("a clock qube that never answers can stop other qubes from starting") and keeps the page arithmetic out of the visible text.
6. C: "#1016 makes both stop waiting after 20 s" states a queued revision as established behaviour. Accepted. FACTS.md says "QubesOS/qubes-core-admin#1016 bounds how long dom0 waits for the clock qube", without a number; #1016 was re-read in the hourly snapshot of 15 Dec 13:08 UTC (open, no review).
7. C: "nobody reported this one" is broader than the evidence. Accepted. FACTS.md: "I found no user report of the limit being reached in normal use" (search terms recorded there).
8. C: one comment, decision first, one reason, the companion PR link, the disclosure; no history, designs, folds or process details. Accepted for the prose step; FACTS.md lists only those facts.

## Gemini 4 Neon

1. The 20 s figure is unverified: #1016's current head uses 10 s (60 s for the lock), and only its queued revision uses 20 s. Accepted (same as Astra 6). No number in any text.
2. C's execution steps are unspecified. Accepted. The queue item says what the judge does: re-read #253, post one comment written by the prose step from FACTS.md, close the PR, push nothing, leave the branch and QubesOS/qubes-issues#11373 as they are.
3. B's override claim is wrong: kmod applies options in basename order, so `/usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf` beats an admin file that sorts before it (`00-admin.conf`), and the PR's test missed `00-*` names. Accepted. Recorded in the tracker note as a defect of the PR's design.
4. B assumes `xen_gntalloc` is loaded from the initramfs, which nothing in this repository does, and the owner note cites `vaio-fixes` (an optional subpackage installing to /etc/modprobe.d) instead of the /usr convention ([#140](https://github.com/QubesOS/qubes-core-admin-linux/pull/140)); C1.2 item 4 and the choice of 65536 against 2^30 elsewhere are unexplained. Accepted. All four go into the tracker note as open questions for any future proposal.
5. A has more defects: `Related to` instead of the repository's bare reference or `For:` ([#215](https://github.com/QubesOS/qubes-core-admin-linux/pull/215)), no copyright line in the new test file ([#208](https://github.com/QubesOS/qubes-core-admin-linux/pull/208)), no type hints ([#213](https://github.com/QubesOS/qubes-core-admin-linux/pull/213)), 74 test code lines for 0 Python lines. Accepted. Recorded in DECISION.md; none changes the choice.
6. D0 problems in PLAN.md sentences. Accepted as a warning for the public text: FACTS.md is a fact list, and the prose step writes the comment and runs style-check on it. PLAN.md is internal and stays as the plan the critics read.

## Decision

C: withdraw. No tree ships, so there is no patch or shape round. Diff on GitHub before: 4 files changed, 150 insertions; after: none (the PR is closed, the branch is kept).
