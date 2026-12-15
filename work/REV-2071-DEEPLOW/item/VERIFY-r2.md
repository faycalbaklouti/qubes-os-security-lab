# Verification so far (REV-2071-DEEPLOW, revision 803bf058, tree 173b4564)

All in a quay.io/fedora/fedora:41 container with the repository's own commands (CI's lint and local-tests jobs):
- make lint: ruff format (80 files already formatted), ruff check (All checks passed), mypy (no issues in 72 source files), shellcheck, zizmor, semgrep (0 findings): exit 0.
- make test-local: 293 passed, 238 skipped (dom0-only tests), exit 0.

Three arms of tests/test_submission_key.py (pytest -v):
| tree | test_exports_to_usb_path_with_space | test_refuses_unprintable_usb_path[non-ascii] | [control-character] |
|---|---|---|---|
| revision 803bf058 | PASSED | PASSED | PASSED |
| revision with files/securedrop-submission-key.py reverted to b7f8edbd | FAILED (SubmissionKeyException "export cancelled": path refused) | FAILED (DID NOT RAISE: "CL" accepted) | FAILED (input() called: re-prompt) |
| current main c114b659 (same script blob 6237325b) + new tests | FAILED | FAILED | FAILED |
| old head 9f77268 script + new tests (comparison) | PASSED | FAILED | FAILED |
The three existing tests pass in every arm.

RPMs built with scripts/build-rpm.sh (rpmlint 0 errors, 0 warnings); /usr/bin/securedrop-submission-key sha256 in the RPM payload: base c41718c7..., old head 2e9ea125... (both equal to the hashes the 12 Dec live proof recorded), revision db9cf6dc... (the same file as in tree 173b4564).

Live run on bare-metal Qubes OS 4.3.2 (installed RPMs, real vault qubes.SelectDirectory dialog, loop drives): waiting for the host's package and display locks, which another lane holds; its result goes into the next round.
