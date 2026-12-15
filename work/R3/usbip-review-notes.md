# Linux `usbip` mailing-list replies and kernel-source verification (2026-12-12)

## 1. Maintainer rejection on `linux-usb` — Class (e), no reply queued

Greg Kroah-Hartman (`gregkh@linuxfoundation.org`) replied twice on `2026-12-12` at `16:07 UTC` to `[RFC PATCH v2 0/4..4/4] usbip: fix residual wire length, ISO and flag checks` (`<179705376184.2692759.3157093445238577862@proton.me>`):

- `<2026121254-aversion-itinerary-3170@gregkh>` (`16:07:16 UTC`, on `v2 4/4`, NNTP `org.kernel.vger.linux-usb:139561`):
  > Sorry, but no, this is not how kernel development works at all.
- `<2026121222-prism-refining-4f02@gregkh>` (`16:07:47 UTC`, on `v2 0/4`, NNTP `org.kernel.vger.linux-usb:139562`):
  > Nope, not allowed at all for obvious reasons. Please follow our rules, there's no reason not to.

Action under `REVIEW-RULES.md` item 4 and `AGENTS.md` rule 7a:
- Record as class `(e)` (maintainer declined anonymous unsigned contribution lacking a real-name DCO `Signed-off-by:`).
- Do **not** reply, argue, or repost unsigned `usbip` patches to `linux-usb`.
- Surface to the user/orchestrator: upstream Linux `usbip` submission is blocked on the kernel's real-name DCO requirement unless a known-identity contributor signs off independently.

Raw archived messages on AWS:
- `/srv/qubes-lab/runs/completion-20261212/R3/mail-archives/nntp-org.kernel.vger.linux-usb-139561-2026121254-aversion-itinerary-3170@gregkh.eml`
- `/srv/qubes-lab/runs/completion-20261212/R3/mail-archives/nntp-org.kernel.vger.linux-usb-139562-2026121222-prism-refining-4f02@gregkh.eml`

## 2. Automated `sashiko-bot@kernel.org` reviews — verified against Linux kernel source

`sashiko-bot@kernel.org` posted automated reviews on `usbip v2` (`13:59-14:03 UTC`, NNTP `#139538..#139541`) and on the second series `[RFC PATCH 0/4..4/4] usbip: fix use-after-free and cleanup bugs in stub and vhci` (`18:48-18:53 UTC`, NNTP `#139589..#139592`). No mail reply is owed to the bot (and reposting to `linux-usb` is off the table per section 1), so we verified every non-DCO technical point against `drivers/usb/` in `/srv/qubes-lab/runs/full-tcb-proof-20261210/track-14/linux-src` for tracker maintenance (`patches/verified/linux-usbip-v2/` and `proofs/linux__usbip__stub-rx-vhci-four-fixes/`):

1. **`usbip v2 2/4` commit message example (`<sashiko-outbox-265620@kernel.org>`, Low) — CONFIRMED (commit text only):**
   `proc_do_submiturb()` in `drivers/usb/core/devio.c:1742-1744` rejects `uurb->number_of_packets > 128` with `-EINVAL`. The `u64` accumulator fix in `usbip_recv_iso()` is still valid for kernel-driver ISO URBs (`USBIP_MAX_ISO_PACKETS`) and crafted wire `CMD_SUBMIT` PDUs, not `usbfs`.
2. **`stub-rx-vhci 3/4` (`stub_rx.c` `err_urb:`, `<sashiko-outbox-265920@kernel.org>`, Medium) — CONFIRMED (standalone patch interaction):**
   In the `!support_sg` `for_each_sg()` loop, `usbip_pack_pdu()` translates a peer's `USBIP_URB_FREE_BUFFER` into `URB_FREE_BUFFER` (`usbip_common.c:393`) and sets `priv->urbs[i]->transfer_buffer = sg_virt(sg)`. Without `usbip v2 3/4` applied first, if `usb_alloc_urb()` fails on iteration `i > 0`, `usb_free_urb()` in `err_urb:` calls `kfree(sg_virt(sg))` on `sgl_alloc()` pages before `sgl_free(sgl)`. Fix for tracker patch: clear `priv->urbs[i]->transfer_buffer = NULL;` (or `&= ~URB_FREE_BUFFER`) before `usb_free_urb()`.
3. **`stub-rx-vhci 4/4` (`vhci_hcd.c` `vhci_giveback_unlinked_urbs()`, `<sashiko-outbox-265927@kernel.org>`, Medium/Low) — CONFIRMED:**
   - `vhci_tx.c:91-92` sets `URB_DMA_MAP_SG` when `urb->num_sgs != 0` without DMA-mapping `urb->sg`, and `vhci_rx.c:98-99` clears `URB_DMA_MAP_SG` before `usb_hcd_giveback_urb()`. Giving back an SG URB from `vdev->priv_rx` without `if (urb->num_sgs) urb->transfer_flags &= ~URB_DMA_MAP_SG;` leaves `URB_DMA_MAP_SG` set for `usb_hcd_unmap_urb_for_dma()`. (Pre-existing `vhci_cleanup_unlink_list()` has the same omission.)
   - `vhci_urb_enqueue()` (`vhci_hcd.c:835-840`) keeps IRQs disabled across `usb_hcd_giveback_urb()` (`spin_unlock(&vhci->lock)` inside `spin_lock_irqsave`), whereas `vhci_cleanup_unlink_list()` (`vhci_hcd.c:1008-1010`) and our new helper used `spin_unlock_irqrestore`. Splicing unlinked `vhci_priv` entries onto a local `LIST_HEAD` with `list_for_each_entry_safe()` in one pass and keeping IRQs disabled across `usb_hcd_giveback_urb()` fixes both the atomic-giveback contract and the `O(N * M)` `goto restart` rescan.
4. **`stub-rx-vhci 1/4` (`stub_rx.c` `stub_recv_cmd_unlink()`, `<sashiko-outbox-265923@kernel.org>`, Medium) — CONFIRMED (hardening improvement):**
   `kmalloc_objs(*urbs, nr_urbs, GFP_ATOMIC)` under `sdev->priv_lock` can fail under memory pressure on large split-SG requests and trigger `SDEV_EVENT_ERROR_MALLOC` (`SDEV_ST_ERROR`). Using a single-URB stack pointer when `nr_urbs == 1` (or refcounting `stub_priv`) avoids `GFP_ATOMIC` failure on the common path.
