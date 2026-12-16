# FACTS: QubesOS/qubes-builderv2#272, body of the revision (16 Dec 2026)

Fact sheet for the PR description, written by Claude Opus 5.5 from the final diff (`final.diff`, two commits), the proof README and the shape round (tree `c5e6555f60a97863358151eceb3f7c0728ce946e`, verdict in `COUNCIL/RESUBMIT-V3-builderv2-PR-272-shape-s3`). Updated in session 3 after the code was written again: only the line counts and the sentence on how the section is read changed, and the body's text doesn't contain either. Placement: V visible, T inside the bold "Testing and verification" fold, F a plain trace fold below it, P proof page only, X leave out.

The body replaces the current one completely. Nobody but the Codecov bot has commented, so the text describes the branch as it is now. Don't mention an earlier version of the PR, a "v2", or what changed since.

## Item

- Title (not part of the body, unchanged): `sign_rpm: validate filenames in update-rpmbuildinfo [bug:low]`.
- Kind `bug:low`. The text makes no security claim. A refused name reveals nothing: the problem is that the signing script hashes and signs an entry for a file outside the build directory. Don't call it a security issue or a hardening fix, and don't write "attacker".
- Two commits: the fix (`update-rpmbuildinfo`, +13 -1), then a test commit (`tests/test_scripts.py`, +39).

## What breaks (V, sentence 1 without file or function names)

- The sign stage signs buildinfo entries for files outside the build directory. A buildinfo that lists a name like `../../../host-secret.txt` makes the signing host hash that file and sign its SHA-256 and size into the buildinfo's signed checksums.

## Who hits it and when (V, one clause)

- Only a build whose buildinfo names such a path. The buildinfo comes from the build executor (for example a disposable), and the sign stage reads it later on the signing host. Normal builds don't list such names.

## Cause (V, one sentence)

- `update-rpmbuildinfo` hashes every name in the `Checksums-Sha256` section as `$dir/$name` and never checks the name.

## The change (V, behaviour terms)

- Before signing, `update-rpmbuildinfo` refuses the whole buildinfo if a listed name contains `/` or is `..`. It prints `ERROR: invalid file name in <buildinfo>: '<name>'` and exits 1. The sign stage then fails, and that buildinfo isn't signed. The RPMs are signed in an earlier step, which is unchanged.
- One small shell function, `checksums()`, prints the section; both the check and the hashing loop call it, with the same field splitting.

## Why this design (V, at most two short sentences)

- The check runs before the hashing loop because that loop sits in a pipe to gpg, where an error doesn't stop the script.
- Listed files don't have to exist, as on `main`. A buildinfo lists every RPM that mock built, but copy-out only takes the names the source stage predicted. dummy-psu 1.0.1-4, for example, lists `dummy-psu-debugsource`, which isn't copied out. Making a missing file an error would make the sign stage fail for such builds. (V: one sentence; the 25-of-1,740 count is P)

## Verification (T: three to five plain sentences; F: the decisive lines)

Where: the `qubesos-ci:latest` container (Fedora 45) with `qb` and the local executor. example-advanced and dummy-psu were built for host-fc41 with `main`, their signed tags verified. Then `./qb package sign` ran on copies of those artifacts with `main` and with this revision. For the refused cases, the harness appended one line to a real buildinfo, the way a broken or compromised build could.

Results (T, in words):
- With `main`, a listed `../(...)/host-secret.txt` is hashed and its digest signed into the buildinfo (rc=0). With this change, the sign stage fails and the buildinfo isn't signed (rc=1). The same holds for `..`.
- dummy-psu as built signs as on `main`: rc=0, 2 of its 6 listed entries signed, good signature.
- Normal use: sign, sign again on the signed files, and publish all exit 0, all 10 published RPMs pass `rpmkeys --checksig`, and `repomd.xml.asc` verifies, with `main` and with this change.
- The new test fails on `main`, passes with the fix, and fails again with the script reverted. Each commit passes `./run-tests.sh tests/test_scripts.py` (20 tests, then 21). CI's other `pytest` targets and lint give the same results as on `main`.
- Not covered: the build ran with the local executor, not in a Qubes disposable, and the extra lines were added by the harness.
- Proof page with the full logs: PROOF_URL

Decisive lines (F, one plain fold, verbatim from the proof log; keep them exactly):

```text
== Case A: the example-data buildinfo also lists ../../(...)/host-secret.txt
[stock] qb package sign rc=0 host_file_hash_in_buildinfo=1 buildinfo_signed=1
[revision] qb package sign rc=1 host_file_hash_in_buildinfo=0 buildinfo_signed=0
== Case B: dummy-psu as built (its buildinfo lists dummy-psu-debugsource, which copy-out skipped)
[stock] qb package sign rc=0 listed=6 signed=2 good_signature=1
[revision] qb package sign rc=0 listed=6 signed=2 good_signature=1
[stock] sign rc=0, sign again rc=0, publish rc=0; published RPMs with good signatures: 10 of 10; repomd.xml.asc good_signature=1
[revision] sign rc=0, sign again rc=0, publish rc=0; published RPMs with good signatures: 10 of 10; repomd.xml.asc good_signature=1
```

In these lines `stock` is `main` 12fc331 and `revision` is this branch. The fold's summary should say so.

## Limits (at most one visible clause, the rest T or P)

- `.` and empty names aren't refused. They name the build directory itself, which the script can't hash, and they sign the same entry as on `main`. (P)
- A symlink inside the build directory is still followed. Copy-out from a Qubes disposable already refuses symlinks that point outside the copied file, and the container executor isn't an isolation boundary. (T, one clause, or P)
- On `main` a missing listed package stops the hashing loop, so later entries go unsigned (dummy-psu signs 2 of 6). This change keeps that behaviour. It's a separate issue and not part of this PR. (X in the body, a tracker note)

## References (V, last line of the text)

- `Fixes QubesOS/qubes-issues#11390`, as the last line. The fix commit ends with the same line.
- Don't write an AI-disclosure line or a model list: the lane adds the disclosure sentence after the text.

## Reference size

This repository's merged PRs: median 12 visible words, p90 64 (guide section 6). Keep the visible part to the what and why above, two or three short paragraphs. Everything about testing goes in the fold.
