# The dom0 "live mode" forum guide promises that a reboot removes an attacker from dom0, and its own setup doesn't give that

The forum guide "Qubes OS live mode. dom0 in RAM. Non-persistent Boot. RAM-Wipe. Protection against forensics." ([forum topic 38868](https://forum.qubes-os.org/t/38868)) says that an attacker in dom0 can't make persistent changes, and that a reboot wipes the attacker out. That doesn't hold for an attacker with root in dom0. Qube storage persists, and root can remount the disk beneath dom0's root filesystem read-write. No new attack is claimed: root in dom0 already controls the whole system. The promised protection could lead a reader to skip a reinstall after a suspected dom0 compromise.

## What the guide says

From the first post, as fetched on 14 December 2026:

> Even if a genius attacker gets into dom0, he won't be able to make any persistent changes because your **root is mounted read‑only**, and a **reboot will wipe out the attacker**!

## Why it doesn't hold

Sources: the guide and [`anti-forensic.sh` at commit `6fc59363`](https://github.com/nullnullseven/qubes-antiforensic-modes/blob/6fc593636d68ac85f306b260d2e28a668dcf1812/anti-forensic.sh).

| What the guide relies on | What still persists | Source |
|---|---|---|
| The live modes keep dom0's root filesystem in RAM | Templates and qubes in the default `vm-pool` keep their changes. The guide says so itself: "vm-pool = persistent mode (even if dom0 in amnesic mode!)". Their volumes are block devices of dom0, so root in dom0 can change them, and the next boot starts the qubes from the changed volumes. | the guide's first post |
| The disk under the overlay is mounted read-only | A read-only mount is a mount option, not a read-only device. Root can mount it read-write again, or open the logical volume directly. | the script, lines 305-307 |
| `/boot` and the GRUB configuration get the immutable flag in the live modes | Root can clear that flag. The script's own persistent mode does so. | the script, lines 211-215 |

Live modes discard accidental changes to dom0's root filesystem. Qubes in the `varlibqubes` pool lose their changes at shutdown.

## What the reader also gives up

Running the script means trusting its author with dom0, like any other code run there. It changes `/etc/grub.d/40_custom`, adds dracut modules and can resize dom0's root volume. The guide asks for a backup first, but it doesn't mention this trust.

## A suggested correction for the guide

"Changes to dom0's root filesystem during a live session are discarded at reboot. This does not protect against an attacker who already has root in dom0: they can mount the disk read-write again or change templates in vm-pool, which stay persistent."

## How this was checked

The guide and the script at commit `6fc593636d68ac85f306b260d2e28a668dcf1812` were read on 14 December 2026. The script was not installed or booted, because it rewrites dom0's boot path and needs a reboot into each mode. The guide was then rank 27 of the forum's guides by views (12,000 views). Its first post was last edited on 19 September 2026.

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5, review of the text by GPT 6.3 Astra.

Written with AI assistance.
