# PLAN: report the xen-netback zerocopy teardown race to the Xen security team

## Problem

A guest whose packets its backend forwards to another guest's vif can make Linux xen-netback write to freed memory when it disconnects: the zerocopy completion for its packets runs in the other vif's RX thread, and `xenvif_skb_zerocopy_complete()` calls `wake_up()` on the sender's queue after dropping the count that keeps the queue alive. We reproduced the fault only with a test-only delay holding the two-statement gap open (bare-metal Qubes OS 4.3.2 and a plain Xen 4.19 test system), and the proposed fix removed it under the same delay.

## Channel and form (decided, with evidence)

- Recipient: security@xenproject.org alone, stating that there is no embargo and that the finding and our tracker are public (user decision, 17 Dec 2026, recorded in the orchestrator's round-5 notes). Linux Xen-driver security bugs went to the Xen security team before (XSA-544 to 547, Dec 2026).
- Form: a plain-text bug report without a patch. Stefano Stabellini on xen-devel, 15 Dec 2026 01:30 +0100 (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01088.html): Xen can't take patches without a real person's Signed-off-by and asks for bug reports, "ideally a short description and a reproducer". So the fix is described in words.

## Options

1. Scope.
   a. Netback only.
   b. Netback plus one sentence on the same pattern in xen-scsiback (`scsiback_put()` then `kfree(info)` in `scsiback_remove()` with no grace period), marked as source reading only.
   Trade-off: (b) tells the team about a sibling they would want to check in the same pass, but adds an untested claim and a second topic. Preferred: (a), with scsiback kept in our tracker; the team can ask.
2. Evidence in the mail.
   a. Only a link to the proof page.
   b. The four decisive console lines of one fault and a short table of the arms, with the link for full logs.
   Trade-off: (b) lets a reader judge without opening the link; (a) is shorter. Preferred: (b), because the claim rests on the fault trace, and XSA reports quote the failing path.
3. Fix description.
   a. Say only what the fix has to guarantee (the queue stays alive until the wake-up returns).
   b. Also name the approach we tested (an RCU read-side section around the decrement and the wake-up, which works because every teardown path waits for a grace period between stopping the dealloc thread and freeing the queue) and the one that doesn't work (waking before the decrement).
   Trade-off: (b) saves the team time and is checkable against the code; it is not a patch. Preferred: (b).
4. Framing of impact. State plainly: crash of the backend domain seen only with the delay; unmodified code not crashed; needs forwarding between guests (opt-in in Qubes) and a preemption at that point. Memory corruption beyond the crash is possible in principle (the write lands in freed vmalloc pages) but was not shown, so the text says it can't be ruled out and nothing more.

## Decision after round 1

1a (netback only), 2b (decisive lines and results per kernel in plain text, full logs behind the link), 3a (the lifetime requirement, then the observed result of the tested change, naming the two calls it relies on). The opening states the observed result with the artificial delay and that unmodified code did not crash; no claim of impact beyond the observed fault and panic.

## Shape

Subject naming the driver and the effect. Paragraph 1: what breaks and the four security grounds. Paragraph 2: where in the code and why the existing grace periods don't cover it. Paragraph 3: what we ran, with the decisive lines. Paragraph 4: what a fix has to do. Last lines: no embargo, links, AI disclosure with the models of each step.
