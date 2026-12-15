# FACTS: QubesOS/qubes-builderv2#272 (revision)

Fact list for the prose step (D1.1), written from the final diff and the proof README. Placement: V visible, F fold, P proof folder only, X drop. The current body is replaced, not edited: it describes the earlier head (symlink, dotfile and missing-file errors), which no longer exists.

Title (unchanged): `sign_rpm: validate filenames in update-rpmbuildinfo [bug:low]`. The commit subject is the same without the tag. Not a security item: the kind stays `bug:low` (kind sweep of 14 Dec and its cross-family check: digest and size of signing-host files only, no secret recovered; qubes-issues#11390 is labelled `P: minor`, no `security` label).

| # | Fact | Place |
|---|---|---|
| 1 | Symptom: the sign stage signs a buildinfo whose package list names a file outside the build directory. `update-rpmbuildinfo` hashes every name listed in the buildinfo's `Checksums-Sha256` section as `$dir/$name` on the signing host, so a name like `../../home/user/secret` puts the SHA-256 and size of any file the signing user can read into `Signed-Checksums-Sha256`, signed with the repository key. | V |
| 2 | Who: the build executor writes the buildinfo (for example a Qubes disposable), so a compromised component build controls its contents; the sign stage runs on the signing host. | V (one clause) |
| 3 | The change: before signing, `update-rpmbuildinfo` refuses the whole buildinfo if a listed name contains `/` or is `..`. It reads the names with the same splitting as the hashing loop. Script +9 -1, one test in `tests/test_scripts.py`. | V |
| 4 | Why a check before the hashing loop: that loop runs in a pipe to gpg, where an error doesn't stop the script. | V (one clause, if the text explains the design) |
| 5 | Why listed files don't have to exist: normal builds list packages that copy-out skipped (mock builds packages the source stage didn't predict, for example `dummy-psu-debugsource`). The earlier head of this PR made that an error, and its sign stage fails for dummy-psu 1.0.1-4. On yum.qubes-os.org, 25 of 1,740 R4.3 buildinfo files (16 builds of 5 packages) sign fewer entries than they list. | V (it is the behaviour change from the head a reviewer may have read); counts F or P |
| 6 | Verification, e2e: example-advanced and dummy-psu built for host-fc41 with `qb` in the qubesos-ci container (Fedora 45), local executor; `qb package sign` with `main`, the earlier head, the revision and the revision with the script reverted. Results: the proof README's table (3 rows: `../` name, `..`, dummy-psu). | V: one sentence plus the proof link; the table may be the one example (D1.3, at most 3 rows) |
| 7 | Verification, regression: sign, sign again on signed files, publish: rc=0 with `main` and the revision; 10 of 10 published RPMs pass `rpmkeys --checksig`, `repomd.xml.asc` verifies, signed lists identical. | V (half a sentence) |
| 8 | Verification, tests: the new test fails on `main`, passes with the fix, fails with the script reverted; `./run-tests.sh tests/test_scripts.py` 20 passed on `main`, 21 with the revision; CI's `pytest` targets have the same 10 executor failures on both trees; black, shellcheck and mypy findings identical on both trees. | F |
| 9 | Limit: not run with a build in a Qubes disposable; the harness added the extra buildinfo lines. | V (one clause) or F |
| 10 | Limit: `.` and empty names aren't refused (they name the build directory itself, and `main` signs the same entry); symlinks inside the build directory are left to copy-out (qfile-unpacker refuses ones pointing outside for the qubes executor; the container executor is no isolation boundary). | F (only because the earlier body claimed symlink and dotfile handling) |
| 11 | Out of scope: the shorter signed lists on `main` (fact 5) are a separate bug, kept as a tracker note, not in this PR. | X in the PR text |
| 12 | References: `Fixes QubesOS/qubes-issues#11390`. Proof: PROOF_URL (the publisher replaces it with the permalink of `proof-for-publish/QubesOS__qubes-builderv2__272-r2/README.md`). | V |
| 13 | Models line, from the attribution record and this lane: finding by an unrecorded session; first patch and first e2e proof by Claude Opus 5.5; reviews of the first head by Claude Fable 5.2 and Gemini 4 Carbon; this revision's patch, test and e2e runs by Claude Opus 5.5; council review by GPT 6.3 Astra and Gemini 4 Neon (rounds and verdicts in the queue item); text by the prose step's model. | V (trailer), then `Written with AI assistance.` |

Folds (D2.6): one per run, between the visible text and the trailer: before (`main`), after (revision) and the regression, from `logs/phase2-sign.log` and `sign-cases/`; the unit and CI runs from `logs/`.

No reply is owed: nobody but Codecov commented on #272.
