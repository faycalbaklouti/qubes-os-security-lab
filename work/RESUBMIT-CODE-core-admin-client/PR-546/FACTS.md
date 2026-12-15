# FACTS for QubesOS/qubes-core-admin-client#546 (revision)

D1 fact list for the prose step, written by Claude Opus 5.5 from the final diff and the proof folder. The body is written again from this list, not edited on top of the current body (D2.9). Placement: V visible, F fold, P proof folder only, X leave out.

## Title

`qvm-template: accept only regular files in template packages [sec:low]` (the commit subject plus the tag the PR already carries; the tag stays unless the kind judge says otherwise).

## Facts

1. Symptom (V). Installing a template package can cut a file of the dom0 user to 512 bytes, or copy a dom0 file into the new template's root volume. `qvm-template install` unpacks the package with tar, which recreates the package's symlinks, and the next steps follow them: `truncate` on `root.img.part.00`, and the reads in `qvm-template-postprocess` (a `root.img` link is imported as the root volume).
2. Security grounds (V, first lines after the symptom). Attacker: whoever produces a template package the user installs. Control: the package's file list and modes. Boundary: `qvm-template` installs packages without running their scripts, so a package isn't meant to read or change dom0 files; with this bug it changes or copies files of the dom0 user who runs `qvm-template`. Precondition: the user installs the package; it is signed by an enabled template repository key, or a local file installed with `--nogpgcheck`. A compromised UpdateVM alone can't, because the signature is checked before extraction. Shown: live on Qubes OS 4.3.2 with local test packages and `--nogpgcheck` (facts 7 and 8). Kind and priority as tagged: `[sec:low]`.
3. Cause (V, one sentence). `extract_rpm()` uses the extracted paths as they are, after tar recreated whatever the payload holds.
4. The change (V). After extraction, `extract_rpm()` refuses the package when anything in it is not a regular file or a directory, and also when a directory in it can't be listed. The refusal uses the function's existing convention (a message on stderr, `False`, which `install()` turns into "Failed to extract <name> template"). Real template packages pass the check (V, one sentence): the newest package of each of the 18 current templates in the r4.3 templates-itl and templates-community repositories (Debian 12 and 13, Fedora 42 to 44, Kicksecure 18, Whonix 18) contains only regular files and directories, and the owner can list every directory (`rpm -qlvp` on their headers, proof folder `logs/real-templates.log`).
5. Why the directory rule (V, only one sentence; a maintainer would ask). tar keeps directory modes from the package, and `os.walk()` skips a directory it can't list, so a template directory with mode 0300 lets the dom0 user reach a symlink inside it that the walk never sees. The first version of this PR (head 1657a8a) missed that case: as the dom0 user it refused the plain symlink packages but still cut the file behind a 0300 directory (fact 8). Root lists such a directory, so the PR's earlier test and run didn't show it.
6. Why this design (F or X; only if a maintainer asks). One walk in the function that creates and first uses the files, no new helper. Not taken: a walk that raises on a listing error (the result would depend on whether the suite runs as root), and checking the header's file modes before extraction (it checks what the header says, not what tar wrote, and about 20 install tests build headers without that tag).
7. Verification, live (V one or two sentences, F the full trace). Qubes OS 4.3.2, python3-qubesadmin 4.3.36 (the newest in r4.3 current and current-testing), as the dom0 user with `qvm-template install --nogpgcheck --skip-start`:

   | Package | 4.3.36 and main | PR head 1657a8a | Revision |
   |---|---|---|---|
   | `root.img.part.00` -> file | file cut to 512 bytes | refused | refused, file unchanged |
   | `root.img` -> file | template created from the file | refused | refused, no qube |
   | the first, in a 0300 template directory | file cut to 512 bytes | file cut to 512 bytes | refused, file unchanged |

   The revision ran from a source tree and as the 4.3.36 packages rebuilt from `release4.3` with this commit cherry-picked and installed with `rpm -U`; both gave the same results. Stock 4.3.36 reinstalled afterwards cut the file again.
8. Regression (V half a sentence, F the trace). Two normal packages, one with a split `root.img` and one with a plain `root.img`, install with stock and with the revision, and the root volume matches the built image.
9. Unit test (V half a sentence, F the output). `test_012_extract_rpm_symlink` runs once per template directory mode (0o755 and 0o300); it fails on `main` and with the change reverted, and passes with it, as `gitlab-runner` (how CI runs it) and as root. With the PR head's code, the 0o300 case fails as `gitlab-runner`. CI's commands pass the same way on `main` and on the revision: package build OK, pylint 10.00/10, `run-tests` 893 and 894 tests with the same two errors on both (`test_300_r4_no_space` needs `sudo mount -t tmpfs`, which the unprivileged container didn't allow; F or X).
10. Backport (V half a sentence). The commit cherry-picks cleanly onto `release4.3`.
11. Limits (V at most one sentence). `qvm-template-postprocess` run directly on a directory (the legacy RPM `%post` path, where dom0's rpm already runs the package's scripts as root) is unchanged. The live runs used local packages with `--nogpgcheck`, not a signed repository package.
12. Proof link (V). PROOF_URL (the README of `proof-for-publish/QubesOS__qubes-core-admin-client__546-r2/`).
13. Folds (F). One fold per run, from `logs/run.log`: the stock and main runs; the PR head runs; the revision runs (tree and RPM, with the RPM swap and the reinstall); the normal packages; and one fold with `logs/unit-arms.log` and the CI summary. Keep commands and output verbatim. Lab host names and lane IDs don't appear in these logs; the scratch path `/root/e2e/RCAC546` does, and can stay as it is or be shown as `/root/e2e/...`.
14. Issue line. None: there is no qubes-issues issue; the PR carries the explanation.
15. Models used line (V, before the disclosure): `Models used: finding by Gemini 4 Carbon and Claude Fable 5.2, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by REVIEW_MODELS, text by <the prose model>.` Sources: RESUBMIT-ATTRIB/attribution.json for the first version (finding Gemini 4 Carbon; verification, patch, review and text Claude Opus 5.5); this lane's attempt-1 transcript for the 0300-directory finding (Claude Fable 5.2, 14 Dec 21:49 UTC); this lane's current session for the revision's code, test, commit message and live and unit runs (Claude Opus 5.5, the writer gate's choice while Fable 5.2 is constrained); the council records for review.
16. Last line: `Written with AI assistance.`

## Leave out (X)

The story of how the gap was found, the earlier attempts of this lane, the earlier head's body and its run of 12 Dec (superseded by fact 7), host and lab names, KSM, the backup test's container limit beyond half a sentence, and anything about the council.
