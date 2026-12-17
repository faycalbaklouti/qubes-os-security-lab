# REV-1438-MARMAREK-TEST-20261217: answer to marmarek's test question on QubesOS/qubes-linux-kernel#1438

Result: blocked for one orchestrator decision. The reply is written and its council is clean, and the proof folder is staged. The extra cross-family review of the reproducer and the proof page (council item `REV-1438-MARMAREK-TEST-20261217-REPRO`) ended its third and last allowed round with 4 blocking points. All four are fixed and answered in `round-3/RESPONSES.md`, and none changed a result or the reply, but the fixes are not reviewed yet. The queue item is written and held. Nothing was pushed or posted.

## To unblock (orchestrator, on aws2)

1. `touch /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/GRANT-ROUND-4`
2. `bash /srv/lanes/REV-1438-MARMAREK-TEST-20261217/work/review/run-repro-review-r4.sh` (one critic, about 3 minutes)
3. If round 4 is clean, remove `JUDGE-QUEUE/held/REV-1438-MARMAREK-reply.md` on aws. The item `JUDGE-QUEUE/items/REV-1438-MARMAREK-reply.json` (`"priority": "maintainer"`) is then ready for the judge. If round 4 leads to a change on the proof page, run `python3 work/proof/render.py` and then `bash work/proof/assemble.sh` in the lane dir, which re-stages the folder on aws, and update `proof_readme_sha256` in the item.
4. If round 4 still blocks, decide whether its points matter for a reply that links the page, or resume this lane to fix them.

## The question and the answer

marmarek, top-level comment, 2026-12-17T15:29:44Z: "Can you create a test for this? Is it reproducible easily enough to have reliable test? If so, https://github.com/QubesOS/qubes-core-admin/blob/main/qubes/tests/integ/network.py sounds like a good place for such a test."

The reply (aws `REV-1438-MARMAREK-TEST-20261217/reply.final.md`, the reply council's round-2 cut text byte for byte, sha256 def50b3c2276c5ecffcfc121464702afcab96f78be1fa80fdf5abdb31f7f30e7) says: yes, on this machine the race reproduces in about a minute without kernel changes, but not with network load, so network.py seems a poor fit. It asks one question: an integration test under qubes/tests/integ/, or the standalone reproducer. No qubes-core-admin PR was opened.

## Evidence (bare-metal Qubes OS 4.3.2, Xen 4.19.6, KSM off, dom0 boot ID 7824a2b8-eb42-41a8-83e8-a7c58072aefd)

| Kernel in the qube | Grants per cycle | Result | Cycles with a timer run during the free |
|---|---|---|---|
| stock 6.18.66-2 | 8192 | 5 of 5 runs warned, 9 warnings in 280 cycles | 161 |
| stock 6.18.66-2 | 16384 | 5 of 5 runs warned, 14 warnings in 271 cycles | 269 |
| official 7.3.9-1 | 16384 | 5 of 5 runs warned, 36 warnings in 270 cycles | 263 |
| 7.3.9-104, PR head da2c23d0 (tree 0e92e566) | 16384 | 0 of 5 runs warned, 0 warnings in 271 cycles | 264 |

- Network-style load (like test_111 and test_113, 6 rounds on each of 6.18.66-2 and 7.3.9-1): no call of `gnttab_add_deferred()` in the client. Same-boot controls show the probes counted the control's 15,361 frees exactly.
- The 7.3.9-104 kernel configuration differs from the official 7.3.9-1 only in `CONFIG_LOCALVERSION` and `CONFIG_BUILD_SALT`, with the same gcc 14.3.1-4.
- All 65 warnings (59 in the one-minute runs, 6 in preliminary runs) are complete records with RAX = -1. On 7.3.9-1 they are at `gnttab_handle_deferred+0x2db/0x310`, the offset of the 17 December report. The field traces free the grants in munmap, the reproducer with the dealloc ioctl, so only the offset and the interrupted unlock match, not the whole stack.
- `validate_runs.py`: 24 required runs checked, 0 failed, 0 missing. Both scripts' `--selftest` pass.

## Decision

Plan council round 1 chose to reply first and ask (option B). marmarek's "If so, network.py" assumes a network trigger, and netfront's data path never defers. A test would need two qubes, a CPU cap set from dom0 and tracing in a qube, and it would likely fail on every unfixed kernel. Those are decisions for the maintainer.

## Council record (every critic GPT 6.3 Astra, actual gpt-6.3-astra)

- Plan, round 1: blocking, 3 points, all accepted.
- Reply, round 1: clean. 9 cuts taken; the sentence the reader skimmed was deleted; "same stack" was corrected to "same offset".
- Reply, round 2: clean. 7 cuts taken; the final text is the round-2 cut text byte for byte.
- Reproducer and proof page, round 1: blocking, 8 points. Answered with `validate_runs.py`, a record-bounded recount, unique qube names in the publication scrub, and wording changes.
- Round 2: blocking, 4 points. Timing definitions, incomplete evidence, and wording on the network result and the scheduling hypothesis.
- Round 3: blocking, 4 points. Warning cross-checks and exposure, record completeness and the first-RIP rule, and two wording precisions. Fixed, not yet reviewed.

## Checks

- style-check `--kind reply`: 0 failures, 1 warning. S6 is on the test_111/test_113 sentence, kept because the round-2 reader quoted it and it is the case the maintainer would assume was tested.
- style-check `--kind issue` on the proof README: 0 failures, 9 warnings. The models-line warning is expected, since the per-step model list belongs on this page. The 8 W11 warnings are on the qube-name safety line, the argument line and the file list, which need their literal names.
- `render_md.py --check`: 0 errors, 0 warnings. The desktop and phone renders, light and dark, were looked at.

## Models (from the records)

- Claude Opus 5.5: this lane (`out.jsonl`: 690 assistant messages anthropic/claude-opus-5-5 and 40 ai-gateway-anthropic/claude-opus-5-5, the same model on a second route).
- Claude Fable 5.1: the reply draft (`/srv/lanes/prose_writer.py`, `/srv/prose-writer/REV-1438-MARMAREK-TEST-20261217-REPLY/MODEL.txt`, 3 of 3 messages). Two edits by Claude Opus 5.5 were reviewed in reply round 2.
- GPT 6.3 Astra: every council round.

## Test host and the other lane

perf3bm is clean (`/root/e2e/SWAP.log` lines 660-663, and `logs/host-package-changes.log` in the proof). The 7.3.9-1 network run and its control (16:45:06 to 16:47:40 UTC) overlapped the qubesd-stopped window of RESUBMIT-V3-core-admin-1029. Our qvm-* calls went to their test process and touched only our qubes. Their note is SWAP.log line 655, ours line 656. Ours was delivered; the "Host key verification failed" came from a nested ssh to the same host.

## Follow-up outside this lane

If marmarek wants an integration test, it belongs in a new module under qubes/tests/integ/, built on the core-admin fixtures and with real failure handling. It would fail on unfixed kernels until both kernel series carry the fix.
