# Plan: QubesOS/qubes-builderv2#272 revision (update-rpmbuildinfo)

Author: Claude Opus 5.5 (writer gate: Fable 5.2 access constrained, user 15 Dec). Base `12fc331` (main, unchanged since 1 Dec).

## Problem

`update-rpmbuildinfo` runs on the signing host and hashes each file named in the buildinfo's `Checksums-Sha256` section as `$dir/$name`. The buildinfo is written inside the build executor, so a name like `../../home/user/secret` gets the hash and size of any readable host file signed into `Signed-Checksums-Sha256` (qubes-issues#11390, P: minor).

## Constraints found while reading

1. The hashing loop runs in a subshell piped into `gpg --clearsign`, so any error in it is hidden: the script signs what it got and exits 0. An `exit 1` inside the loop fails nothing.
2. Official builds rely on that today without knowing it. The buildinfo lists every RPM mock built (`rpmbuildinfo`: `find %{_rpmdir}`), but copy-out takes only the names the source stage predicted. 25 of 1,740 published R4.3 buildinfo files on yum.qubes-os.org (host fc41, vm fc42/fc43, current and current-testing) have a shorter `Signed-Checksums-Sha256` than `Checksums-Sha256` (anaconda, dummy-psu, libvirt-python, xorg-x11-server, libwnck3): the loop hit a listed file that wasn't there and stopped.
3. dash (Debian's `/bin/sh`) rejects `set -o pipefail`.
4. Symlinks: `qfile-unpacker` already refuses escaping symlinks on copy-out for the qubes executor, and the container executor is no boundary (`privileged=True`); the #274 revision leaves containers alone for that reason.

## Options

A. Keep the PR head: a second loop before signing that re-parses the section and rejects empty names, leading dots, `/`, symlinks and non-regular files.
   - Duplicates the section parse; checks beyond the bug (dotfiles, symlinks); and its "not a regular file" check turns constraint 2 into a hard error, so signing would fail for the 25 builds above.
B. One loop: switch to `#!/bin/bash`, add `set -o pipefail` (as sibling `sign-rpm` does) and a `case */*` check inside the loop.
   - Smallest-looking, but pipefail also makes a missing listed file fatal: same breakage as A.
C. Parse the section once into a variable, reject the whole buildinfo before signing if any entry contains `/`, and feed the loop from that variable. Plain `sh`, loop body untouched.
   - +6/-1 lines. A name without `/` can only be an entry of `$dir` or `..` (a directory, which `sha256sum` can't read). Missing files keep main's behaviour. Only difference for valid input: none (an empty section, which `rpmbuildinfo` never writes, would add one junk line).
D. Same check as C, but as a separate `sed ... | grep -q /` before the pipeline, loop input unchanged.
   - +6 lines, no change to the loop at all; the same `sed` expression twice, checked text and hashed text read separately.
E. Validate in the Python plugin with `is_filename_valid()` before calling the script.
   - Reuses the helper, but needs a second parser of the section in Python and splits the check from the code that builds the paths.

## Maintainers' preference (evidence)

- Don't break existing builds or behaviour: "Requiring a change to the existing `baseurl` values is not an option I'm afraid" (marmarek, PR #136); #173, #216, #242 in the guide. This rules out A and B.
- Reuse, don't add parallel checks next to existing ones (guide section 8); one place per idea (code skill C3.7, our #999).
- Shell idiom of this file: `echo "ERROR: ..."` on stdout then `exit 1` (lines 21-32).

## Recommendation

C: smallest change that fixes the symptom, fails closed before anything is signed, checks exactly the text it then hashes, no second parse, no shebang change. D is the fallback if critics find the variable change riskier than the duplicate `sed`.

Test: one test in `tests/test_scripts.py` (in CI's `pytest` job), using the existing `home_directory` fixture and its test keyring: a valid buildinfo signs and verifies with `gpg --verify`, and the same buildinfo with a `../outside` entry makes the script fail and stays unchanged. Three arms recorded.

Out of scope, tracker note only: the truncated signed lists of constraint 2 (a separate bug on main, non-security).

Commit: keep the subject `sign_rpm: validate filenames in update-rpmbuildinfo` (title unchanged), body rewritten, `Fixes QubesOS/qubes-issues#11390`. Tag stays `[bug:low]`.

## Choice (after round 1)

Option C, with the loop fed only when the section isn't empty (`[ -z "$files" ] || printf '%s\n' "$files"`), so empty, normal, missing-file and re-sign input sign exactly what main signs. The test also checks the signed digest, size and name. Commit `28019da4`, tree `9079e175`: script +7 -1, test +35. Facts behind it: 25 of 1,740 published R4.3 buildinfo files (16 distinct builds of anaconda, dummy-psu, libvirt-python, libwnck3, xorg-x11-server) have fewer signed than listed entries; our dummy-psu 1.0.1-4 build lists `dummy-psu-debugsource`, which copy-out skipped, and main signs 2 of its 6 entries (rc=0) while the PR head fails the sign stage (rc=1). Answers to every round-1 point: `RESPONSES-round-1.md`.

## Choice (after round 2)

Still option C, with the check widened to what qubes-issues#11390 asks: a loop over the extracted names with the hashing loop's own splitting refuses `..` and names containing `/` before signing (Gemini 4 Neon showed that `..` slipped through and got signed). `.` and empty names stay as on `main`: they name the build directory itself. The test now also covers `..` and a missing listed package. Commit `76864cc2`, tree `02489d35`: script +9 -1, test +38. Answers: `RESPONSES-round-2.md`.
