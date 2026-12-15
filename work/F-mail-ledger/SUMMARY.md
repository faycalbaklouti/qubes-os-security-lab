# Lane F: mailing-list ledger (12 Dec 2026, ~07:00 UTC)

Read-only. No mail sent, hydroxide and the watchers left alone. IMAP was opened with `EXAMINE` and `BODY.PEEK` only.

## Needs an answer (for the monitor session)

1. **Tu Dinh (win-pv maintainer, Vates), 11 Dec 20:53 UTC**, reply to `[RFC PATCH 0/2] xencrsh`. He says Windows frontends aren't security-supported against a malicious backend, the patches can't be taken without S-o-b, and "I can rewrite Fix 2 using only your description." Nobody has replied. A short "yes, please go ahead, thanks" closes it. The later v2 of patch 1 (02:10 UTC) was a new thread, not a reply to him.
2. Nothing else is open. The netdev-bot question on xen-netback 1/2 was answered at 06:06 UTC and the answer is on lore. Simon Gaiser's credit question (2 Dec) was answered the same day. Roger Pau Monné's two blkback replies need nothing more.

## Replies that report bugs in our patches

The sashiko-bot reviewed usbip v1 (4 mails, 05:07 to 05:12 UTC). It found two real bugs in patch 2/4: `urb->dev` is NULL on USBIP_VUDC, and `prev_end` used `act` instead of `len` on CMD_SUBMIT. It also flagged wrong `Fixes:` tags on all four patches. **All of these are fixed in v2** (cover letter "Changes in v2"; the harness fails on v1 and passes on v2). The missing S-o-b it flags is by design.

## Archive status

| Thread | Archived |
|---|---|
| usbip v1 (5), evtchn (3), netback (2 + our bot reply), 3 Xen hypervisor RFCs, 5 xenstored RFCs, xenconsoled | Yes, on lore. Several sat about 8 h before appearing. |
| **usbip v2 (5), sent 05:36 UTC** | **Not on lore yet** at 06:56 UTC. Proton has held kernel.org mail for up to 8 h before. Don't resend; check lore later. |
| xencrsh v1 (3) and v2 1/2 on win-pv-devel | **No.** Only Tu Dinh's reply is archived. He quotes our cover, so the Cc'd maintainers got it. Probably held for list moderation. |
| GRUB Multiboot RFC on grub-devel | **No**, not in the Dec index yet. Daniel Kiper was Cc'd directly. |
| Perf session: libxenvchan RFC, blkback series | Yes. The blkback cover is on lore 3 times because of resends and held copies, and `konrad.wilk@oracle.com` bounces. |

The security teams have not replied to anything: no reply from security@xenproject.org to the 2 Dec and five 10 Dec reports, and none from security@qubes-os.org to the two 10 Dec reports. The Xen hypervisor fixes (ioreq, MMIO straddle, pt_irq) were then also posted publicly to xen-devel on 11 Dec. XSA-533, -534 and -536..541 are embargoed until 15 Dec with unknown titles, so we can't tell whether any of them covers these.

## Unsent list-bound fixes (details in `unsent-fixes.md`)

- **Withheld on purpose:** anything already fixed upstream (XSA-542..548 and others); all QEMU items (`llm-usage.rst`); xenstored `fdopen` hygiene; xenvif ring bounds (probably superseded by Tu Dinh's 2 Dec XenVif series); Qubes-only patches.
- **Still unsent, with no recorded reason except "source/model evidence only":**
  - About 27 Linux Xen-driver patches: netfront, blkfront, vhci, gntalloc, gntdev, evtchn `kfree_rcu`, privcmd, pciback, scsiback, xenbus, blkback, and the remaining usbip stub_rx/vhci patches. Several need splitting or a rebase.
  - Xenstored `03`, the connection reset UAF bundle. It must be split first, and the five mailed xenstored RFCs were built on top of it.
  - 8 in-boundary Xen model-only fixes. Per Xen policy these go to security@xenproject.org, not xen-devel.
  - About 22 out-of-boundary Xen boot/IOMMU/decompressor hardening patches. Among them, `p1/0016` (MTRR save) is a real functional bug.
  - `libxl-qmp-01`.
  - GRUB `kern/xen/cmdline.c` OOM fix.
  - xeniface WMI bounds and the `s7` pvdrivers patches.

## Tracker inconsistency (proposed edit, not applied)

The manifest heading says "13 threads, 22 emails", but its table lists 14 threads and 23 emails. It also leaves out the GRUB RFC (12 Dec), usbip v2 (12 Dec, 5 mails), our netdev-bot answer, and the perf session's libxenvchan RFC.

## Files

- `mail-ledger.json`: each thread and message with Message-ID, date, archive URL and first-seen time, and replies (who, when, gist, bot or not, asks us or not, status). Also private security-team mail and inbox noise.
- `unsent-fixes.md`: list-bound fixes that were mailed, withheld with a reason, or still unsent, each with a recommended action.
- Evidence tier: archive lookups and mailbox reads only. Upstream "fixed/open" states are copied from the tracker's 10 to 12 Dec re-checks and were not re-verified today.
