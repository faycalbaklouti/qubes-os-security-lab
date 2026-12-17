# Tracker note: review of a published patch (QubesOS/qubes-issues#9717 (adrelanos's issue), our comments 7598595506 (10 Dec) and 7646967587 (12 Dec))

Internal note, written by Claude Opus 5.5 in lane DISCLOSURE-REVIEW-20261217 on 17 Dec 2026.

What was reviewed: patches/verified/full-tcb-20261210/09-13 (the five-patch Stage 1 prototype); the Linux part went to xen-devel on 11 Dec, the libvchan part later became QubesOS/qubes-core-vchan-xen#49 with its own reviews. No review by another model family was on record for it. GPT 6.3 Astra reviewed it on 17 Dec. None of the 50 recorded patches of 10-16 Dec was written by GPT, but the writer of this one is unknown, so the review is not called cross-family (council record COUNCIL/DISCLOSURE-REVIEW-20261217-xen9717/round-1: RESULT blocking, 8 blocking points).

Blocking points, as the critic headed them:

- 13, `kernel.spec.in:475`: Removing `xen_privcmd.unrestricted` is unsafe to ship now.
- 11, `udev/udev-qubes-misc.rules`: The permission change lacks its package dependency.
- 10, `vchan/io.c:112,341`: An unavailable peer check becomes a positive liveness result.
- 09 and 10, `include/uapi/xen/evtchn.h` and `vchan/io.c:30`: The prototype freezes an experimental ioctl twice.
- 09, `drivers/xen/events/events_base.c:1226`: The supplied live test does not establish the correctness of the IRQ registration changes.
- 12, `shmoverride/shmoverride.c:521`: The implementation ignores every libxenctrl initialization failure, although the commit describes `EACCES` in an interface qube.
- 11 and 13: The nested PVH tests do not verify the shipped packages.
- All five commit headers: The archived author and tool co-author are unsuitable for a new submission.

Disclosure today: Both comments end with a bare "Written with AI assistance."

What a fix lane must do: The prototype isn't safe to ship as it is (patches 11 and 13 have no dependency on a compatible libvchan; patch 10 can report a dead peer as alive), and its commits carry "From: Track 14 Research" and a tool co-author trailer. Nothing of it is offered as ready, and the mailed Linux patches are a separate series. A lane that touches the vchan or kernel side starts from these points.

Why nothing is queued now: the patch is a non-security prototype outside a PR, and the user stopped non-security submissions on 14 Dec ("write a tracker note"). No record names the writer, so a disclosure that passes the 17 Dec check (writer family and reviewer family) can't be written truthfully. The post makes no claim about a review.
