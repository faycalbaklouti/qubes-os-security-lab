# QubesOS/qubes-builderv2#272: decision

Decision: **rewrite**. The check stays in `update-rpmbuildinfo` and still runs before signing, but it reads the names the script already extracts (one parse of the section), refuses only `..` and names containing `/`, and no longer requires the listed files to exist. One test goes into `tests/test_scripts.py`.

Written by Claude Opus 5.5 (lane RESUBMIT-CODE-builderv2-w2, 15 Dec 2026; the writer gate chose Opus 5.5 while Fable 5.2 access is constrained, user 15 Dec).

## State of the PR, read 15 Dec 13:40 UTC

- Title `sign_rpm: validate filenames in update-rpmbuildinfo [bug:low]`, open, one commit `5577325734ef9b618207d218a3224f7bf8f7345b` on `main` `12fc331b832e7384ceeba902a2af6978464857cc`; `main` has not moved since 1 Dec (`git ls-remote`, 13:40 UTC).
- No review and no comment by a person, only Codecov. Nobody asked for a change, so no reply goes with the revision.
- qubes-issues#11390 (ours): `C: builder`, `P: minor`, `needs diagnosis`, `pr submitted`, `affects-4.3`; no comments.
- Diff against `main`: `1 file changed, 16 insertions(+)`.

## Owner note (C1.2)

1. Owner: `update-rpmbuildinfo` (`qubesbuilder/plugins/sign_rpm/scripts/update-rpmbuildinfo`), the only code that turns names from the buildinfo into paths on the signing host (`"$dir/$name"`). The plugin (`sign_rpm/__init__.py`) only passes the file name.
2. Existing pieces: the script's own section extraction (`sed -n '/^Checksums-Sha256:/,/^[^ ]/{ /^ /p}'`) and its error style (`echo "ERROR: ..."; exit 1`, lines 21-32). `is_filename_valid()` in `common.py` is Python and would need a second parser of the section.
3. Siblings: `rpmbuildinfo` (writes the section inside the executor), `sign-rpm` (signs paths the plugin builds from validated names), copy-out (qfile-unpacker refuses escaping symlinks for the qubes executor).
4. Places this patch changes: `update-rpmbuildinfo` (one check, the loop's input) and one test in `tests/test_scripts.py`.

Duplication count (C3.7): the section's `sed` expression appears once on `main` and once on the revision (the PR head had it twice). `while read` loops: 1 on `main`, 2 on the revision; the second is needed because a check inside the hashing loop can't stop the script (that loop runs in a pipe to gpg), and it reads the extracted names with the hashing loop's own splitting.

## Why the PR head can't stay

1. It breaks signing of real builds (C3.3). Its `[ -L ] || [ ! -f ]` check makes a listed but missing package fatal. `rpmbuildinfo` lists every RPM mock built, but copy-out takes only the names the source stage predicted, so official builds do list missing packages: 25 of 1,740 published R4.3 buildinfo files (16 builds of anaconda, dummy-psu, libvirt-python, libwnck3, xorg-x11-server) sign fewer entries than they list. Reproduced with dummy-psu 1.0.1-4 for host-fc41: `main` signs (rc=0), the PR head fails the sign stage (rc=1, `'dummy-psu-debugsource-1.0.1-4.fc41.x86_64.rpm' is not a regular file`).
2. A second parse of the same section (C3.7): its loop runs its own `sed` over the file instead of the names the hashing loop reads.
3. Checks beyond the bug (C3.3): dotfiles and symlinks. A dotfile in the build directory can't reach outside it, and symlinks are copy-out's job (see the #274 revision's owner note).
4. No test (guide: "A behaviour change comes with a test that exercises the real path").

## What the revision does

- Extract the section once, refuse the buildinfo if any name is `..` or contains `/` (read with the hashing loop's own splitting), and feed the hashing loop from the same text, only when it isn't empty. Normal, empty, re-sign, missing-file, `.` and empty-name input sign exactly what `main` signs (byte-identical signed text under dash and bash); `../outside`, `..`, an absolute path and a tab-separated `..` give rc=1 and nothing signed.
- One test in the existing `tests/test_scripts.py` (CI's `pytest` job), with the existing `home_directory` fixture and the CI key: a buildinfo listing a present and a missing package signs, verifies and carries the present file's digest, size and name; ones listing `../outside` or `..` make the script fail and stay unchanged.
- `git diff --shortstat 12fc331`: PR head `1 file changed, 16 insertions(+)`; revision `2 files changed, 47 insertions(+), 1 deletion(-)` (commit `76864cc2`, tree `02489d35`): the script is +9 -1 against the PR head's +16, the rest is the new test (38 lines). No maintainer asked about size; the non-test code shrinks.

## Title and tag

Title and commit subject stay (`sign_rpm: validate filenames in update-rpmbuildinfo`); `sign_rpm:` follows the repository's plugin-name prefixes (`publish_rpm:`, `publish_deb:`, `source_deb:`). The tag stays `[bug:low]` (kind sweep of 14 Dec and its cross-family check). The PR text is written again by the prose step from `FACTS.md`.

## Out of scope

The shorter signed lists on `main` are a separate bug: `TRACKER-NOTES.md`.

Design options and the council's answers: `PLAN.md`, `RESPONSES-round-*.md`.
