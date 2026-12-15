# JQ-EXP-U25-ver: judge of the three EXP-U25-ver items

2026-12-14T03:59:49Z. Separate judge (maintainer view, clarity, priority); I wrote none of these texts. Model: Opus 5.5. No subagents, no Matrix posts.

| Item | Decision | Public result | Kind:priority |
|---|---|---|---|
| EXP-U25-upgrade-devices-file | posted | https://github.com/QubesOS/qubes-dist-upgrade/pull/26, signed commit 8c446065222c, code-signing success | sec:mid |
| EXP-U25-btrfs-devices-file | posted | https://github.com/QubesOS/qubes-issues/issues/11413, Minor bug template, P: minor, type Bug | sec:low |
| EXP-U25-fix7000 | posted (review, no PR) | https://github.com/QubesOS/qubes-core-admin-linux/pull/246#pullrequestreview-6324499544, one inline suggestion | bug:mid |

Records: JUDGE-QUEUE/done/<id>.md for each item (what was posted, why, what changed). The exact texts posted are in `posted/` here.

## How each gate was decided
- Matrix inbox (/tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl), checked at 03:39 UTC and again right before each of the three posts (03:55, 03:56, 03:57): the only invisiblethingslab.com messages are ben's two from 12 Dec, both before 13 Dec 00:25 UTC. Nothing asked to stop, pause or slow down.
- Kind: QSB-078 is the project's own bulletin for dom0's LVM reading qube-controlled devices, in exactly the two setups of items 1 and 2, with management actions blocked and parser exposure as impact. So both are `sec`, although the shown effect is availability; EXP-RULES' "DoS-only is non-security" line was weighed and is overridden by that precedent. Neither text claims more than was shown.
- Backports: qubes-dist-upgrade's release4.2, release4.3 and master equal main, so one PR on main is enough; no backport PR or comment.
- Upstream state re-read right before each post: qubes-dist-upgrade main 2e5077735aab with 0 open PRs; #246 head 821b1e47 with no reviews; #805 and #7000 unchanged since the verifier's read.
- Proof permalinks (tracker commits 1e143061, 670b1371, 7654c78d): HTTP 200, identical to the lane copies, newest versions of their folders.

## Loose ends for the orchestrator
- Two-family cross-check: still incomplete for the verdicts behind all three items (EXP-U25-ver/MODELS.md). This judge is the same family as the verifier. If a Gemini read of EXP-U25-ver/SUMMARY.md and the proof READMEs refutes anything, edit or close #26 / #11413 / the review.
- #26: `continuous-integration/pullrequest` and `maintainer-tag` were pending at 03:55 UTC; look at CI before treating it as settled.
- Matrix: the three public actions above can be announced (I don't post there). They are logged in ACTIONS.md.
- Unconfirmed, not investigated: in both upgrade arms of EXP-U25-ver the `kernel-6.18.64` package was not installed by stage 3 and dom0 kept booting 6.6.77. Might be a separate qubes-dist-upgrade bug or a lab artifact (mirror timeouts).
- qubes-doc companion for #11413 (`lvmdevices --adddev` in the secondary-storage guide) is tested by EXP-U25-ver but was not sent; ben prefers a PR with each issue, so a later doc PR that references #11413 would fit, paced with EXP-U28's qubes-doc items.
- The tracker's proofs/README.md index rows for the #7000 and Btrfs folders still carry their first wording (noted by EXP-U25-ver; publish_and_push.py does not rewrite rows).
- ISSUE-FIX-CLAIMS.txt: appended a correction line for #7000 (draft #246 fixes it; we reviewed).

## Cleanup
Local scratch /tmp/opencode/JQ-EXP-U25-ver (shallow clone 260 KB, copies of the lane files) is deleted after this upload.
