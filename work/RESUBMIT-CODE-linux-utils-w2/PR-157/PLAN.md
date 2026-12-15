# Plan: QubesOS/qubes-linux-utils#157 (name of a refused symlink), keep or rewrite

## Problem
When the receiving qube refuses a symbolic link (for example an absolute link in a dom0 `qvm-copy-to-vm` of a home
directory), the sender's error names the link's target instead of the link, so it points at a file that copied fine.
Reported by unman in QubesOS/qubes-issues#10936 ("fails with incorrect error"); refusing such a link is intended.

## Current PR head (3f04e1ca, 1 commit on main 3272160, 1 file, +1/-1)
In `process_one_file_link()` (qrexec-lib/unpack.c:318) the refused-link branch calls `do_exit(-rc, untrusted_content)`
(the link's target); the commit changes it to `do_exit(-rc, untrusted_name)`. No `Co-authored-by` trailer, author
faycalbaklouti noreply, commit body 8 lines with the reported message quoted. No review or comment on the PR yet.

## Owner note (C1.2)
1. Owner: `process_one_file_link()` decides the error and the name it reports; `do_exit()` passes the name to
   `send_status_and_crc()`, and the sender's `wait_for_result()` (pack.c) prints it as the link's location
   ("Cannot verify that link at ...").
2. Existing helper: `do_exit(code, name)` already; no new code needed.
3. Siblings: every other `do_exit()` in `process_one_file_link()` and in `process_one_file_reg()` passes `untrusted_name`.
4. Places changed: that one argument.

## Options
A. Keep the commit as is.
   + One argument, matches every sibling call, nothing else changes (what the receiver accepts or refuses is the same;
   both strings come from the sender, which sanitizes the returned name before printing it).
B. Change the sender's message in pack.c to print both the link and its target.
   - The sender doesn't know which link failed without the receiver's answer; more code in a second component; not asked.
C. Add a unit test for the refused-link error name.
   - The repository has no unit fixture for unpack.c's error paths (`make check` runs only validator-test for
   libqubes-pure); a test would need a new harness for one argument (C3.2, C4.3). The end-to-end before/after already
   exists in the proof (dom0 `qvm-copy-to-vm`, stock and patched receiver, same exit status 67).

## Maintainers' preference (evidence)
- Guide section 7: smallest change, one way of doing a thing (#150); guide section 6: one-sentence PRs are normal (#141).
- The issue is user-reported (unman), so it passes marmarek's qubes-devel steer (msg06016).

## Choice
A: keep commit 3f04e1ca unchanged; round 2 is a patch round on its diff and message, then the shape round on tree cd1730110f24dfa5f99a86127268b8d899b9b833. Decided in round-1-RESPONSES.md.
