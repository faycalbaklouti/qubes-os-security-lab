# Finding 07 (forum guide, tracker-only): the dom0 "live mode" guide says an attacker in dom0 cannot make persistent changes; its own setup leaves the qubes' storage and the disk writable to dom0 root

**Guide:** "Qubes OS live mode. dom0 in RAM. Non-persistent Boot. RAM-Wipe. Protection against forensics. ...", <https://forum.qubes-os.org/t/38868>, rank 27 in the guides category by views (12,000 views on 14 Dec 2026), first post last edited 2026-09-19. Script: `github.com/nullnullseven/qubes-antiforensic-modes`, read at commit `6fc5936` ("Update README with bashrc theme and images").
**Evidence tier:** source reading of the guide and the script. The script was not installed or booted in a lab: it rewrites dom0's boot path (dracut modules, GRUB entries) and needs a reboot into each mode.

No new attack is claimed. dom0 compromise is total compromise in Qubes; the problem is a protection the guide promises that its setup does not give, which can lead a reader to skip a reinstall after a suspected dom0 compromise. Forum items are tracker-only; the user decides whether to post.

## What the guide says

"Even if a genius attacker gets into dom0, he won't be able to make any persistent changes because your **root is mounted read-only**, and a **reboot will wipe out the attacker**!" (first post, line 49 of the fetched text), and "It protects system from any hacker or malware attacks!".

## Why it does not hold

All of these follow from the guide's own text and the script, with no extra assumption beyond "the attacker has root in dom0", which is the case the sentence talks about:

| What the guide relies on | What dom0 root can still do | Source |
|---|---|---|
| "vm-pool = persistent mode (even if dom0 in amnesic mode!)" | write any template's or qube's volume in `vm-pool` (they are dom0 block devices); the next boot starts those qubes from the changed volumes | guide, lines 127-128 and 102 ("Your appVMs / Templates in default vm-pool will act like templates: make persistent changes there") |
| the physical root is mounted read-only under the overlay (`mount -o remount,ro /sysroot`, then `mount --bind /sysroot /live/image`, visible in the running system as `/live/image`) | `mount -o remount,rw /live/image` (a read-only mount option, not a read-only device), or open the root LV directly | `anti-forensic.sh`, the encrypted-overlay dracut module text (lines 300-330 of the script) |
| `chattr +i /boot` and `/boot/grub2/grub.cfg` in live modes | `chattr -i` (root has `CAP_LINUX_IMMUTABLE`); the script's own `harden.sh` runs `chattr -i` in the persistent mode | `anti-forensic.sh` lines 211-215 |
| "dom0 updates disabled in live modes" | install or change anything on the persistent root or `/boot` after the remount above | guide, list under "Don't worry about installing these modes" |

So the modes do keep changes to dom0's own root filesystem from persisting **by accident** (the guide's use for experiments and beginners is fine), and `varlibqubes` qubes do lose their changes at shutdown. They do not stop a deliberate attacker with dom0 root from persisting.

## What the reader gives up

Running the script itself means trusting its author with dom0 (it rewrites `/etc/grub.d/40_custom`, adds dracut modules, resizes the dom0 root when there is free space). The guide asks for a backup first; it does not say the script has the same trust as any other code run in dom0.

## Suggested correction for the guide

Replace the sentence with something like: "Changes to dom0's root filesystem made during a live session are discarded at reboot. This does not protect against an attacker who already has root in dom0: they can remount the disk read-write or change templates in vm-pool, which stay persistent." Optional: point to the Qubes docs on recovering from a suspected dom0 compromise (reinstall).

---

Lab host names, internal paths and test-qube names in this folder were replaced with neutral ones (`test-...`, `<workdir>`, `other-lab-qube`); nothing else in the logs was changed.
