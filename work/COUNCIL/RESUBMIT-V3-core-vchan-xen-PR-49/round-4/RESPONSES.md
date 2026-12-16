# Round 4 (shape) responses, author anthropic/claude-opus-5-5

Reviewed tree `4871cd114c07bf424dde0f75be859510c9688324` (commit 9abc46f, parent main 866285a),
the exact tree in the bundle `qubes-core-vchan-xen-49-rv3.bundle`. Verdict: ship, no blocking
points. Nothing was changed after this round, so the tree that ships is the reviewed one.
Shortstat against main: 3 files changed, 108 insertions(+), 29 deletions(-) (unchanged).

## Non-blocking

1. Smallest fix (shared status query, deferred libxenctrl outside dom0 and stubdomains,
   ring fallback on a denied query): agreed, kept.
2. Owners (`use_xc_at_init()` for the init decision, `libvchan__evtchn_status()` for the
   query and lazy open, two callers checking different things): agreed, kept.
3. The repeated `if (!libvchan__check_domain_alive(ctrl))` that style-check flags: agreed that
   it is not duplicated logic. Main has the same five call sites (init.c:213, io.c:166, 204,
   349, 471 on 866285a; init.c:238, io.c:216, 254, 399, 521 on the branch): only the
   argument list changed. Count on base 5, on head 5.
4. Helpers searched and reused (`libvchan__domctl_alive()`, `libxenvchan_fd_for_select()`,
   `EVTCHNSTAT_interdomain`): agreed, kept.
5. Comment at io.c:70 ("-2 if neither device can be opened"): the point is right. -2 is
   returned when the one device the call needs fails to open (/dev/xen/evtchn at io.c:84-86,
   or libxenctrl at io.c:104-106). Not applied in this round: any edit changes the reviewed
   tree and needs a new shape round, which the grant doesn't cover, and the critic said ship
   as is. Recorded for the orchestrator as an optional comment-only follow-up
   ("or -2 if opening the device it needs fails"). If it is applied before the push, it needs
   one more shape round on the new tree.
6. Limitations (dom0 without readable capabilities loses the death watch; restricted guests
   without the ioctl can miss abrupt peer death, runs p2, p3, f4): agreed, kept. The commit
   message states the second one. The first one is answered in round 3: Qubes dom0 mounts
   xenfs on /proc/xen.
7. Missing cleanup when `libvchan_client_init_async_finish()` fails in the synchronous client
   path (init.c:238-240, 303-305: returns -1 without freeing ctrl): out of scope. It already
   exists on main (on main a failed libxenctrl open or a dead domain takes the same path), so
   it goes into its own tracker note
   (lane dir `notes/client-init-cleanup.md`), not into this PR.
