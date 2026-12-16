# Plan: QubesOS/qubes-builderv2#272 revision (update-rpmbuildinfo)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-builderv2, 16 Dec 2026; Fable 5.2 access is constrained, so Opus 5.5 writes). Base `main` `12fc331`. Upstream `main` is now `da52b9d`, whose only change is `example-configs/qubes-os-main.yml`, so the base stays. PR head `5577325`: one commit, `1 file changed, 16 insertions(+)`, no test. No review, only the Codecov bot. Fixes qubes-issues#11390 (ours, `P: minor`).

## Problem

`update-rpmbuildinfo` runs on the signing host and hashes each name listed in the buildinfo's `Checksums-Sha256` section as `$dir/$name`. The build executor writes that list, so a name like `../../home/user/secret` gets the SHA-256 and size of a host file signed with the repository key.

The PR head refuses those names, but it also refuses dotfiles, symlinks and listed files that don't exist. The last check fails the sign stage of real builds. dummy-psu 1.0.1-4 for host-fc41 lists `dummy-psu-debugsource`, which copy-out skipped: `main` signs it with rc=0, the PR head fails with rc=1. On yum.qubes-os.org, 25 of 1,740 R4.3 buildinfo files list a package that wasn't signed.

## Options

A. Keep the PR head and add a test commit. This keeps breaking the sign stage of those builds, parses the section a second time and checks more than the bug.
B. The rework of 15 Dec (commit `76864cc2`, tree `02489d35`, never pushed): `2 files changed, 47 insertions(+), 1 deletion(-)`, script +9 -1 and test +38.
   - Extract the section once into a variable.
   - Before the hashing loop, refuse `..` and any name containing `/`. The check can't go inside the loop: the loop sits in a pipe to gpg, so an error there doesn't stop the script.
   - Feed the hashing loop from the variable when it isn't empty. Listed files may be missing, as on `main`.
   - One test in `tests/test_scripts.py` with the `home_directory` fixture and the test keyring.
   - Split: the fix commit, then the test commit (the test fails on `main`).
C. As B, but check with a second `sed` of the same section and leave the loop's input as it is: +8 lines and no guard, but the section is parsed twice (C3.7).
D. Check in Python with `is_filename_valid()` before the plugin calls the script. That means a second parser of the buildinfo in another language, away from the code that builds the paths.

## Maintainers' preference (evidence)

- Existing builds must keep working: "Requiring a change to the existing `baseurl` values is not an option I'm afraid" (marmarek, https://github.com/QubesOS/qubes-builderv2/pull/136). See also #216 and #242 in the guide. This rules out A.
- No second place doing the same job (code skill C3.7, marmarek on the duplication in our qubes-core-admin#999). This favours B over C and D.
- The file's own error idiom is `echo "ERROR: ..."`, then `exit 1`.
- Tests go in their own commit (user rule, 15 Dec). The repository uses `tests:` commits for this (guide section 5).

## Recommendation

B, split into two commits: first the fix, then the test. The final tree stays `02489d35`, so its proof holds:
- `qb package sign` on `main`, the PR head, the revision, and the revision with the script reverted, for three cases: a `../` name, `..`, and dummy-psu as built;
- normal sign, re-sign and publish, checked with `rpmkeys --checksig`;
- three arms of the test;
- CI's pytest targets and lint.

The title and tag stay: `sign_rpm: validate filenames in update-rpmbuildinfo [bug:low]`.

## Choice (after council round 1)

B, split into two commits, first the fix, then the test. The round-1 critic (GPT 6.3 Astra) chose B too. Its one blocking point asked for checks on current upstream, on the fix-only commit and on the tested tree; they are done and recorded in `round-1/RESPONSES.md`, with no code change.
