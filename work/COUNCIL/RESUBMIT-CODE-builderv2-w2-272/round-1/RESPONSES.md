# Responses to council round 1 (plan), RESUBMIT-CODE-builderv2-w2-272

Round result: incomplete. GPT 6.3 Astra answered (3 blocking points); both Gemini critics (4 Neon, 4 Carbon) timed out at 900 s with no critique, so they count as not done. Round 2 runs on the patch with the plan as context.

`git diff --shortstat 12fc331` before this round (PR head `5577325`): 1 file changed, 16 insertions(+). After (commit `28019da4`, tree `9079e175`): 2 files changed, 42 insertions(+), 1 deletion(-), of which the script is +7 -1 and the test +35. The non-test change halves (16 to 8 lines); the growth is the new test, which the PR head didn't have and the guide asks for ("A behaviour change comes with a test that exercises the real path").

## GPT 6.3 Astra, blocking

1. **Option C adds a signed entry for an empty checksum section.** Accepted, fixed in the owner. The loop input is now `[ -z "$files" ] || printf '%s\n' "$files"`. Checked on scratch copies under dash and bash (`tmp/proto2.sh`): for an empty section, a normal buildinfo, a missing listed file and a re-sign, the signed body is byte-identical to main's; a `../outside` entry gives rc=1 and no signed output.
2. **The positive test can pass with an empty or wrong signed list.** Accepted, fixed in the test: after `gpg --verify`, it asserts the line ` <sha256 of the file> 3 foo.rpm` in the signed buildinfo. The negative half stays (rc != 0 and the file unchanged). Three arms with the previous commit `4c3ff583` (same script logic for non-empty input): fails on main, passes with the fix, fails with the script reverted; rerun on `28019da4` in progress.
3. **`[bug:low]` lacks a threat-model justification.** Rejected, with evidence: the kind was judged on 14 Dec by the skeptical sweep (`SEC-KIND-SWEEP-20261214/SWEEP.md` line 129: "stays bug:low ... size+SHA-256 oracle only; hardening fix, no secret recovery demonstrated") and confirmed by the cross-family check (`SEC-KIND-XFAM/VERDICTS.md` line 83, Claude Opus 5.5: "Size and SHA-256 of signing-host files only; no secret recovered"). Maintainers labelled qubes-issues#11390 `P: minor` with no `security` label. Nothing new was demonstrated in this lane, so the tag stays as on the PR and the issue.

## GPT 6.3 Astra, non-blocking

- Ownership and parser reuse: accepted (C). The section's sed expression appears once on base and once on head.
- Compatibility: accepted. A and B are out. The truncated signed lists on main become a tracker note (`TRACKER-NOTES.md`), not part of this PR.
- Scope of the check: accepted. FACTS.md says the check rejects names containing `/` and nothing else; symlinks are left to copy-out (qfile-unpacker for the qubes executor), and FACTS.md says so as a limit.
- Test placement and proof: accepted. The test is in `tests/test_scripts.py` (CI's `pytest` job) with `home_directory` and the CI key `632F8C69...`; the final run includes `./run-tests.sh tests/test_scripts.py` as well as CI's pytest targets and linters on main and the revision.
- Commit wording, `reject paths` instead of `validate filenames`: rejected. The subject is still accurate (the change validates the listed names and refuses those with `/`), it is the PR's current title, and the body says exactly what the check does. The body now says why the check runs before the hashing loop.
- PLAN.md wording ("rely on that without knowing it", "the loop hit a listed file", "none", "fails closed"): accepted; the plan's Choice section below states the counts and what each run showed. 25 files are 16 distinct builds of 5 source packages; our own dummy-psu 1.0.1-4 build reproduces the shorter signed list (6 listed, 2 signed) on main.
- "Three arms recorded": accepted; the arms are main with the new test, the fix, and the fix with the script reverted.
- PR presentation: passed to the prose step in FACTS.md (problem first, then the check, then the result and the proof link).
