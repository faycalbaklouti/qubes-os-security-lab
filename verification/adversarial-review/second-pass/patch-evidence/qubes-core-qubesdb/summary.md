# qubes-core-qubesdb: VM quota and flow-control repair

Repository `/srv/qubes-lab/repos/qubes-core-qubesdb`, branch `fix/security-hardening`, now at 8256174 on top of origin/main 0e21ba3. This series replaces the old tip 744b162 (commits b24b35c, df548f2, 744b162). The patch is `qubes-core-qubesdb.patch`: 8 commits, 54514 bytes, sha256 0bf98a064cb9163782dc56119edc1bfd6733beefcc0056f090d95418bd5b89f2.

## What was wrong and what changed

The old caps counted the VM's writes and dom0's own writes together. A VM that filled them made dom0's writes into that VM's database fail. A VM write past a cap made handle_write() return 0, and the dom0-side main loop then calls exit(1). The same cap also applied in the VM's own daemon, so dom0's 16385th entry was refused there and took that daemon down the same fatal path. Finally, the 16 MiB buffer cap, together with the propagated buffer_append() errors, let a VM that stops reading its replies make the dom0-side daemon exit: handle_vchan_data() returned 0 at message 232904 in the driver run.

After this series:

- Only values the VM wrote count against its quota: 16384 entries and 16 MiB of values, the same numbers as before. dom0's own writes are not checked against the quota and do not count towards it, and a key stops counting as soon as dom0 overwrites it.
- A VM write past the quota is answered with QDB_RESP_ERROR and the daemon keeps serving the VM. Only the first refusal is logged, so a VM that retries does not add a dom0 log line per message. This daemon logs to /var/log/qubes/qubesdb.<vm>.log.
- The VM-side daemon does not limit what dom0 sends.
- Instead of a cap on the reply queue, the dom0-side daemon stops taking new messages from the VM while 1 MiB or more is queued for it. Nothing is dropped and the daemon does not exit. dom0's clients are still served, and processing resumes once the VM reads.
- Every commit is now one behaviour. The five fixes from b24b35c are separate commits with daemon code identical to b24b35c (`git diff b24b35c 063cdde -- daemon/` is empty).

No security impact is claimed beyond what the tests and the driver show: on origin/main a VM's writes are stored without any limit (its 16385th entry and its writes past 16 MiB are answered OK), and a VM that never reads makes the reply queue grow with every message (28800000 bytes after 400000 messages). Nothing here was run on the live Qubes lab.

## Results

How to read "Before": each row runs the tests from that commit against the daemon sources of its parent commit. The quota and queue rows are also run against the old tip 744b162, the code being repaired.

Three constants do not exist before their commit: QDB_VM_MAX_ENTRIES=16384, QDB_VM_MAX_VALUE_BYTES=16777216 and QDB_VM_MAX_QUEUED=1048576. Only those before-runs pass them with -D; the test code is identical.

The c1 to c6 logs were taken in the scratch worktree: "before" is the parent commit plus the new tests, and "after" is the same tree with the fix, then committed unchanged. The c7, c8 and final logs were run with `tools/cross-ref.sh <daemon-ref> <tests-ref> <log> [CFLAGS]` on the final SHAs.

| Change | Test | Before | After | Log file |
|---|---|---|---|---|
| c6b55f3: an OK reply with data from the vchan peer is a protocol error | `vchan OK reply with data is a protocol error` (control: `vchan OK reply without data is accepted`) | FAIL on parent origin/main: handle_vchan_data() did not report an error and left the 4 data bytes to be parsed as the next header | PASS | logs/c1-ok-data-before.log, logs/c1-ok-data-after.log |
| 02060ec: RM with an empty path is rejected | `core remove of an empty path reads nothing before it`, `RM with an empty path returns an error` (control: `RM of a key and of a directory still works`) | FAIL: ASan heap-buffer-overflow in qubesdb_remove() (db-core.c:165); the reply was not QDB_RESP_ERROR | PASS | logs/c2-rm-empty-before.log, logs/c2-rm-empty-after.log |
| c9330bf: the old value is kept when the new one cannot be allocated | `replacing a value under OOM keeps the old value`, `a new key under OOM is not created` | FAIL: UBSan "null pointer passed as argument 1" (memcpy into NULL, db-core.c:145) | PASS | logs/c3-oom-before.log, logs/c3-oom-after.log |
| 8884c1b: WATCH and UNWATCH with data are rejected and the data is drained | `WATCH with data is rejected and the data drained`, `UNWATCH with data is rejected and the data drained` (control: `WATCH and UNWATCH without data are accepted`) | FAIL: the reply was not QDB_RESP_ERROR | PASS | logs/c4-watch-data-before.log, logs/c4-watch-data-after.log |
| d3759b7: no memcpy() from a NULL header prefill | `request without a prefilled header` (control: `request with a partly prefilled header`) | FAIL: UBSan "null pointer passed as argument 2" (db-cmds.c:805) | PASS | logs/c5-null-prefill-before.log, logs/c5-null-prefill-after.log |
| 063cdde: a header path without a NUL is rejected, not truncated | `path without a NUL is rejected, not truncated` (control: `63-character path is accepted`) | FAIL: the write was accepted (reply not QDB_RESP_ERROR) | PASS | logs/c6-unterminated-path-before.log, logs/c6-unterminated-path-after.log |
| 3a8fa68: a VM write past its quota gets an error reply and the daemon keeps serving | `VM write past its entry quota gets an error, daemon keeps serving`, `VM write past its byte quota gets an error, daemon keeps serving` | FAIL on parent 063cdde: no limit, the over-quota write was answered OK. FAIL on old tip 744b162: handle_vchan_data() returned 0, the path where the main loop calls exit(1) | PASS | logs/c7-vm-quota-before.log, logs/final-tests-on-old-tip-744b162.log, logs/c7-vm-quota-after.log |
| 3a8fa68: dom0's own writes are not blocked by, or counted in, the VM quota | `dom0 writes still succeed after the VM fills its quota`, `dom0 writes do not use up the VM quota` | PASS on parent 063cdde (it has no limit at all). FAIL on old tip 744b162: after the VM filled the shared cap a dom0 client write was refused, and dom0's own 16385th key was refused | PASS | logs/c7-vm-quota-before.log, logs/final-tests-on-old-tip-744b162.log, logs/c7-vm-quota-after.log |
| 3a8fa68: a key counts against the VM only while the VM wrote it last; RM gives the room back | `a key counts against the VM only while the VM wrote it last`, `RM of a directory frees the VM quota` | FAIL on parent 063cdde: no limit. FAIL on old tip 744b162: handle_vchan_data() returned 0 | PASS | logs/c7-vm-quota-before.log, logs/final-tests-on-old-tip-744b162.log, logs/c7-vm-quota-after.log |
| 3a8fa68: the VM-side daemon takes everything dom0 sends | `VM-side daemon does not limit what dom0 sends` | PASS on parent 063cdde. FAIL on old tip 744b162: dom0's 16385th write was refused and handle_vchan_data() returned 0 in the VM's own daemon | PASS | logs/c7-vm-quota-before.log, logs/final-tests-on-old-tip-744b162.log, logs/c7-vm-quota-after.log |
| 8256174: the dom0-side daemon takes no new message from a VM that does not read its replies (replaces the 16 MiB buffer cap) | `VM that does not read its replies gets no more messages handled`; driver tools/vm-not-reading-demo.c | FAIL on parent 3a8fa68 and on old tip 744b162: the reply queue grew past 1 MiB. Driver: origin/main queued 28800000 bytes after 400000 messages with no stop; 744b162 returned 0 from handle_vchan_data() (exit(1) path) at message 232904 with 16769016 bytes queued | PASS. Driver: returns 2 (no new message taken, daemon keeps running) at message 14565 with 1048608 bytes queued | logs/c8-vm-queue-before.log, logs/final-tests-on-old-tip-744b162.log, logs/c8-vm-queue-after.log, logs/vm-not-reading-replies-demo.log |
| Whole series (final test file) | all 22 cases | origin/main 8/22, old tip 744b162 14/22 | final tip 8256174 22/22 | logs/final-tests-on-origin-main.log, logs/final-tests-on-old-tip-744b162.log, logs/final-tests-on-new-tip.log |

## Kept and dropped

Kept:
- c6b55f3, 02060ec, c9330bf, 8884c1b, d3759b7, 063cdde: the five fixes from b24b35c, one commit each. Its WATCH/UNWATCH part and its vchan OK part are separate behaviours, so they became separate commits.
- 3a8fa68: the entry and byte caps from df548f2, reworked into a VM-only quota with an error reply.
- 8256174: flow control, replacing the 16 MiB buffer cap from df548f2.

Dropped:
- df548f2 shared QDB_MAX_ENTRIES / QDB_MAX_TOTAL_BYTES: they counted dom0's own writes, so a VM could block them, and a VM write over a cap ended the daemon. Replaced by 3a8fa68.
- df548f2 BUFFER_SIZE_MAX (16 MiB) and the buffer_append() rewrite: a cap on the queue can only drop data (and could queue a header without its data) or end the connection. The int overflow it guarded needs about 2 GiB queued. Replaced by 8256174; buffer.c and buffer.h are unchanged from origin/main.
- df548f2 argument checks in qubesdb_write() (NULL db or path, negative length): every caller is internal and passes validated values, so no test can reach them.
- 744b162 watch cap (QDB_MAX_WATCHES): WATCH is refused on vchan, so a VM cannot add watches in its dom0-side daemon. A per-database counter only let one local client make another local client's WATCH fail.
- 744b162 buffer_append() return-value propagation: together with the 16 MiB cap it was what let a VM that stops reading make the daemon exit. Without the cap it only changes out-of-memory handling, which is unrelated to this series.
- tests/test_qubesdb_caps.c: no Makefile builds it, and it only poked internal counters. Replaced by cases in tests/regression.

## Tests failing only on the branch

None.

- Existing repo test: the upstream fuzz harness (fuzz/, libFuzzer + ASan/UBSan). On both origin/main and 8256174 it builds, runs its 3 seeds and finishes 300000 runs with -seed=1, all with exit 0 (logs/fuzz-origin-main.log, logs/fuzz-new-tip.log). This is pre-existing and the same on both refs: the harness never sets vchan_pending_hdr.type to QDB_INVALID_CMD, so it rejects even a well-formed WRITE as "unexpected command from peer: 0" and exercises no message handler (logs/fuzz-harness-wellformed-write.log).
- New harness (make -C tests/regression check): every case that fails anywhere fails on origin/main or on the old tip. All 22 pass on 8256174.

## Build flags, warnings and lint

- The harness builds every file with -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=all.
- db-cmds.c already has 7 -Wextra warnings on origin/main: 5 sign-compare and 2 unused-parameter, all on lines this series does not change. For that one file the harness adds -Wno-error=sign-compare -Wno-error=unused-parameter, so the warnings stay visible but do not fail the build, rather than fixing upstream code in this series. The same 7 warnings appear on origin/main and after every commit, and there are 0 new ones (the build output is in every c*-*.log and final-tests-*.log).
- Upstream CI runs no linter on these files. .gitlab-ci.yml only includes the QubesOS/qubes-continuous-integration r4.2/r4.3 templates, which build, install and reprotest packages; no lint job exists at any include level (logs/upstream-ci-templates.log).
- Package-build equivalent: `make -C daemon SYSTEMD=0` with the daemon's own -g -Wall -Werror -pie -fPIC -O2, linked against libvchan-xen built from qubes-core-vchan-xen 6a629c8, succeeds on origin/main and on 8256174 (logs/build-daemon-origin-main.log, logs/build-daemon-new-tip.log).
- Extra check that CI does not run: cppcheck --enable=warning,portability on daemon/*.c. It reports 1 finding on origin/main (db-cmds.c:796, a NULL `data` passed to memcpy, which d3759b7 fixes) and 0 on 8256174, so there are no new findings (logs/cppcheck-*.log).

## Adversarial review

VERDICT: NO BLOCKING ISSUES (Claude Fable 5.2, architect lane; details in adversarial-review.md). Its two conditions were checked in the code at 8256174:
- New entries are zero-filled (db-core.c:117, calloc).
- A dom0-side daemon never reaches the uncounted multiread-response write: multiread_requested is set only when remote_name is NULL, and a QDB_RESP_MULTIREAD is otherwise fatal (db-cmds.c:790-797).

Its log-volume note led to a comment-only rewording in 3a8fa68. A Gemini 4 Carbon review ran first and ended twice without a report, so it contributed no findings.

## git am proof

`git am qubes-core-qubesdb.patch` on a fresh worktree at origin/main 0e21ba3 exits 0 and applies 8 commits. The resulting tree is identical to fix/security-hardening 8256174 (logs/git-am.log).

The patch has 8 "From: faycalbaklouti <faycalbaklouti@users.noreply.github.com>" headers, 8 Co-authored-by trailers, and 0 matches for security@qubes-os.org or ubuntu@ip-.

## Final commit list

`git log --format='%h %an <%ae> %s' origin/main..fix/security-hardening`:

```
8256174 faycalbaklouti <faycalbaklouti@users.noreply.github.com> daemon: stop taking messages from a VM that does not read its replies
3a8fa68 faycalbaklouti <faycalbaklouti@users.noreply.github.com> daemon: limit what a VM can store in its dom0-side database
063cdde faycalbaklouti <faycalbaklouti@users.noreply.github.com> daemon: reject a header path that is not NUL-terminated
d3759b7 faycalbaklouti <faycalbaklouti@users.noreply.github.com> daemon: do not memcpy() from a NULL header prefill
8884c1b faycalbaklouti <faycalbaklouti@users.noreply.github.com> daemon: reject WATCH and UNWATCH requests that carry data
c9330bf faycalbaklouti <faycalbaklouti@users.noreply.github.com> daemon: keep the old value when the new one cannot be allocated
02060ec faycalbaklouti <faycalbaklouti@users.noreply.github.com> daemon: reject RM with an empty path
c6b55f3 faycalbaklouti <faycalbaklouti@users.noreply.github.com> daemon: reject an OK reply that carries data
```

## Not verified, and follow-ups outside this series

- Nothing was run against a live dom0. When flow control is active, the dom0 loop is woken by a libvchan read notification. That comes from source only: libxenvchan_buffer_space() requests VCHAN_NOTIFY_READ (xen-4.19 tools/libs/vchan/io.c:190-196), and the main loop calls it on every iteration. No test exercises the real event channel.
- The queue bound is 1 MiB plus one full reply. A MULTIREAD dump is queued at once (about 17 MiB at full quota), once per vchan connection.
- The quota sizes (16384 entries, 16 MiB) are the old series' numbers and are still unreviewed.
- c6b55f3 and 063cdde make two more malformed vchan messages fatal: an OK reply with data, and a path without a NUL. On origin/main a VM can already end its own dom0-side daemon with any invalid message.
- 02060ec adds one more line a VM can trigger once per message ("CMD_RM requires a non-empty path"). It is of the same class as the existing "CMD_RM shouldn't have data field" and "received error from peer" lines.
- Pre-existing and unchanged, from source reading, not tested:
  - Watch notifications triggered by VM writes are queued without limit for a dom0 client that stops reading its socket.
  - The main loop's flush write_vchan_or_client(d, NULL, NULL, 0) can call memcpy() with a NULL source when the vchan ring is full.
  - The upstream fuzz harness exercises no message handler, as described above.
- /srv/qubes-lab/patches/qubes-core-qubesdb.patch and the tracker still describe the old series. They are outside this task's write scope; use the patch in this directory.
- `tools/` holds cross-ref.sh, gates.sh and vm-not-reading-demo.c. gates.sh expects libvchan-xen installed under scratch/vroot, which was removed after the run; rebuild it from qubes-core-vchan-xen (vchan/Makefile.linux) to rerun.

IMPROVE_COMPLETE
