# Responses to round 6, part C1 (dom0 notes, USB keyboard, OEMDRV, anti-evil-maid)

Three valid critiques: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. The revision is by Claude Opus 5.5.

## Blocking

1. Carbon and Astra, dom0 notes: "reads every qube volume once on a Btrfs install" and "each qube volume is a loop device". Accepted, fixed. On a Btrfs (file-reflink) install the volumes are files, attached as loop devices while the qube runs, and the test watched the three loop devices of one running qube. Now: "A full libblkid scan in dom0 opened each volume of the running qube once, on a Btrfs install, and cached what the qube wrote there." and "On a Btrfs install the volumes of a running qube are loop devices in dom0".
2. Astra, dom0 notes, section 1: "dracut and kernel-install read that one volume again on each run". Accepted, fixed: the sentence is removed; the corrected lead and the two table rows give the result (one open each, with the cache filled).
3. Astra, dom0 notes: "its copy of the dom0 root". Accepted, fixed: "the volume where it made the filesystem with the dom0 label and UUID".
4. Neon and Astra, OEMDRV: "four of them with a serial console" and "no serial output". Accepted, fixed. Run 5's serial log has `console=com1`, Xen output, the kernel version and a shell prompt (lines 5-6 and 153-162). The lead now says "In four of them the kernel console was the serial console.", row 5 says "not counted: no markers in the serial log", and the run-5 bullet says the log "holds Xen output, the kernel version and a shell prompt, but no marker counts".
5. Neon, AEM: `pr/boot2-screen.png` cited for sealing and sync. Accepted, fixed: the screenshot shows the unsealed secret, and the seal service finishing is in `pr/boot2.log` (lines 27 to 35, "Finished anti-evil-maid-seal.service"). The bullet now cites each for what it shows.
6. Neon, AEM: "Every case starts from an AEM stick whose label or files were changed by hand." Accepted, fixed: "The crafted cases start from ...".
7. Astra, OEMDRV: the console wording, the same point as 4.

## Non-blocking

Accepted and fixed:

- USB keyboard: the lead names the box ("Automatically accept USB keyboard") and says the test installed Qubes OS 4.3.2 from the official ISO in a VM; both "(screenshot 10)" references link the screenshot; "The `rpm` program was the Fedora 41 one"; "The first boot of each disk ran without an emulated IOMMU."
- OEMDRV: the cleft is gone ("The kickstart and the driver-update package each printed a marker line as uid 0 in the installer."); the sentence after the table that repeated row 4 is removed.
- AEM: "The VM booted without Xen or a DRTM launch."

Declined, with the reason:

- USB keyboard lead naming the unhidden USB controllers: the lead keeps the policy decision, which is what the issue is about; the option row and its key give the kernel option.
- OEMDRV: deleting "The precondition is such a volume attached when the installer boots.": the precondition is one of the four grounds a security record states.
- AEM: unfolding the two SHA-256 prefixes, and the tense and table-row parallelism: identifiers are folded on every page by the shared rule, and the tense follows the run being described.
- dom0 notes Files entry for `u25vb-vb08.txt`: the notes section above the list says which parts of that file are valid; the entry points there.
- Keep the shared decisions: no change.
