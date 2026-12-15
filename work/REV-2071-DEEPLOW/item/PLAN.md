# PLAN: revision of freedomofpress/securedrop-workstation#2071 for deeplow's review

Problem. deeplow (maintainer) asked on our PR to drop the UTF-8 decoding of the folder path that vault's qubes.SelectDirectory returns: it is too wide in scope, they will document ASCII-only drive names instead, and #2025 will move such parsing out of dom0. He asked to keep the check of the /media/ prefix before shlex.quote(), and to "fail on errors" following his sketch (strict ASCII decode, then refuse anything outside printable ASCII, both raising SubmissionKeyException).

## Code: where and how (all in copy_pub_key_to_usb(), the only dom0 code that reads this path)

A. His sketch as written, inside the while loop right after qubes.SelectDirectory returns: `stdout.decode("ascii").removesuffix("\n")` in try/except UnicodeDecodeError raising SubmissionKeyException("selected folder path is not ASCII"), then `any(not 0x20 <= ord(c) <= 0x7E ...)` raising SubmissionKeyException("selected folder path has control characters"), with his comment. Then the existing quote and startswith lines unchanged. A bad path ends the export with "Error: ..." (main() prints the exception).
B. Same checks, but print the message and offer "Pick another folder?" like the non-USB case. Friendlier, but he wrote "fail on errors" and `raise`.
C. Shorter checks (`str.isprintable()` after the ASCII decode). Equivalent on ASCII input, but departs from his sketch for no gain.
Choice: A. Evidence: his comment 4935089453 (the sketch and "fail on errors"); C6.3, implement the maintainer's design.
Left as is: the PR's comment on quoting, the startswith on the unquoted path, and the "USB drive unmounted" message (in the reviewed PR, not questioned). No change to callers, tails_import or docs (nathandyer has the docs).

## Tests (tests/test_submission_key.py, run by CI's local-tests job outside dom0)

T0. No test, as now. He didn't ask for one.
T1. Two small tests calling copy_pub_key_to_usb() with a mocked vault qube whose run_service_for_stdio returns the picked path, the script loaded with conftest's load_non_standard_module, and copy_file_to_qube and the qvm-run unmount call mocked: (1) "/run/media/user/USB DISK" reaches copy_file_to_qube as target_path "'/run/media/user/USB DISK'/SecureDrop.asc" (fails on the base, which refuses it); (2) parametrized: "/run/media/user/CLÉ" (UTF-8 bytes) raises "not ASCII" and "/run/media/user/USB\x1b[2J" raises "control characters", nothing copied (both fail on the base and on the current head). About 30 lines.
T2. The same through run_main("export", "--target", "usb"), with Qubes(), usb_autoattach_paused() and input() patched as well. More mocking for the same coverage.
Choice: T1. Evidence: the script's tests live in this file and deeplow reorganized them (a4d234f, 6aa2d8a, ed51c46, 6344a46); his #2025 body says "Tests are needed"; both earlier reviews of this PR flagged that it had no test. Existing fixtures stay untouched.

## Commit

One commit, amended and force-pushed once (the PR has one commit; the repository merges with merge commits). Author faycalbaklouti noreply, no Signed-off-by (the repository uses none; never a pseudonym). Subject kept as is, "copy_pub_key_to_usb: check /media/ before shlex.quote", so the PR title stays (option: a new subject in the repository's plain style plus a title edit; rejected as churn the review didn't ask for). Body rewritten from the final diff: the space bug and the fix, the strict ASCII check and why (non-ASCII characters were dropped, so the key could go to another folder), the unmount message, "Fixes #2070". The old body's "preserves sudo" and "passes ruff and unit tests" claims go.

## PR body and reply

The body has to change (it describes the UTF-8 decoding, and it was first written by a Gemini model). Regenerate it from the final diff under the 15 Dec rule: a few plain sentences for the package maintainer (what breaks, the fix, the ASCII rule that follows the review), then the testing in a bold collapsed "Testing and verification" spoiler and the raw runs in plain folds, then the template's checklist, the Models used line and "Written with AI assistance." last. Keep the template's "Fixes #2070" first line and checklist, since the maintainers keep them.
Reply, inline in his thread (in_reply_to 4935089453), one or two sentences: what changed (ASCII decode with his two errors, UTF-8 gone, quote/startswith kept, tests added), then "Written with AI assistance (...)". No thanks-for-the-review opener, no restating his comment. Posting order: the revision and body first, then the reply.

## Proof

Like the original proof: bare-metal Qubes OS 4.3.2 (same boot as the original run), under /root/e2e/LOCK and LOCK.display, RPMs built from base b7f8edbd, old head 9f77268 and the new head, installed in dom0 in turn; a throwaway `vault` AppVM (the script needs that name) on fedora-44-xfce with loop-mounted drives "USB DISK", "CLÉ" and "USBDISK" and a folder with an escape character; the real zenity dialog driven with xdotool; full-screen screenshots of dom0's :0. Then remove the packages, the qube and the generated key, rpm -V clean. Plus CI's lint and tests in a Fedora 41 container, and the three arms of the new tests (base, old head, new head).

## Decision (after council round 1, see round-1/RESPONSES.md)

A + T1, with input() patched in the fixture and an assertion that a refused path doesn't re-prompt. Arms: revision, revision with the production file reverted, current main, and the old head as a comparison. Commit subject and PR title kept. Reply in_reply_to 4934868978 (root of the thread; GitHub doesn't accept replies to replies). Documentation box unchecked with a note. Live run on perf3bm (perf2bm's locks are held by another lane), with the Documents regression check and the must-keep-working list in RESPONSES.md.
