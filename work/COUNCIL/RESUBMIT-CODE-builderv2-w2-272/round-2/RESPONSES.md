# Responses to council round 2 (patch on 28019da4), RESUBMIT-CODE-builderv2-w2-272

Critics: Gemini 4 Neon answered (2 blocking, 5 non-blocking). Gemini 4 Carbon returned an empty answer, so it counts as not done. GPT 6.3 Astra was still waiting for a critic slot when round 3 started (this council gives `RESUBMIT` items a slot only while fewer than 42 critics run); its critique, if it arrives, is answered at the end of this file.

`git diff --shortstat 12fc331` before this round (28019da4): 2 files changed, 42 insertions(+), 1 deletion(-) (script +7 -1, test +35). After (76864cc2, tree 02489d35): 2 files changed, 47 insertions(+), 1 deletion(-) (script +9 -1, test +38). The growth is the `..` check that Neon showed was missing (2 lines) and the test cases for it and for missing files (3 lines).

## Gemini 4 Neon, blocking

1. **`..`, `.` and empty names pass, and the loop signs a malformed entry.** Accepted for `..`, fixed in the owner. A name of exactly `..` names the parent directory, so it does point outside `$dir`, and our own qubes-issues#11390 says the script should reject path separators and `..`. Reproduced on 28019da4 and on `main`: `qb package sign` exits 0 and signs an entry for `..` (e2e Case A2). The check is now a loop over the extracted names with the hashing loop's own splitting (`read -r _ _ name`) that refuses `..` and any name containing `/`, before signing. Under dash and bash, `..`, `../outside`, an absolute path and a tab-separated `..` give rc=1 and nothing signed; normal, empty, re-sign, missing-file, `.`, empty-name, spaced and `..x.rpm` input sign byte-identically to `main` (`tmp/proto3.sh`). On 76864cc2 end to end: Case A2 rc=1 with the revision, rc=0 with `main` and with the script reverted.
   Rejected for `.` and the empty name, with the reason: both name `$dir` itself, not anything outside it, and `main` signs the same entry for them. An empty name can't be refused without breaking the empty section either: the extracted text reads as one empty line there. The comment, the error message and the commit message now say what the check refuses.
2. **Evidence missing on the final commit; the test leaves behaviours uncovered.** Accepted in part.
   - Evidence: the round-2 context really showed no lint results; my filter had dropped those lines. All runs are now on 76864cc2, the round-3 artifact (context file `council-context-patch-r3.md`): the four sign cases, the regression, the three test arms, `./run-tests.sh tests/test_scripts.py` (21 passed, `main` 20), CI's pytest targets (the same 10 executor failures on both trees) and black, shellcheck and mypy (identical findings on both trees).
   - Test: accepted for the behaviours the commit message names. The positive case now lists a missing package after a present one, so the earlier head's regular-file check (and pipefail) fail it while `main` and the fix pass; the negative case covers `..` as well as `../outside`. Rejected for separate assertions on `.`, empty names, absolute paths, mixed entries and the empty section: `.` and empty names aren't refused by design (point 1), an absolute path takes the same branch as `../outside`, and the empty section is no behaviour change (identical output on scratch copies). C4.3 asks for one test per behaviour the commit message names.

## Gemini 4 Neon, non-blocking

- `[ -z "$files" ] || printf ... |` is harder to read than if/fi: rejected. An `if` around the pipeline means re-indenting the untouched hashing loop or leaving it unindented inside the `if`; the one-line guard keeps the loop as it is and passes shellcheck.
- Repeated "The check" and "runs" in the commit body: fixed ("This happens before the hashing loop, because that loop sits in a pipe to gpg"; "Listed files don't have to exist").
- "hashes every file it lists": fixed ("every file listed in its Checksums-Sha256 section").
- `sign_rpm:` prefix warning: kept, reason recorded in push.md and the lane note (the history uses plugin names as prefixes: `publish_rpm:`, `publish_deb:`, `source_deb:`, `build_windows:`; the PR already carries the subject).
- Assert the error message and that no `.signed` file remains: rejected. C4.5 says not to assert strings that restate the code. The check exits before the subshell that would create `$buildinfo.signed`, and a leftover file would change nothing users see.

## Gemini 4 Carbon

Empty answer (1 byte): not done, no points to answer.

## GPT 6.3 Astra

Not run when round 3 started (no free slot for this item). Answered here if it arrives.
