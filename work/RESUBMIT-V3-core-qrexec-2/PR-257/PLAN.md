# Plan: QubesOS/qubes-core-qrexec#257, bring to the 15 Dec standard (author: Claude Opus 5.5)

## Problem

`qrexec-client-vm --buffer-size=N` with N above the default 64 KiB fails with "Data vchan connection failed" after the policy allowed the call, when the calling qube can't share that many grant pages (1024 pages unless the GUI agent raised the limit; one 1 MiB call takes 513). The PR (one commit 3f4e0451 on 662cbf08) retries once with the default size and logs a warning; the manpage and usage line say so. A maintainer labelled it `Low priority`; no review, no comment. `[bug:low]`.

## Decision: keep the code, split the commit, drop the trailer

The code is what I would write: the retry sits in `handle_data_client()`, the only place that creates the client's data vchan, reuses `VCHAN_BUFFER_SIZE`, and leaves calls without `--buffer-size` unchanged. It was written by Claude Opus 5.5 (OpenCode session ses_db22eea24ffehu7pH2980DG7r1, 7 Dec, RESUBMIT-ATTRIB/attribution.json). The commit has to be replaced anyway: it carries `Co-authored-by: sisyphus-dev-ai` (forbidden since 14 Dec) and mixes the tests into the fix.

## Options

A. Chosen: two commits on the same base 662cbf08, (1) the fix: `agent/qrexec-agent-data.c`, the usage line and the manpage, with the current message minus the trailer; (2) the three tests and the `preexec_fn` parameter they need in `TestClientVm`. The final tree is the posted tree, so the bare-metal proof of 12 Dec (tracker proofs/QubesOS__qubes-core-qrexec__257, the PR commit on v4.3.15) still describes what ships, and no new live run is needed (task rule: a commit split alone keeps the tree).
B. Shrink further (drop the usage-line change or the two failure-path tests). Rejected: the manpage and usage line are where a caller learns that the size can be lower than asked; the no-retry test is the one that guards default-size calls.
C. Withdraw the PR (the 15 Dec w2 lane's recommendation: nothing in the audited repositories passes `--buffer-size`, and the fallback goes below the documented minimum). Not chosen in this lane: the brief asks to bring every listed PR to standard, the maintainer deferred it rather than refused it, and closing is a public decision for the user or a maintainer. Recorded in SUMMARY.md for the orchestrator.
D. Rebase onto main af10573. Rejected: the PR is mergeable, the one commit in between only touches CI files, and a rebase would change the tree the proof tested.

## Text

Written by prose_writer.py from FACTS.md. First: what fails for whom (a second 1 MiB `qrexec-client-vm` call in a qube without the GUI agent fails after the policy allowed it), then the change in one sentence and the one behaviour change (the buffers can be smaller than asked, with a warning; the manpage says so). Testing fold: three to five sentences (bare-metal 4.3.2, stock exits 1, with the change exits 0 after the retry warning, default-size and normal 1 MiB calls unchanged, the target side not measured, proof link) and one fold with the decisive lines (the two `exit=` lines and the retry warning). Qube names in quoted lines mapped to roles. No `Fixes` line (no issue). Title unchanged. Disclosure sentence by this lane.

Maintainers' preference: guide section 6 (the body is usually the commit message; short), C5.3 (no tool trailer), C4.7 (tests in their own commit).

## Decision after round 1 (16 Dec)

Option A, with the withdrawal recommendation recorded for the orchestrator. Round 1 (GPT 6.3 Astra) chose C, withdraw, as did the 15 Dec rework lane; answers in COUNCIL/RESUBMIT-V3-core-qrexec-2-PR-257/round-1/RESPONSES.md. Closing one of our open PRs is a public decision that this lane's brief doesn't give it; the brief asks for every listed PR at the current standard. So the revision is prepared and queued: two commits on 662cbf08 (fix with its documentation, then the tests), the tool trailer removed, final tree d8f406bc (the posted tree). The body states the behaviour change of `--buffer-size` plainly and asks the maintainer whether the option should stay strict. Checks: base 404 passed, fix-only commit 404, both commits 407, ASan/UBSan 407, lint clean; on the base plus the tests the two fallback tests fail and the no-retry test passes. Next: the shape round on d8f406bc.
