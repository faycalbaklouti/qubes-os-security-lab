# Context for the prose round (PR #2071 body)

- Facts: FACTS.md (below). The title is unchanged; title.txt is given so the final title is part of a round.
- "## Test plan" and "## Checklist", their HTML comments and "This change accounts for:" are the repository's own PR template (.github/PULL_REQUEST_TEMPLATE.md). Its maintainers keep them in merged PRs (#2072, #2052, #2057), so they stay.
- The last line ("Written with AI assistance: ...") is the required disclosure sentence, one sentence by rule.
- PROOF_URL is replaced by the publisher with the permalink of the new proof page (two commits, same tree, per-commit lint and test logs). The live run page link is the published proof of 15 Dec on the same tree.
- The PR is open after deeplow's review; our reply to that review is already posted, so the body does not answer the review.

# Facts for freedomofpress/securedrop-workstation#2071 (title unchanged: "Accept USB paths with spaces in submission key export [bug:low]")

Kind: bug:low. No security claim.

## Symptom (visible)
- `securedrop-submission-key export --target usb` refuses a folder on a USB drive whose label has a space, such as "USB DISK": it says "Selected folder is not on a USB drive: '/run/media/user/USB DISK'" and asks for another folder. Users with such a label can't export the public key to USB.
- After a successful export and unmount it prints "Failed to unmount drive" although the drive was unmounted.
- Issue #2070 reports both (its title: "rejects USB drive labels containing spaces and logs unmount error on success").

## Cause (visible)
- The /media/ or /run/media/ prefix check ran on the shlex.quote() output. Quoting a path with a space adds a leading quote, so the prefix no longer matches.
- The success branch printed the failure message.

## The change (visible)
- Check the prefix on the unquoted path; the shell commands still get the quoted path.
- Decode the path from vault's folder dialog as strict ASCII and refuse anything outside printable ASCII, with two errors: "selected folder path is not ASCII" and "selected folder path has control characters". This is the code deeplow suggested in review. Before, decoding ignored errors, so a non-ASCII name was shortened: "/run/media/user/CLÉ" became "/run/media/user/CL", the key went to a folder in vault that isn't on the drive, and the export reported success. A control character such as an escape sequence in a folder name was printed raw into the dom0 terminal (it turned the terminal red in the test).
- Print "USB drive unmounted" after a successful unmount.
- Two commits: the fix (Fixes #2070), then the tests in tests/test_submission_key.py (a fixture that loads the script with the copy and unmount mocked; one test for the space; one parametrized test for a non-ASCII path and an escape sequence). The tests fail without the fix, so they come after it.

## Limits (visible, one clause, it matters for merging)
- The whole selected folder path must now be printable ASCII. deeplow said documentation would cover ASCII-only drive names (CC nathandyer), so the documentation box stays unticked.

## Verification (Testing and verification fold only, never visible prose)
- Where: bare-metal Qubes OS 4.3.2. Both dom0 RPMs built with scripts/build-rpm.sh from main at b7f8edbd553f and from this branch, installed with rpm --nodeps (the host lacks the SecureDrop keyring and grub2-xen-pvh). The installed securedrop-submission-key of this branch has sha256 1879d27e5bca..., the file in this branch.
- How: export --target usb in a dom0 terminal, folder picked in vault's folder dialog. Drives were loop images in vault mounted with udisksctl, not USB drives passed through from sys-usb. Export to sd-admin wasn't run.
- Before and after (decisive):
  | Folder picked in vault | main (b7f8edbd553f) | this branch |
  | /run/media/user/USB DISK | Refused as not on a USB drive | Exported, "USB drive unmounted" |
  | /run/media/user/CLÉ | "Public key successfully exported", key written to /run/media/user/CL in vault | "Error: selected folder path is not ASCII", nothing written |
  | /run/media/user/EXTDISK/a<ESC>[1;31mRED | Refused, the name turned the dom0 terminal red | "Error: selected folder path has control characters", nothing written |
- Normal use: USBDISK still exports and unmounts (and now prints "USB drive unmounted" instead of "Failed to unmount drive"); /home/user/Documents is still refused with the re-prompt. Every exported SecureDrop.asc matched the dom0 public key.
- What a reviewer can run (test plan): in dom0, run `securedrop-submission-key export --target usb`, attach a drive labeled "USB DISK" to vault and pick it; expected: the export succeeds and prints "USB drive unmounted". Pick a folder whose path has a non-ASCII character; expected: "Error: selected folder path is not ASCII" and nothing written.
- Unit: the new tests fail on the base, pass with the fix and fail again when the script is reverted to main. make lint and make test-local pass in a Fedora 41 container on each of the two commits (test-local on the final tree: 293 passed, 238 skipped).
- The live run was on the same tree as this branch (only the commit layout changed since: tests moved into their own commit).
- Two links: the page for this branch's two commits and their per-commit lint and test logs is PROOF_URL; the live run's page with full logs, typescripts, scripts and full-screen captures is https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/freedomofpress__securedrop-workstation__2071-revision/README.md

## Decisive verbatim lines for the folds (from the proof page; quote only these)
Before (main):
```
# /run/media/user/USB DISK
Selected folder is not on a USB drive: '/run/media/user/USB DISK'
Pick another folder? [Y/n] n
Error: export cancelled
# /run/media/user/CLÉ
Public key successfully exported to USB device
04cb2d51eb7eefd4cfea8044ecba84b8545b98ea3b291c9f6ec08fba569961d5  /run/media/user/CL/SecureDrop.asc
# /run/media/user/USBDISK
Public key successfully exported to USB device
Failed to unmount drive
```
After (this branch):
```
# /run/media/user/USB DISK
Public key successfully exported to USB device
USB drive unmounted
04cb2d51eb7eefd4cfea8044ecba84b8545b98ea3b291c9f6ec08fba569961d5  /run/media/user/USB DISK/SecureDrop.asc
# /run/media/user/CLÉ
Error: selected folder path is not ASCII
# /run/media/user/EXTDISK/a<ESC>[1;31mRED
Error: selected folder path has control characters
```
Regression (this branch, normal use):
```
dom0$ securedrop-submission-key export --target usb
# /run/media/user/USBDISK
Public key successfully exported to USB device
USB drive unmounted
04cb2d51eb7eefd4cfea8044ecba84b8545b98ea3b291c9f6ec08fba569961d5  /run/media/user/USBDISK/SecureDrop.asc
# /home/user/Documents
Selected folder is not on a USB drive: /home/user/Documents
Pick another folder? [Y/n] n
Error: export cancelled
```
Each before and after excerpt above comes from `securedrop-submission-key export --target usb` run in a dom0 terminal; show that command at the top of each live fold.

Unit tests, this branch and then with the script from main:
```
$ python3 -m pytest -v --tb=short tests/test_submission_key.py
============================== 6 passed in 4.84s ===============================
$ git show b7f8edbd553f:files/securedrop-submission-key.py > files/securedrop-submission-key.py
$ python3 -m pytest -v --tb=short tests/test_submission_key.py
FAILED tests/test_submission_key.py::test_exports_to_usb_path_with_space - se...
FAILED tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[non-ascii]
FAILED tests/test_submission_key.py::test_refuses_usb_path_outside_printable_ascii[control-character]
========================= 3 failed, 3 passed in 3.25s ==========================
```

## Template (repository convention, keep)
- The repository's PR template: "Fixes #", "## Test plan", "## Checklist" with two boxes ("any necessary RPM packaging updates (e.g., added/removed files, see `rpm-build/SPECS/securedrop-workstation-dom0-config.spec`)" ticked: no files added or removed; "any required documentation" unticked, with the ASCII note). Its maintainers keep "## Test plan" and "## Checklist" in their merged PRs.
- Put the bold "Testing and verification" spoiler and the decisive-line folds under "## Test plan".
- "Fixes #2070" goes on its own line after the checklist; the AI disclosure sentence is added by the lane after it, not by the writer.

## References
- Issue: #2070. Review: deeplow's comments on this PR (decoding sketch, keep the quote fix). Related: #2025 (deeplow's draft that moves this parsing out of dom0).
