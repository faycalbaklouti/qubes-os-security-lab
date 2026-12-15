# Lead: a peer that rewrites ring indices can still park a dom0 blocking vchan call outside the new death watch

Repository: QubesOS/qubes-core-vchan-xen, main at 866285adb878. Commit: 4a64dca06b52 (QubesOS/qubes-core-vchan-xen#48, merged 13 Dec 2026, fixes QubesOS/qubes-issues#9884).

## What it is

#48 makes blocking vchan calls in dom0 return when the remote domain dies. It does that by waiting in the Qubes wrapper, on the event channel and a `@releaseDomain` watch together, and by calling libxenvchan only when the call "can complete without waiting" (comment at `vchan/io.c:216-221`, the quoted words are on lines 217-218).

That last step has a gap. The wrapper reads the ring indices, decides there is data or space, and then calls libxenvchan's blocking function. libxenvchan reads the same indices again from the shared page. The peer owns half of those indices and can change them in between. If libxenvchan then sees no data or no space, it waits by itself, on the event channel only. The watch can't end that wait.

If the qube is destroyed while a dom0 process sits there, the process stays blocked and keeps the ring mapped. That is the symptom #9884 described: a `(null)` domain left in `xl list`.

## Status and evidence

Code reading only. Nothing was run. It is not a regression: before #48 any blocking call could be left like this, also by accident. #48 removes the accidental cases and leaves this one, which needs a peer that misbehaves on purpose.

No security impact is shown or expected. The effect is a stuck dom0 helper process for the qube that misbehaved, and that qube's leftover domain. Under the Qubes threat model this is a reliability bug.

## Code

Wrapper, `vchan/io.c` at 866285adb878:

```
223  int libvchan_write(...)
240      space = libxenvchan_buffer_space(xenvchan);         /* check */
249      ret = libxenvchan_write(xenvchan, data + pos, space); /* blocking call */

257  int libvchan_send(...)
266      while (libxenvchan_is_open(xenvchan) &&
267             (size_t)libxenvchan_buffer_space(xenvchan) < size) {   /* check */
273      return libxenvchan_send(xenvchan, (char*)data, size);          /* blocking call */

276  int libvchan_read(...)
284      while (libxenvchan_data_ready(xenvchan) == 0 && ...            /* check */
291      return libxenvchan_read(xenvchan, (char*)data, size);          /* blocking call */

301  int libvchan_recv(...)
310      while ((size_t)libxenvchan_data_ready(xenvchan) < size && ...  /* check */
317      return libxenvchan_recv(xenvchan, (char*)data, size);          /* blocking call */
```

libxenvchan, Xen 4.19.6 with the Qubes R4.3 patches, `tools/libs/vchan/io.c` (tag `qubes-r4.3-base` in `/srv/qubes-lab/tcb/xen-4.19` on aws):

```
119  raw_get_data_ready():   ready = rd_prod(ctrl) - rd_cons(ctrl);     /* shared page */
161  raw_get_buffer_space(): ready = wr_ring_size - (wr_prod - wr_cons); /* shared page */

236  libxenvchan_send():  avail = fast_get_buffer_space(ctrl, size); ... if (libxenvchan_wait(ctrl))   /* line 249 */
254  libxenvchan_write(): avail = fast_get_buffer_space(ctrl, size - pos); ... if (libxenvchan_wait(ctrl)) /* line 269 */
313  libxenvchan_recv():  avail = fast_get_data_ready(ctrl, size); ... if (libxenvchan_wait(ctrl))     /* line 325 */
330  libxenvchan_read():  avail = fast_get_data_ready(ctrl, size); ... if (libxenvchan_wait(ctrl))     /* line 342 */
```

`libxenvchan_wait()` (line 199) blocks on the event channel alone.

## Threat-model placement

The attacker is a compromised qube acting as the vchan peer. It controls its side of the shared ring page, including the producer index of the ring it writes and the consumer index of the ring it reads, and it can send event channel notifications at will.

The process it can affect is the dom0 helper that serves that same qube with blocking calls and an armed watch. #48's own test used a qrexec-daemon blocked on a full control vchan, so qrexec-daemon is one. qubesdb-daemon, gui-daemon and the audio helper need a look.

What it gains: that helper does not exit when the qube is destroyed, and the dead domain stays as `(null)`. Nothing here reaches another qube's data or lets the qube write anything in dom0. A denial of service of this kind is not a security issue under the Qubes threat model.

## Other things to check in the same lane

marmarek reported two things while reviewing #48 and could not reproduce them later. After one qube shut down, every qrexec-daemon was spinning in `ppoll()`. Once, a qrexec-daemon exited early while its qube was alive, with a suspend involved. Both are worth one more try on Xen 4.19, where the plain `@releaseDomain` watch fires for every domain.

`libvchan_fd_for_select()` now returns an epoll fd in dom0 (`io.c:443-444`). Callers that only poll it are fine. Callers that close it, pass it on, or expect an event channel fd behind it need a read: core-qrexec (daemon and client), core-qubesdb, gui-daemon, the audio vchan helper.

Each dom0 vchan now costs a second xenstore connection, a watch and an epoll fd (`io.c:112-133`). libxenstore starts a reader thread for a connection with a watch. That is worth counting for a dom0 with many qubes and for processes that fork while they hold a vchan.

## Verification plan for a separate lane

This is a lab robustness test. Keep the test program in the lane dir.

Environment: a throwaway nested Qubes OS 4.3.2 system (Xen 4.19), with dom0's libvchan built from 866285a as a package, installed under the host's lock and swap-log rules and reverted afterwards. Record `rpm -q qubes-libvchan-xen`, `xl info` and the boot_id. The checks have generous bounds (seconds), so KSM doesn't matter; say whether it was on.

Control arm: repeat #48's own check. Fill the control vchan so qrexec-daemon blocks in a send, `qvm-kill` the qube, and confirm that the daemon and the `(null)` domain are gone within a few seconds.

Test arm: in a throwaway qube, replace the peer with a small test program that keeps its consumer index moving back and forth while dom0 is in the blocking send, so the wrapper sometimes sees space that libxenvchan then doesn't. Kill the qube. Count, over about 100 runs, how often the dom0 process is still there after 30 s and `xl list` shows `(null)`. A second variant does the same with the producer index against a blocking read.

If no run sticks, close the lead as not reproducible and note the measured window.

If runs stick, try the obvious fix in the wrapper: clear `xenvchan->blocking` around the libxenvchan call so it returns 0 instead of waiting, and loop in the wrapper. Then rerun both arms and this list: qrexec calls with 50 MB each way, `qrexec-client -w 5` against a qube that never connects, qvm-start, `qubes.WaitForSession`, pause and resume of a qube during a call.

## Duplicate check and recommendation

qubes-issues#9884 is closed as fixed by #48. A search of qubes-issues for `releaseDomain` on 14 Dec found nothing newer. Our own open PR in this repository, #49, is about a different thing (peer checks in VMs without privcmd) and should not carry this.

Recommendation: low priority, tracker only. Verify it when a lab is free. If it reproduces and the small fix holds, a judge can decide whether a follow-up to a user-reported, already fixed issue is worth sending.
