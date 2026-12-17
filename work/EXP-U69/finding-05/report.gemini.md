# xen-netback extra queue RX threads spin at full CPU after disabling a rogue interface

When a guest on a multi-queue net qube triggers a fatal transmit error, queue 0 turns off the carrier and exits. The receive kernel threads for every remaining queue then spin at full CPU until the guest disconnects.

This availability defect is DoS-only and stays low priority and tracker-only under Qubes rules.

## Root cause

In `drivers/net/xen-netback/rx.c` (lines 537-545 and 634-674 on both 6.18.68 and 7.3.9), `xenvif_have_rx_work()` returns true whenever the interface disabled flag is set. So `xenvif_wait_for_rx_work()` returns immediately without sleeping.

Inside `xenvif_kthread_guest_rx()`, only queue 0 breaks out of the loop when the disabled flag is set (`rx.c:647-650`). Every thread with queue ID greater than zero skips that exit check, finds no queued work, calls `cond_resched()`, and repeats continuously until disconnect stops the kthread.

## Affected versions

- Linux `v6.18.68`, Linux `v7.3.9`, and `linux-next` (`3d13cb0c61f3`)

## Duplicate check

Absent from existing tracker advisories, submission records, and xenbits advisories through XSA-552.

Written with AI assistance: Gemini 4 Neon performed the static source audit of Linux 6.18.68 and 7.3.9 without running a live test.
