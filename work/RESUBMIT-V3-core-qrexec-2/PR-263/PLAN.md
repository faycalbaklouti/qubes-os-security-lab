# Plan: QubesOS/qubes-core-qrexec#263, bring to the 15 Dec standard (author: Claude Opus 5.5)

## Problem

When a qube calls a RemoteVM and dom0 resolves the call to another RemoteVM (the user picks it in the prompt, or an `allow target=` rule redirects), `AllowResolution.execute()` passes the requested target to the relay's transport service, so the relay reaches the RemoteVM the caller named; with `@default` the call fails with "Request refused" (QubesOS/qubes-issues#10914, filed by marmarek). The PR (one commit ff1fdbdf, tree ce404c67) changes one line to use the resolved target's name and adds two tests in the same commit. `[sec:mid]`.

## Decision: keep the code, split the commit

The tree ce404c67 passed a removal-only shape round on 14 Dec (RESUBMIT-CODE-core-qrexec, round 4, three `ship`), the judge pushed it on 15 Dec, and nobody has reviewed or commented since. The change is one line in the owner (the RemoteVM branch of `AllowResolution.execute()`, the only place that builds `TRANSPORT_RPC+<target>+<service>`), reading `target_info['name']` that the branch already holds. Nothing to shrink. What breaks the 15 Dec rules is the commit: the tests sit in the fix commit.

## Options for the commits

A. Two commits, chosen: (1) the fix, `qrexec/policy/parser.py` only, with the current message; (2) the two tests in `TC_40_evaluate`, `tests: ...` subject. Commit 1 passes the existing suite (404 on main); commit 2 adds the two tests, which fail on the base and pass with the fix. Final tree stays ce404c67, so the 14 Dec live proof and the shape verdict on that tree still describe what ships.
B. Tests first, as an expected-failure commit, then the fix. Rejected: it needs a temporary expected-failure annotation and a second edit of the test to remove it; A has neither.
C. Keep one commit. Rejected: C4.7 (user, 15 Dec).

Evidence for A: code skill C4.7; the guide's commit section (25% of subjects use `component: summary`, `tests:` among them, e.g. `f88307c test(agent): ...` is an outlier, `tests:` is the repository's form).

## Text

The body is written again by prose_writer.py from FACTS.md and the final diff. What the reader needs first, as a `sec` item: the security grounds in the first lines (a compromised qube; it controls the target it names; dom0's choice of RemoteVM, by prompt or `target=`, is not what the relay reaches; RemoteVMs are opt-in, two of them must share one relay and the other system must accept the call; shown on Qubes OS 4.3.2 with official packages), then the issue's symptom, then cause and change in two sentences. Testing fold: three to five sentences (live run of the release4.3 form on 4.3.2, before/after/again, the regression list, `main` has unit tests and lint only, proof link) and one plain fold with the decisive lines (the `RESULT: FAIL / PASS / FAIL` regression-test lines). Full logs stay on the published proof page (tracker d0b48fd4, proofs/QubesOS__qubes-core-qrexec__263). Title unchanged. Last lines: `Fixes QubesOS/qubes-issues#10914`, then the disclosure sentence written by this lane.

Maintainers' preference for size: the guide, section 6 (median 19 visible words, the body is usually the commit message; #242, #230, #220), marmarek's 15 Dec steer (testing in its own bold fold). The security grounds are the one addition a `sec` item needs (description skill D4.1).

## Decision after round 1 (16 Dec)

Option A. Round 1 (GPT 6.3 Astra) blocked on the text plan and on missing records; answers in COUNCIL/RESUBMIT-V3-core-qrexec-2-PR-263/round-1/RESPONSES.md. Changes: the fix-only commit is tested (404 passed) and the tests commit (406 passed), lint clean on both; the second subject is now "tests: cover RemoteVM prompt selection and UUID redirects"; a new proof folder records the split's checks and links the 14 Dec live record; FACTS.md states the grounds as the observed effect and lists the live-run limits for the testing fold. Code unchanged, final tree ce404c67. Next: the shape round on that tree.
