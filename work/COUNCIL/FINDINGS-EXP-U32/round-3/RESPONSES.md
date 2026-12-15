# Responses, round 3

Who edited: the answers to this round were applied in three parts, by the model of each message in this lane's transcript. On 14 December, 22:10 to 22:13 UTC, Claude Fable 5.2 (the session had returned to it through the gateway route after its Opus fallback) made the advisory edits (grounds table, folder clause, Impact, "Am I affected?", workaround) and the edits of `fix3.py` (model lines, table cells, the udev proof's title, the three sentence rewrites). At 22:20 UTC Claude Opus 5.5 (the refusal fallback again) made the edits of `fix4.py` (environment sentences, heavy subjects, tenses, pronouns, scope precision). Both are listed below as "fixed (14 Dec)". On 15 December Claude Fable 5.1 (the model this lane runs on since the writer gate switched from Fable 5.2) made the edits listed as "fixed (15 Dec)", checked the two new claims of 14 December against the records, and wrote this file.

Sizes: the advisory grew from 1,546 to 1,728 words (the unified-image paragraph, the timing failure, the reasons before the workaround commands), the audit notes from 1,935 to 1,965, the other pages by less than ten words each. The reasons are in the answers below.

Two facts changed since round 3, outside the critics' points:

1. The proof folder `proofs/QubesOS__qubes-issues__11407-sd-card/` was published in the tracker on 14 December, 22:50 UTC, by the lane that edits QubesOS/qubes-issues#11407, with its own README. The 48 raw files are the same as mine (one log line differs, see 2). So my copy of that folder, README included, is withdrawn: the patch reuses the published folder, and the advisory and the audit notes link to its README. The advisory's anchor now points at that README's `Workaround` section. The published README covers everything the advisory cites: both runs, the no-hostonly boot and the draft of #255, the qube's write access, the Anti Evil Maid reading, the workaround commands, the setup with KSM.
2. One line of the published `logs/run2/p255-build-and-boot.log` still carried an internal lane name. The patch replaces it with `#255 draft` (the same replacement my copy had) and adds one sentence to the published README's "About these files" so the replacement is declared; its model line gets Claude Fable 5.1 for that sentence.
3. QubesOS/qubes-issues#11407 was edited on 14 December, 23:40 UTC (snapshot of 15 December, 07:54 UTC). Its title and text now cover the SD card route and say that the Anti Evil Maid source shows a later check that should stop the boot. The audit notes and the advisory's fix state follow that (Opus, non-blocking 8).

## ai-gateway/gemini/gemini-4-neon

Blocking:

1. Environment contradiction and missing host and KSM disclosure for the workaround-commands run; "second install"; the cleanup note: fixed (14 Dec, completed 15 Dec). The audit notes' "What was audited" table now lists the workaround test's kernel (`6.18.66-2.qubes.fc41`), and the environment paragraph says that all live results come from Qubes OS 4.3.2 in QEMU/KVM guests, that the workaround commands ran on a separate install, and that KSM was on in the KVM host of each run. The advisory says "a separate test install". The proof README that carried my "second install" sentence is withdrawn (fact 1 above); the published README says "a second Qubes OS 4.3.2 install on the same KVM host" under "Workaround" and "KSM was on in the KVM host" under "Environment", which agrees with the audit notes. The host facts were checked on 15 December: the run's log names the dom0 boot id `67a87fa9…`; that lane's notes place the run on the standing lab dom0 of the KVM host whose boot id `f5499e3c…` is the `host_boot_id` in run 1's phase logs (`logs/phase-stock2.log`, `logs/phase-chain4.log`); that host reports `ksm/run = 1`. The cleanup: `scripts/workaround-check.sh` removes `/etc/dracut.conf.d/lvm-devices.conf` in its restore step, and the log ends with "every file in /boot has the sha256 it had before; files in /etc/dracut.conf.d: 0". The published README says "The script then put `/boot` back as it was"; the removal of the added file is visible in the script and the log, and I don't edit that lane's sentence beyond the declared replacement.

Non-blocking:

1. Internal audit ID in the file name `docs/audits/exp-u32-2026-12-14.md`: unchanged, deferred to the orchestrator as in round 2 (the brief prescribes the path; sibling audit pages use the same pattern; the body prose has no ID). Listed as a follow-up in SUMMARY.md with the two links to update.
2. Fronted frame in the partition proof's first sentence: fixed (14 Dec). "An SD card with 120 partitions kept dom0's udev queue busy for about 11 minutes in one emulated test, and udev killed some of its workers along the way."
3. Over-35-word sentence in the advisory lead: fixed (14 Dec), split into two sentences.
4. Heavy subjects: fixed (14 Dec). Advisory: "A second way is to add dom0's LVM devices file to the initramfs." / "In the boot tests, the fix below put the same file into the image. That image refused the card ..." / "Another test kept the card out of the boot with a udev rule ...". Audit notes: "dom0 booted the root file system of an SD card left in a PCI card reader, in two emulated tests." / "This audit found no blacklist for these modules in the source repositories it searched. It did not check how far FireWire DMA reaches under the Xen IOMMU."
5. Bare `Qubes` in the PCIe proof: fixed (14 Dec), "Qubes OS hides network and USB controllers from dom0 once, early at boot."
6. Tenses: fixed (14 Dec). The clean-check rows of the audit notes and the automount row of the udev proof are in the past tense ("listed", "logged", "was mounted", "worked"); the sys-usb note reads "so the rule did not cause it"; the precondition reads "once a card has been used since boot".
7. Pronouns: fixed (14 Dec). Advisory: "None of this is an official Qubes Security Bulletin. The SD card is a second route to ..." and "That is why this page sits in this folder ...". Udev proof: "In the tests, udev assembled a RAID array from the card, and Qubes OS offered that array to qubes. udev also registered ..." and the sys-usb section opens "Handing the reader to sys-usb is what #2055 asks for". The "both changed files" sentence was in my SD card README, which is withdrawn; the published README names the installed files in the sentence before ("The installed files are in `files/`"), and I leave that lane's text as it is.
8. Scope precision: fixed (14 Dec). "The no-hostonly image built in the tests had it too" replaces "always has it", and "Am I affected?" has a paragraph on the signed unified image (Opus, blocking 1).

## anthropic/claude-opus-5-5

Blocking:

1. "Am I affected?" could give people who boot the signed unified image a false all-clear: fixed (14 Dec, links checked 15 Dec). A paragraph under the exposure rule says that the commands don't cover the signed unified image, how to tell (`ls /boot/uki-xen-signed-*.efi` finds a file and the GRUB entry's name contains "with Unified Xen"), that its initramfs is built with `dracut --no-hostonly` (spec file at commit `72758f9`, line 47; the entry names are in `25_unified_xen_linux`, lines 107 and 110 of the same repository), that a no-hostonly image built in dom0 had the SD block driver and no devices file and booted the card's root, and that the signed image itself was not booted. The workaround's first step ends "If you boot the signed unified image, this is the only step that helps."

Non-blocking:

1. Model line against the independence claim: fixed (14 Dec). All pages now say "finding by Claude Opus 5.5 (Gemini 4 Neon answered some turns), verification by Gemini 4 Neon", and the audit notes say "a different model family drove it" about the second pass.
2. "Neither was tried": fixed (14 Dec), "Neither taking over qubes nor continuing the boot was tried."
3. The timing failure: fixed (14 Dec), one sentence added to Impact: "In one test boot, typing the passphrase while the card was still being detected stopped the boot in the emergency shell."
4. The reason for taking every card out before the commands: fixed (14 Dec), "By the dracut source, a card that carries the LUKS UUID of dom0 could make the rebuild leave dom0's `crypttab` entry out of the image."
5. Two attackers in the grounds table: fixed (14 Dec). The Attacker cell names only the compromised qube; the physical-access sentence sits below the table.
6. "reaches more code in dom0 than file system probing": fixed (14 Dec), "the card reaches RAID and Btrfs code in dom0, not just the file system probe, but no break was shown."
7. "Refuted, by reading the source.": fixed (14 Dec), "Contradicted by the source."
8. The sentence about the #11407 text going stale: fixed (15 Dec), the other way round. The edit of #11407 landed on 14 December, 23:40 UTC. The audit notes now say: "The text of qubes-issues#11407 got the same correction on 14 December. It now says that the Anti Evil Maid source shows a later check that should stop this boot." The advisory's fix state is dated to the snapshot of 15 December, 07:54 UTC, and its #11407 row says the text has covered the SD card route since 14 December. Both pages say the issue was opened for a second internal disk and has covered the card since 14 December.
9. "The tester typed it again": fixed (14 Dec) in my SD card README, which is now withdrawn (fact 1). The published README's sentence ("It was typed again at the waiting prompt") is that lane's text and stays.
10. "a file test that dracut uses": fixed (14 Dec), "That run also checked how dracut decides whether a hostonly image needs dom0's LUKS entry."
11. The evidence tier tacked on mid-sentence in the partition proof: fixed (14 Dec), "Reading the rules shows that this script still runs with the udev rule of the SD card hardening note: ..."
12. "Qubes hides" in the PCIe proof: fixed (14 Dec), "Qubes OS hides".
13. Lowercase table cells: fixed (14 Dec) in the audit notes and the udev proof.
14. The udev proof's title: fixed (14 Dec), "dom0 acts on the contents of an SD card in a PCI card reader, and a udev rule stops that (QubesOS/qubes-issues#2055)".
15. The advisory folder against the `sec:mid` tag: fixed (14 Dec), "That is why this page sits in this folder, and not because the route through a qube is outside the Qubes security model."
16. The audit file name: unchanged, deferred (Neon, non-blocking 1).

## openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-carbon

Both returned only an intent line and no sections, so neither review was done. Round 3 had two valid critiques, one of them from another family than the author's; round 4 runs on the revised text with the same context.

CHOICE: n/a (the artifact offers no options).
