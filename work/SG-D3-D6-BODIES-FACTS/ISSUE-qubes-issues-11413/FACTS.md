Context: this is a storage-isolation defect report for the Qubes OS developers, written to help them fix a missing configuration file in the installer. It contains no exploit code; the only effect shown is that qubes in one pool fail to start until another qube stops.

Form of the text (an edit of our own open issue on QubesOS/qubes-issues, filed with the Minor bug report (Markdown template); kind sec, priority low (title tag [sec:low] stays)):
- Exactly these six headings, in this order, and no others: ### Qubes OS release, ### Brief summary, ### Steps to reproduce, ### Expected behavior, ### Actual behavior, ### Additional information.
- Expected and Actual are one line each (Actual may add the decisive lines in a code block).
- Additional information points (workaround, cause, proposed fix PR, related items); it doesn't narrate. One bold `<details><summary><strong>Testing and verification</strong></summary>` fold at its end: one sentence on where it ran (fresh Qubes OS 4.3.2 install from the official ISO, Btrfs layout, in a virtual machine), the decisive observed lines given below, verbatim, and the proof page link. Full logs stay on the proof page.
- The last line of the body is exactly: Written with AI assistance: AI models found the problem, ran the steps on a fresh Qubes OS 4.3.2 install and wrote this text; no person re-ran them by hand.
- No model names in the body. No @mentions. Don't call anything by internal names (no lab or host names).
- This is a security issue: the Brief summary opens with the four grounds below, before any code name. Say plainly that only a denial of service on the added pool was shown.
- A fix is proposed by another contributor: QubesOS/qubes-anaconda-addon#31 (open, opened 16 Dec 2026). It creates an empty /etc/lvm/devices/system.devices at install time when the file is missing. That PR was not built or tested for this issue. Link it under Additional information as the proposed fix, without claiming it was tested.

Security grounds (all four, from evidence):
- Attacker: a compromised qube on the default Btrfs pool of a Btrfs install. It controls only the data on its own volumes, which can include LVM metadata.
- Boundary: dom0's LVM reads that qube-written metadata. Keeping LVM metadata that qubes write away from dom0's LVM is what the LVM devices file is for in R4.3 (QubesOS/qubes-issues#9421), and QSB-078 is the project's bulletin for this exposure (its setup (a), an LVM pool together with a non-LVM pool): https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt
- Precondition (uncommon): the non-default Btrfs install layout; the user later adds an LVM thin pool on a second disk (as in the secondary-storage guide) while LVM sees some volume group at the moment of `pvcreate` (one a qube wrote onto its volume, or an attached disk that already carries LVM); the attacker knows or guesses the name of the user's volume group.
- Shown, on a fresh Qubes OS 4.3.2 install from the official ISO (Btrfs layout, lvm2 2.03.25-4.fc41) in a virtual machine: while the qube runs, qubes in the added pool don't start and can't be created or resized; it works again when that qube stops. No access to other qubes' data was shown.

Facts:
- Why: the installer fills /etc/lvm/devices/system.devices with the devices where LVM is used, so a Btrfs install has no file. `pvcreate` creates the file only if it sees no volume group; otherwise it prints `Not creating system devices file due to existing VGs.` and the system stays without it.
- Steps:
  1. Install 4.3.2 with the Btrfs layout. /etc/lvm/devices/ has no system.devices.
  2. In a running qube, put LVM metadata (a volume group) on its own volume /dev/xvdc, as a qube may legitimately do for its own data. `sudo pvs` in dom0 now lists that qube's loop device, which shows that dom0's LVM reads it.
  3. Add a second disk as in the secondary-storage guide: cryptsetup luksFormat, cryptsetup open, pvcreate, vgcreate, lvcreate -T, qvm-pool add ... lvm_thin. pvcreate prints `Not creating system devices file due to existing VGs.`
  4. Create a qube in the new pool, start it and shut it down. That works.
  5. In the qube from step 2, give its volume group the same name as the one from step 3. Start the qube from step 4 twice (shut it down in between), or create another qube in that pool.
- Expected: dom0's LVM ignores disks that qubes control, as it does on an LVM install, and qubes in the second pool start.
- Actual (observed): `Multiple VGs found with the same name: skipping <vg>`; qubes in the second pool don't start and can't be created or resized until the other qube stops.
- Step 2 isn't needed when an attached disk already carries a volume group during step 3: the file isn't created then either (observed). With no volume group visible, pvcreate creates the file with only the new PV (observed).
- Workaround (tested in both orders and as a repair of a system that already has the pool): sudo lvmdevices --adddev /dev/mapper/luks-<uuid> next to pvcreate.
- The state that the proposed fix creates was tested: with an empty devices file present before the second pool is added, the same steps had no effect.
- Related: QubesOS/qubes-dist-upgrade#26 proposes a fix for a related case in the upgrade tool (its stage 5, on systems where it finds volume groups).
- Affected releases: R4.3 fresh installs with the Btrfs layout.
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/670b1371eb5669b50d7fdd4b291d1766f0369d12/proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/README.md
- Decisive lines for the fold (verbatim):
```
  Physical volume "/dev/mapper/ver-sec2-luks" successfully created.
  Not creating system devices file due to existing VGs.
ls: cannot access '/etc/lvm/devices/system.devices': No such file or directory
baseline lvmq start OK
-- guest writes colliding ver_secpool VG --
-- try 2: qvm-start again --
  Multiple VGs found with the same name: skipping ver_secpool
ARM1_TRY2 start rc=1
ARM1 extend rc=1
ARM1 create rc=1
-- stop colliding guest -> recovery check --
ARM1 recovery start rc=0
```
