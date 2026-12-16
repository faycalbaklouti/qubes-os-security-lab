# PREJUDGE-20261216-0855-4: summary (16 Dec 2026)

Judge model: anthropic/claude-opus-5-5 (all 176 assistant messages of this session, direct Anthropic, no fallback).
I wrote none of the patches or texts and changed none. Verdicts are in `JUDGE-QUEUE/verdicts/<id>.json`, written at
2026-12-16T09:20:45Z through a temp file and rename. Final live read of every PR at 09:18Z (anonymous API from the lab host): all six
open, heads equal to each item's `pr_head_seen`, no comment or review by anyone but codecov[bot].

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-core-agent-linux-2-PR-710 (QubesOS/qubes-core-agent-linux#710) | post | Opus 5.5 rewrite (fix, then test) on tree a0eb07b6, shape ship; body = cut text minus one offer sentence (recorded) | pr-body 0 FAIL, 2 WARN; commit-msg 0 FAIL (1 WARN); shape 0 FAIL 0 WARN |
| RESUBMIT-V3-core-agent-linux-2-PR-711 (#711) | post | Fable 5.2 commit d11c2dec (+11 -1, tree 326210b1) checked in the w2b transcript; shape ship; body and title = cut text | pr-body 0 FAIL, 1 WARN; commit-msg 0/0; shape 0/0 |
| RESUBMIT-V3-core-agent-linux-704 (#704) | post | earlier hold answered: firewall.py written fresh by Opus 5.5 from main, shape ship on 3e2c1a38; grounds first; counts match new live logs | pr-body 0 FAIL, 2 WARN; commit-msg 0 FAIL (1 WARN each); shape 0 FAIL, 3 WARN |
| RESUBMIT-V3-core-qrexec-PR-256 (QubesOS/qubes-core-qrexec#256) | **hold** | linked page (tracker 238befc8) still lacks the per-commit ASan/UBSan logs the body claims; the publisher must republish the lane folder and repoint the link (no lane work) | pr-body 0 FAIL, 2 WARN; commit-msg 0/0 x4; shape 0 FAIL, 1 WARN |
| RESUBMIT-V3-core-qubesdb-2-PR-89 (QubesOS/qubes-core-qubesdb#89) | **hold** | disclosure sentence leaves out what was checked by hand; lane RESUBMIT-V3-core-qubesdb-2 restores it; orchestrator should also record keep-or-close | pr-body 0/0; commit-msg 0/0; shape 0/0 |
| RESUBMIT-V3-core-vchan-xen-PR-49 (QubesOS/qubes-core-vchan-xen#49) | post | earlier hold answered (RESPONSES.md, text plan round, body round 2 clean, title = commit subject); round 4 shape ship on 4871cd11 | pr-body 0/0; commit-msg 0/0; shape 0 FAIL, 4 WARN |

Full style-check outputs: `style-check/<id>.txt` in this folder (the shape runs used the bundle head checked out on the
real upstream base; `--last-review` was not passed because no PR has a review by a person).

## One sentence per WARN

- 710 T6 "This PR compares": the council's cut text; it states the change plainly and isn't a self-description of the PR's purpose. S6 on the disclosure: it must stay one sentence. Commit 2 prefix `tests:`: this repository's own test-only commits use it.
- 711 S6 on the disclosure: it must stay one sentence.
- 704 S6 on the grounds sentence and the fix sentence: council cut text; each carries one claim with its scope. Commit prefix `firewall:`: this file's history uses it. Shape size 48: reason in DECISION.md (C3.1). test-copy: the six conntrack argument lists are the expected values of separate cases. old-tests: existing tuples only gain their fourth field.
- 256 S6 on line 1: council cut text. S6 on the disclosure: must stay one sentence. old-tests: fixtures gain an optional `stderr` argument, no test logic removed.
- 49 shape size 137: reason in DECISION.md (C3.1, the init decision in both constructors plus one helper). same-stmt on `libvchan__check_domain_alive`: the existing call sites (7 on base and on head, per DECISION.md).

## Points checked beyond the checklist

- Every bundle head's tree equals `tree_hash` and sits on current upstream main (agent-linux 573c5c05, qrexec af105736, qubesdb ec6e8299, vchan-xen 866285a). The #89 bundle names its ref `rv3-qdb-89`; resubmit_apply picks the head by `head_commit`, so that works.
- Bodies compared with each last prose round's cut text after normalising the proof permalink: 711, 704, 89 and 49 are identical; 710 differs by the one deleted offer sentence and 256 by two whitespace fixes, both recorded in RESPONSES.md.
- Gemini touched no submitted words: for 49 the Gemini 4 Neon body cuts were two DELETEs; for 711 Gemini 4 Neon was only the plan critic.
- No priority verdict (PRIORITY-*/VERDICT.md) or SEC-KIND-XFAM confirmation covers any of the six; the titles match their issues' tags (#11375, #11376 bug:mid; #11321 sec:mid; #11331, #11399 bug:low).
- lanes4 is unreachable (name resolution fails), but every transcript needed was on aws2.

## Which model did what in this lane

| Step | Model |
|---|---|
| All checks, transcript audits, style-check runs, verdicts and this summary | anthropic/claude-opus-5-5 (this session; no fallback) |
| council.py | not run (no missing round to re-run) |
