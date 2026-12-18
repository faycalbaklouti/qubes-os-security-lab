# SUMMARY: PREJUDGE-20261218-1234-1 (judge of REV-1047-BEN-pr1047-revision)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council (applied through the queue README step 3 checks) 2026-12-18T12:35Z

| Item | Decision | Reason | style-check |
|---|---|---|---|
| REV-1047-BEN-pr1047-revision (pr-revision, QubesOS/qubes-core-admin#1047) | post | Answers ben-grande's review of 18 Dec 10:31Z (read dom0's mode dynamically; no `pv` in the docstring) with a stateless property that reads /sys/hypervisor/guest_type and a separate tests commit; the tree, councils, body, claims and authorship check out. The executor still needs carried_commits support in resubmit_apply.py for ben's unchanged carried commit (orchestrator tool change). | pr-body 0 FAIL / 11 WARN; commit-msg 0 FAIL on all 12 (4 prefix WARN); shape 0 FAIL / 4 WARN |

Verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/REV-1047-BEN-pr1047-revision.json (tree 6dc3a3e59e5db40359c9ea552dc7cf385ed6e2a0, body sha256 f4f0b1e2826949809be54765094faffd5cf242ccf1f42ac95177b7310e18d66e, PR head seen 52ee00ac558633a23111cd9e1b62e1ab2a24de8b, last other activity 2026-12-18T10:31:02Z).

## What I checked myself
- Fresh clone of upstream: the bundle (sha256 ca82da91...) needs fb2b66d8 (main head). Its head 87c1e5b2 has tree 6dc3a3e5, equal to tree_hash and to the shape round's TREE.reviewed. The shape series and the patch round 3 inputs match the bundle by patch-id.
- The ten later commits have the same patch-ids as the PR head. Ben's carried 01ac6e4a matches his fe4b39ea in patch-id, author, date and message. No Co-authored-by trailers.
- CI container (localhost/qubes-ci-ca) on the exact tree: devices_block, devices_pci and vm/adminvm give 106 passed, 2 skipped, 26 subtests, matching the body.
- body.final.md is the round-3 cut text byte for byte, except PROOF_URL, which the publisher replaced with the f1b58ab6 permalink. The published README equals the lane copy.
- New claims in the body checked against modules-per-commit.log, suite-rev.summary.txt, four-arms.log, the live vmcheck logs and pvh-attempts.txt.
- Final API read at 12:42Z: PR open and a draft, head 52ee00ac, base fb2b66d8; the newest comment or review by someone other than us is ben's at 10:31:02Z.

## WARN answers (one sentence each)
- pr-body lead / T1 "On main,": the opening sentence is unchanged from the posted body and was answered by the earlier judge; this revision didn't touch it.
- pr-body W12 possessives (lines 1, 3, 117) and S6 long sentence and semicolons on the disclosure line: these are unchanged posted wording, and the disclosure is kept as one sentence by rule.
- commit-msg prefix (vm/adminvm:, ext/pci: x2, ext/block:): the repository's own history uses these prefixes, Marek's commits included.
- shape size (148 non-test lines): this is the whole series, of which this revision adds 10 lines; the 17 Dec shape rounds answered the size.
- shape old-tests (5 removed lines) and private (7 _private names): these are in the block fixtures and the _libvirt_domain mocks from the earlier commits, unchanged here and answered on the PR head.
- shape lead: the same as the pr-body lead WARN above.

## Notes
- Executor gap: resubmit_apply.py step4_rebuild holds commits not authored by us. The item's carried_commits must be honoured, as post_apply.py already does, before this revision can be pushed. The lane flagged this and says the orchestrator is fixing it.
- RESUBMIT-ATTRIB/attribution.json doesn't exist (only the 16 Dec attribution-v1.json, which predates #1047), so authorship rests on the transcripts and the lane's model table.
- Pre-existing and disclosed: four PCI unit tests fail at the intermediate "Cache PCI devices" commit (the orchestrator's decision of 17 Dec 23:53Z; our #1047 comment asks ben about it). This revision doesn't change them.

## Models per step (this session)
| Step | Model |
|---|---|
| Judging the item, every check, the verdict, this summary | Claude Opus 5.5 (anthropic/claude-opus-5-5); every assistant message of this session, no refusal fallback |
| Council reruns | none (no round was missing) |
