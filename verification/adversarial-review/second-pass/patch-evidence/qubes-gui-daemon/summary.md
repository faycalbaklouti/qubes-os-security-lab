# qubes-gui-daemon: hardening series repaired and split

- Repo: `/srv/qubes-lab/repos/qubes-gui-daemon`, branch `fix/security-hardening`, base `origin/main` 9d1dc96 (fetched 2026-11-30, no newer upstream commit).
- Old branch head: 8d1ecfd, one commit that bundled F1-F8 across 13 files. New head: 31e3cb1, 15 commits, one behaviour each.
- Patch: `qubes-gui-daemon.patch` (`git format-patch --stdout origin/main..fix/security-hardening`, sha256 6d6a75a21606ad3f1a7f1ac75a69772b993e8432025a685e5a9d9d7b68ea5511). 4.3 backport: `qubes-gui-daemon-v4.3.patch` (sha256 bbd768b746bd851b07af2a07c835f9ff168fc96fa8d973fcdf554d1cf89cfb6e).
- Toolchain on the lab host: gcc 13.3.0, Python 3.12.3, pytest 7.4.4. C tests are built with `-g -O1 -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all` (LeakSanitizer on).
- How to read Before/After: "After" is the commit as committed. "Before" is the same tree with that commit's production files taken from its parent, so the commit's own new tests run against the code before the change. Runners: `logs/tools/suite.sh`, `logs/tools/evidence.sh`.

## The clipboard compare (review k5-fable-b: NEEDS-FIX)

The check that throws away a stale copy reply, or a stale paste, compares 32-bit X times, which wrap every 49.7 days. The bundle's new compare treated a last clipboard use older than 2^31 ms (24.9 days) as newer, so every copy and paste was silently dropped. HEAD's compare has the mirror problem: after a wrap, a use 24.9 to 49.7 days old blocks every copy (review case K16).

Now each save of the clipboard metadata also records the `CLOCK_MONOTONIC` second it was saved at (new key `monotonic_save_time`). An operation saved more than 12 days ago counts as older than the keypress being handled. Otherwise the two X times are less than 2^31 ms apart, and the wrap-aware 32-bit compare is exact. Metadata written by an older qubes-guid, without the new key, is compared exactly as HEAD did. The JSON readers (qui-clipboard, the core-admin tests) and the parser in older qubes-guid ignore the extra key.

The new long-gap tests pass on this series. On the old bundle 8d1ecfd they fail, which is the regression the review reported (`logs/02-request-lifetime-old-bundle-8d1ecfd.log`).

## Results

| Change | Test | Before | After | Log file |
|---|---|---|---|---|
| c2e798a free clipboard replies discarded as stale (F1, leak) | discarded clipboard replies are freed | FAIL: 100000 bytes live heap growth after 100 replies; LSan "100000 byte(s) leaked in 100 allocation(s)" | PASS (0 bytes) | logs/01-leak-before.log / -after.log |
| 96bbdca bound the lifetime of a clipboard copy request (F2, repaired) | every reply ends its request | FAIL: request still pending after an empty reply | PASS | logs/02-request-lifetime-before.log / -after.log |
| same | empty stale reply keeps newer clipboard | FAIL: newer copy wiped, truncate done without the lock | PASS | same |
| same | oversized stale reply keeps newer clipboard | FAIL | PASS | same |
| same | oversized stale image keeps newer clipboard | FAIL | PASS | same |
| same | reply after paste is discarded | FAIL: a late reply refilled the clipboard after a paste | PASS | same |
| same | image reply after paste is discarded | FAIL | PASS | same |
| same | expired request is discarded | FAIL: reply one hour late stored | PASS | same |
| same | reply across X time wrap is discarded | FAIL: stale reply replaced the newer copy | PASS | same |
| same | copy after a gap over 2^31 ms across the X time wrap is stored | FAIL: copy dropped after a 46.6-day gap | PASS | same |
| same | paste after a gap over 2^31 ms across the X time wrap is delivered | FAIL: paste dropped | PASS | same |
| same | copy after a gap over 2^31 ms is stored | PASS (guard). FAIL on old bundle 8d1ecfd | PASS | same + logs/02-request-lifetime-old-bundle-8d1ecfd.log |
| same | paste after a gap over 2^31 ms is delivered | PASS (guard). FAIL on 8d1ecfd | PASS | same |
| same | metadata from an older qubes-guid is compared as before | PASS (guard). FAIL on 8d1ecfd | PASS | same |
| same | reply within timeout is accepted | PASS (control) | PASS | same |
| 5fa7336 accept dots in the clipboard metadata qube name (F5) | metadata round trip with a dotted qube name | FAIL: metadata for "a.b-c_d" does not load | PASS | logs/03-dotted-qube-name-before.log / -after.log |
| same | stale reply loses to a copy from a dotted qube name | FAIL: stale reply replaced the newer copy from "my.qube" | PASS | same |
| dc72c00 close the clipboard metadata file on parse errors (F5) | corrupt metadata does not leak file descriptors | FAIL: descriptor count grows | PASS | logs/04-metadata-fd-leak-before.log / -after.log |
| 8812a28 allocate a long per element of a -p NAME=c:... value (F6) | -p NAME=c:... cardinal property parse | FAIL: UBSan "store ... with insufficient space for an object of type 'long int'" | PASS | logs/05-cardinal-property-before.log / -after.log |
| 08fb70a test y + h for a window above the screen (F8) | window above the screen is off-screen | FAIL: returned 1, window moved to 100,2 | PASS: returned 0, stays at 100,-500 | logs/06-window-above-screen-before.log / -after.log |
| d51c657 stop on a failed _NET_WM_STATE read at any log level (F8) | failed _NET_WM_STATE read sends nothing at log level 0 | FAIL: one MSG_WINDOW_FLAGS (0x91) sent, fullscreen flag cleared | PASS: nothing sent | logs/07-wm-state-read-failure-before.log / -after.log |
| 11c3036 delete WM_TRANSIENT_FOR on the referencing window (F8) | WM_TRANSIENT_FOR is deleted on the referencing window | FAIL: deleted on 0x100, the destroyed window | PASS: deleted on 0x200 | logs/08-transient-for-before.log / -after.log |
| 967f155 skip zero-length double buffer appends (F3) | flush with write_data(NULL, 0) while the vchan is full | FAIL: UBSan "null pointer passed as argument 2" (double-buffer.c:82) | PASS | logs/09-double-buffer-zero-length-before.log / -after.log |
| 44728aa let the double buffer hold the largest clipboard image (F3) | image paste over 10 MB is sent | FAIL: daemon exits ("double_buffer_append: req_size=14745600") | PASS | logs/10-double-buffer-image-size-before.log / -after.log |
| same | largest image paste is queued while the qube does not read | FAIL: daemon exits at the 9991808-byte paste | PASS: 9991828 to 67108884 bytes queued and sent | same |
| 557f386 reject icons that do not fit in one X request (F4) | test_001_icon_exceeding_request_length_rejected | FAIL: no ValueError | PASS | logs/11-icon-receiver-before.log / -after.log |
| same | test_000_largest_icon_fitting_one_request | PASS (control) | PASS | same |
| same | live run on a real X server (Xvfb 21.1.12 via xcffib, not a committed test) | qube A's 2048x2048 icon closes the shared X connection ("Connection closed, exceeding request length that server accepts."); qube B's 16x16 icon then fails too | A's icon rejected, connection OK, B's icon sent | logs/11-icon-receiver-xvfb-before.log / -after.log |
| 0f19422 drop the vchan watchers when reconnecting to the sound server (F7) | reconnect drops the vchan watchers | FAIL: both watchers still registered | PASS | logs/12-pacat-reconnect-watchers-before.log / -after.log |
| same | qube audio and commands during a reconnect | FAIL: libpulse "Assertion 's' failed ... pa_stream_writable_size(). Aborting." | PASS | same |
| same | terminated play stream watcher is freed once | PASS (guard). FAIL when the `play_stdio_event = NULL` line is left out | PASS | same + logs/12-pacat-reconnect-watchers-variant-without-terminated-null.log |
| 62418cd handle SINK_CORK and SINK_UNCORK without a play stream (F7) | SINK_CORK and SINK_UNCORK without a play stream | FAIL: "Assertion 's' failed ... pa_stream_is_corked(). Aborting." | PASS | logs/13-pacat-cork-without-stream-before.log / -after.log |
| 7627302 return -1 from setup_control() on failure (F7) | setup_control() failure is negative | FAIL: returns 1 | PASS | logs/14-pacat-setup-control-result-before.log / -after.log |
| 31e3cb1 clear what control_cleanup() frees (F7) | control_cleanup() twice | FAIL: pointers left set | PASS | logs/15-pacat-control-cleanup-before.log / -after.log |
| same | failed setup_control() after control_cleanup() | FAIL: ASan "attempting double-free" | PASS | same |
| 4.3 backport 0b1691e (on v4.3.19) | discarded clipboard replies are freed | FAIL: 100000 bytes leaked | PASS | logs/41-v4.3-leak-before.log / -after.log |
| 4.3 backport 5ede3b9 (on v4.3.19) | the 13 text clipboard tests of 96bbdca | FAIL: the same 8 tests as on main (no image tests on 4.3); 5 guards and controls PASS | PASS: 13/13 | logs/42-v4.3-request-lifetime-before.log / -after.log |
| whole series | existing tests: qubesguidaemon/tests (9 tests) | origin/main: 9 passed | branch: 9 passed, same per-test results | logs/90-existing-tests-origin-main.log / logs/91-existing-tests-branch.log |
| whole series | production-flag compile of xside.c, double-buffer.c, txrx-vchan.c, pacat-simple-vchan.c (-O2 -Wall -Wextra -Werror, plus the Makefiles' extra flags) | exit 0 | exit 0 | same |
| whole series | every harness test (22 xside, 3 double buffer, 7 pacat, 2 pytest) on the `git am` result | n/a | 34/34 PASS | logs/96-all-tests-on-git-am-tree.log |

## Kept and dropped

Kept: the 15 commits in the table above. Each one has its own test that fails before it and passes after it.

Dropped:
- The bundle's 32-bit modular X time compare (part of F2): it dropped every copy and paste after a 2^31 ms gap (the old bundle fails 5 tests). It is replaced by the any-gap compare described above.
- The `%255` widths in the metadata `sscanf` (part of F5): a metadata line is at most 255 characters, so the unbounded `%[` cannot overflow the 256-byte buffers. There is no behaviour change to test.
- The pacat NULL-stream checks in `vchan_play_callback`, in SOURCE_START/STOP and in `send_rec_data` (`assert(s)` changed to return), all part of F7: after the reconnect fix (0f19422) I found no path that runs these with a NULL stream, so there is no failing case to show.
- The rewrite of `if (p) free(p)` to `free(p)` in `control_cleanup()` (part of F7): style only. The kept fix only adds the NULL and -1 assignments.
- Simplified, with the same behaviour: the bundle's `struct timespec` request time and `start_clipboard_request()` became a `time_t` seconds field and one `monotonic_seconds()` helper, which the metadata time stamp also uses.

## Tests failing only on the branch

None. The existing suite gives the same results on origin/main and on the branch, all 34 harness tests pass on the branch and on the `git am` result, and the only failures anywhere are the intended "Before" runs.

## Lint

Upstream CI's only lint job is `black -l80 --check qubesguidaemon`; pylint is skipped because there is no `.pylintrc`. The series changes no file under `qubesguidaemon/`. black 26.10.1 prints "4 files would be left unchanged" and exits 0 on both origin/main and the branch, so there are no new findings (`logs/93-ci-lint-black-origin-main.log`, `logs/93-ci-lint-black-branch.log`).

## git am proof

Fresh worktree at origin/main 9d1dc96, `GIT_MASTER=1 git am qubes-gui-daemon.patch`: `git am exit=0`. All 15 commits applied, and the resulting tree is identical to `fix/security-hardening` (tree c058c119) (`logs/95-git-am-origin-main.log`).

## The 4.3 line (tag v4.3.19)

The clipboard commits do not apply to v4.3.19 as they are. In c2e798a the xside.c hunk applies (offset -81), but the xside.h test hook hunk does not, because its context holds the 4.4-only `QUBES_CLIPBOARD_IMAGE_FILENAME`. 96bbdca fails at the 4.4-only `get_qubes_clipboard_image` hunk. The details are in `logs/97-v4.3.19-applicability.log`.

A small backport works, because 4.3 has the same text clipboard code and no image clipboard. `qubes-gui-daemon-v4.3.patch` has 2 commits: the leak fix, and the request lifetime fix without the image parts. On a fresh v4.3.19 worktree, `GIT_MASTER=1 git am qubes-gui-daemon-v4.3.patch` gives `git am exit=0`. The resulting tree matches the tested commit, 13/13 harness tests pass with qubes-gui-common v4.3.1 headers, and xside.c compiles with the production `-Werror` flags (`logs/98-v4.3-git-am-v4.3.19.log`). Only F1 and F2 were backported; the other fixes were not checked against 4.3.

```
5ede3b9 faycalbaklouti <faycalbaklouti@users.noreply.github.com> gui-daemon: bound the lifetime of a clipboard copy request
0b1691e faycalbaklouti <faycalbaklouti@users.noreply.github.com> gui-daemon: free clipboard replies discarded as stale
```

## Final commit list

`git log --format='%h %an <%ae> %s' origin/main..fix/security-hardening`:

```
31e3cb1 faycalbaklouti <faycalbaklouti@users.noreply.github.com> pulse: clear what control_cleanup() frees
7627302 faycalbaklouti <faycalbaklouti@users.noreply.github.com> pulse: return -1 from setup_control() on failure
62418cd faycalbaklouti <faycalbaklouti@users.noreply.github.com> pulse: handle SINK_CORK and SINK_UNCORK without a play stream
0f19422 faycalbaklouti <faycalbaklouti@users.noreply.github.com> pulse: drop the vchan watchers when reconnecting to the sound server
557f386 faycalbaklouti <faycalbaklouti@users.noreply.github.com> icon-receiver: reject icons that do not fit in one X request
44728aa faycalbaklouti <faycalbaklouti@users.noreply.github.com> gui-common: let the double buffer hold the largest clipboard image
967f155 faycalbaklouti <faycalbaklouti@users.noreply.github.com> gui-common: skip zero-length double buffer appends
11c3036 faycalbaklouti <faycalbaklouti@users.noreply.github.com> gui-daemon: delete WM_TRANSIENT_FOR on the referencing window
d51c657 faycalbaklouti <faycalbaklouti@users.noreply.github.com> gui-daemon: stop on a failed _NET_WM_STATE read at any log level
08fb70a faycalbaklouti <faycalbaklouti@users.noreply.github.com> gui-daemon: test y + h for a window above the screen
8812a28 faycalbaklouti <faycalbaklouti@users.noreply.github.com> gui-daemon: allocate a long per element of a -p NAME=c:... value
dc72c00 faycalbaklouti <faycalbaklouti@users.noreply.github.com> gui-daemon: close the clipboard metadata file on parse errors
5fa7336 faycalbaklouti <faycalbaklouti@users.noreply.github.com> gui-daemon: accept dots in the clipboard metadata qube name
96bbdca faycalbaklouti <faycalbaklouti@users.noreply.github.com> gui-daemon: bound the lifetime of a clipboard copy request
c2e798a faycalbaklouti <faycalbaklouti@users.noreply.github.com> gui-daemon: free clipboard replies discarded as stale
```

Every commit is authored and committed by faycalbaklouti <faycalbaklouti@users.noreply.github.com>. Each message ends with exactly one `Co-authored-by: sisyphus-dev-ai <sisyphus-dev-ai@users.noreply.github.com>`. Neither patch contains `security@qubes-os.org` or `ubuntu@ip-`.

## Not done here

- No live dom0 run: all of this is harness and Xvfb evidence, not a reproduction on the Qubes 4.3.2 lab.
- No adversarial re-review of this repaired series yet.
- `/srv/qubes-lab/patches/qubes-gui-daemon.patch` and the tracker copy still hold the old bundle 8d1ecfd. They are outside this task's write scope and need to be replaced with `qubes-gui-daemon.patch` from this directory.

IMPROVE_COMPLETE
