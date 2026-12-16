# RESUBMIT-V3-v4l2loopback-v4l2loopback

Writer and lane model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5); Fable access was not used.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [v4l2loopback/v4l2loopback#685](https://github.com/v4l2loopback/v4l2loopback/pull/685) | keep the code; new commit subject (61 -> 57 chars), new body and title | 1 (fix only; the repository has no automated tests to put in their own commit) | 1 file, +2 -1 before; 1 file, +2 -1 after (same tree 5337f4216520a8b88a04355833ed2c3db30b5720) | 16 Dec: base and branch build against 6.8.0-155 headers, CI clang-format check clean on both; 12 Dec end-to-end proof still holds (same tree) | [proof 99d80af](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/99d80af9ed6bee6c53392cba0166887ea087af4a/proofs/v4l2loopback__v4l2loopback__qbuf-bytesused/README.md) | JUDGE-QUEUE/items/RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685.json (pr-revision) |

## Councils
- RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685 round 1 (plan): Gemini 4 Neon, 3 blocking (2 accepted, 1 accepted in part), all answered in RESPONSES.md; GPT 6.3 Astra gave no critique. An earlier attempt at round 1 was killed by my cell's time budget before any critique (GPT gave a preamble only); I removed that partial folder (it had not reached the lab host) and ran the round again.
- RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685 round 2 (shape) on tree 5337f421: Gemini 4 Neon, ship, clean. TREE.txt and RESPONSES.md in the round folder.
- RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685-body round 1 (prose, cut-only): GPT 6.3 Astra, clean. Final body = cut-body.md with one restored fact ("a kernel built without hardened usercopy"; the cut made it false). Title cut rejected: the title stays the commit subject.

## Checks
- style-check --kind commit-msg: 0 failures, 0 warnings (before the subject change: FAIL subject 61 characters).
- style-check --kind shape --git ... --base origin/main: 0 failures, 0 warnings.
- style-check --kind pr-body on body.md with title.txt: 0 failures, 0 warnings (the cut removed the draft's W11 and T6 spans).

## Model record (each step)
- finding: unknown (attribution.json).
- verification: Claude Fable 5.2 (12 Dec advisory review, document evidence); 12 Dec VM runs: model not named in attribution.json; 16 Dec build and lint check: Claude Opus 5.5 (this lane).
- code: Claude Opus 5.5 (12 Dec, session ses_d96e78124ffepBXtHHkopN4abk, transcript); commit subject change: Claude Opus 5.5 (this lane).
- review: 12 Dec unknown; plan round 1 and shape round 2: Gemini 4 Neon; body prose round: GPT 6.3 Astra.
- text: Claude Opus 5.5 (prose_writer.py and this lane); the old Gemini 4 Carbon body is replaced.
- kind judgement: [bug:mid] kept by Claude Opus 5.5 (this lane) per the orchestrator note.
No refusal fallback answered any step of this lane (all assistant messages were claude-opus-5-5).

## Notes
- No duplicate: the PR is ours (docs/submissions.md line 257); no earlier item for it in JUDGE-QUEUE items/held/done/claimed.
- aws3 was unreachable over ssh (timeout), but no lab was needed: the tree is unchanged.
- No VM or throwaway qube was started; the only container (ubuntu:24.04 build) ran with --rm.


## Hold fix, 16 Dec (pre-judge automatic round 1: proof README author)
Lane model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5).

| PR | change | proof | council | queue item |
|---|---|---|---|---|
| v4l2loopback/v4l2loopback#685 | new proof README for the same 12 Dec logs; body proof link -> PROOF_URL; code, bundle, title and the rest of the body unchanged | proof-for-publish/v4l2loopback__v4l2loopback__685/ (proof_author_lane set to this lane) | RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685-proof: round 1 plan (GPT 6.3 Astra, 3 blocking, all answered), round 2 prose cut-only (GPT 6.3 Astra, clean, one fact restored) | JUDGE-QUEUE/items/RESUBMIT-V3-v4l2loopback-v4l2loopback-PR-685.json, updated in place |

- Proof folder: 13 logs, byte for byte the 12 Dec files except the VM hostname (e2e-k1b-v4l -> test-vm); poc.c, writer.c, v4l-guest.sh with the lane name and a wrong KASAN remark removed from header comments; the tested patch added; host-side VM scripts left out (lab paths). The README states all of this and drops the old README's GStreamer note and KSM claim, which no log shows.
- Checks: style-check --kind issue on the README: 0 FAIL, 1 WARN (W11 on the rerun instruction; the directory names are what the reader must type). git check-ignore on every file: only the `!proofs/**/*.log` re-include rule matches, nothing is ignored. grep for k1b, e2e-, aws, /srv/ in the folder: none.
- Model record for this fix: proof README text Claude Opus 5.5 (this lane); critic GPT 6.3 Astra (both rounds); no refusal fallback answered.
- Open for the judge: the body says main and the branch were built with `make && make install`; the page shows the install (make install) and the built and installed module hashes, but no log prints the build command. I left the body as is, since the hold asked to change nothing else.
