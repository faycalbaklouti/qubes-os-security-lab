# Responses, round 4

Who edited: the answers below were applied on 15 December, 10:30 to 11:45 UTC, by Claude Opus 5.5, the model the writer gate gave this session (Fable 5.2 and Fable 5.1 were not available). Round 4 itself judged the text written by Fable 5.2, Opus 5.5 and Fable 5.1.

State of round 4: GPT 6.3 Astra and Claude Opus 5.5 answered. Gemini 4 Neon's session never finished: the lane session that ran council.py stopped at 10:09 UTC after 20 provider errors in a row, and council.py stopped with it, so SUMMARY.md of round 4 was written by the author. Round 4 has two valid critiques and six blocking points.

Size of the Markdown part of the diff: 424 added lines in round 4, 453 now. The answers below add the three-condition check, the Anti Evil Maid entry condition, the sentence on the dracut configuration file, the verbatim step commands of the udev proof and the heading for source-only checks. The corrections of facts below add the rest.

## Corrections of facts found while checking the points

None of these was raised by a critic.

1. Script versions. The published copies of `cardseq.sh`, `labup.sh`, `phase.sh` and `u32-udevrule.sh` (udev proof), `phase.sh` (PCIe proof) and `labup.sh`, `phase.sh` and `u32-p255.sh` (SD card boot record) came from a snapshot taken at 11:42 UTC on 14 December. The arms from 11:48 UTC on ran later versions: the step logs print the output of the later `u32-udevrule.sh` and `u32-p255.sh` (three hash lines, `(no mmc rule)`), and the finder's session record has the edits at 11:44 and 11:47 UTC. The folders now carry the versions that ran those arms, scrubbed with the same replacements, and each README names the earlier forms that the stock runs used. The published README of the SD card boot record already described `u32-p255.sh` as the later version does ("checks that the stock file matches upstream").
2. The 120-partition card. `mkcards.sh` first built a blank image of it, on which dom0 saw no partitions at 10:18 UTC. The image behind the result was rebuilt by hand with one `sgdisk` call. The partition proof said `mkcards.sh` built it. It now says what happened, links the observation of the blank image (`logs/1018-c01-first-image/observe.txt`, new) and has the rebuild command with its output and the run's command line in `scripts/c01-rebuild-and-run.txt` (new, copied from the session record). The same record gives the run's settle timeout, 900 seconds, which the page had called unrecorded.
3. The fix-state claim "a draft for it kept the card out in one test boot" rested on the second pass's arm 2c, whose dom0 journal was not published; only the result line `dom0-normal` was. The journal is now `logs/run2/nohostonly-with-option-dom0-after-boot.txt` in the SD card boot record, unchanged (no replacement was needed). That README describes the boot in one sentence, its "Not covered" line says "beyond that one boot", and the advisory links the file.
4. The SD card boot record's "About these files" didn't declare the replacements `run 1`, `run 2`, `the lab host`, `labhost` and `buildhost`, which its files already carried. It now has the same replacement table as the other proofs.
5. qubes-issues#11407. The snapshot of 15 December, 09:56 UTC, shows no comments and both corrections in its text, but its Anti Evil Maid sentence doesn't say that the check runs only from the Anti Evil Maid entry. The advisory no longer says the issue has "the Anti Evil Maid reading above", and the audit notes say exactly what #11407 says. A precise wording for #11407 is a follow-up for the lane that owns the issue (in SUMMARY.md).

## anthropic/claude-opus-5-5

Blocking:

1. Anti Evil Maid limit: fixed. Impact now says "If you boot the Anti Evil Maid entry, a later check in the initramfs should stop the boot, because the card's root is not on an encrypted device. That check runs only from the Anti Evil Maid entry, so the other boot entries of a system with Anti Evil Maid are affected like any other system." "Am I affected?" says "If you boot the Anti Evil Maid entry, its check should stop that boot, as above." The audit notes' correction row says "When the Anti Evil Maid entry is booted, ...". Checked in qubes-antievilmaid at `c085d776`: `ConditionKernelCommandLine=aem.uuid` in `anti-evil-maid-check-mount-devs.service`, and `etc/grub.d/19_linux_xen_tboot` line 134 adds `aem.uuid=` to the AEM entry.
2. Internal audit ID in the file name: fixed. The page is now `docs/audits/sd-card-readers-pcie-hot-add-and-firewire-in-dom0-2026-12-14.md`, and both links point there. The brief prescribed `exp-u32-2026-12-14.md`, but nothing links that path yet (checked in the tracker, the judge queue and the lane summaries), the tracker's other audit pages have descriptive names, and the tracker never renames files later, so the name has to be right now. SUMMARY.md gives the documentation lanes the path.

Non-blocking:

1. Lowercase cells: fixed. The cells of the udev proof's Results and Files tables, the PCIe proof's Results table and all replacement tables start with a capital, except cells that start with an identifier or with `dom0`.
2. The `U32` tag: fixed. After the trace the advisory says "`U32` is the tag of this audit's test programs". Each proof's Files section says "Names that contain `u32` or `U32` are tags of this audit's test programs and card images", with "`VER` in such a name marks the second run" where run 2 files are present. This is a sentence under the table, not a table row, because the table lists replacements and these names were not replaced.
3. "The Anti Evil Maid secret is unsealed before that check ...": fixed, dropped.
4. "A qube was shown to get write access to the whole card, and no more than that": fixed. The lead already says "Another test showed that a qube gets write access to the whole card", so the grounds paragraph now says only "No run booted a card that a qube had written, and real hardware was not tested."
5. Cleft "That is why this page sits in this folder": fixed. "Because the whole chain was not shown, this advisory is in the hardening folder, although the route through a qube is within the Qubes security model."
6. Sample output away from its command: fixed. It now comes right after the commands.
7. "A kernel update rebuilds the initramfs.": fixed, deleted.
8. "packs" and "packed": fixed, "includes" and "included".
9. The log line in Verify: fixed. "Before the passphrase was typed, LVM in that image no longer found the `qubes_dom0` volume group on the card. After the unlock, dom0's own root started:"
10. Pseudo-cleft in the lead of the audit notes: fixed. "By the source, FireWire, Thunderbolt and CardBus controllers stay in dom0, which the open qubes-issues#2454 already tracks." USB4 is not in that sentence, because by the source dom0 hides it at boot with the installer default.
11. Hot-add sentence without a verdict: fixed. "..., so none of them got a dom0 driver." I didn't write "reach nothing in dom0 today", which claims more than the four devices tested.
12. Evidence tier at the end of the sentence: fixed. "By the source, Realtek readers with the `rtsx_pci` driver reach the same block driver and udev rules."
13. sys-usb sentence: fixed, with Astra's change folded in. "sys-usb didn't start in this test system, with or without the rule. In both journals that cover its start, qrexec couldn't reach it within 120 seconds: ..." The causal clause is gone.
14. "These lines open ...": fixed, "These lines are at the top of ...".
15. SD card checks repeated in the audit notes: fixed. The audit notes now summarize these checks in two short paragraphs and link the udev proof's table. The 120-partition result and normal use stay, as you proposed.
16. Model lines: fixed. One sentence on every page, the same finding attribution on all of them ("finding by Claude Opus 5.5 and Gemini 4 Neon", as in the published README), with the reviewers of rounds 2 to 4. The reviewers of round 5 are added once their reviews are complete.
17. spaCy: fixed. `style-check` now runs through its wrapper, which uses the spaCy environment on this host (spaCy 3.8.21 with `en_core_web_sm`). On all six pages: 0 failures. The remaining warnings and their reasons are in SUMMARY.md.

CHOICE: agreed on both. The clean checks link the proof, and the `U32` tag stays verbatim and is explained.

## openai/gpt-6.3-astra

Blocking:

1. "Your system is exposed if both of these hold" without the SD block driver: fixed. "Look at the image of the kernel you boot, normally the newest. Your system can boot a card's root at the next boot if all three of these hold:", followed by the reader, the missing devices file and `mmc_block.ko` as three items. Then: "If only the first two hold, that image can't read a card yet. A rebuild adds the driver once a card has been used since boot, for example at a kernel update, and the system is exposed from then on." The paragraph on the signed image stays.
2. "The commands change only the initramfs images in /boot": fixed. "The first command adds the file `/etc/dracut.conf.d/lvm-devices.conf`. dracut reads it at every rebuild, so the images of later kernel updates get the devices file too. The second command rebuilds the initramfs images in `/boot`. Neither changes the initramfs inside the signed unified image."
3. Records presented as instructions: fixed. The three proofs' "How to reproduce" sections are now "How the run was done" or "How the runs were done". They say that the scripts need the test setup and record the runs, and they give the commands as the step logs record them. The udev proof lists the commands of the rule arm and of the restore arm verbatim, in the order they ran, so the boot with the rule visibly comes before the stock file is restored. The partition proof gives the settle timeout of its run and the rebuild of its card. While checking this I found that some published scripts were not the versions that ran the later arms (correction 1).
4. Source-only controllers under "Checked and found clean": fixed. They have their own section, "Read in source only: FireWire, Thunderbolt, USB4 and CardBus", which opens with "The table says what the source shows. It is not a test result." The USB4 row now says only what the hide list does: "Hidden from dom0 at boot with the installer default, `rd.qubes.hide_all_usb`: the hide list then matches the `0c03` prefix".

Non-blocking:

1. Writable attachment in the attacker sentence: fixed. "A malicious qube can write such a card when the card is attached to it, because `qvm-block` attaches a card writable unless `--ro` is given." `--ro` is the read-only option of `qvm-device` in qubes-core-admin-client.
2. The editorial folder sentence: fixed (Opus, non-blocking 5). One clause on the folder stays, because the folder and the `sec:mid` tag would otherwise look contradictory (round 3, Opus, non-blocking 15).
3. Inference kept apart from what the init did: fixed. "Code in that position controls dom0 for that boot, and with it every qube and the data on the unlocked disk. ... The test init didn't take over a qube and didn't continue the boot."
4. "this is the only step that helps": fixed. "Of the two workarounds here, only this one applies to the signed unified image."
5. "a different model family drove it": fixed, removed. "The second pass ran in a separate test system with its own card images and test programs."
6. "makes dom0 ignore the contents of cards": fixed in both places: "a udev rule that stops udev in dom0 from probing what is on SD cards" and "One udev rule stops udev in dom0 from probing cards in removable slots".
7. Lowercase cells and the causal sys-usb clause: fixed (Opus, non-blocking 1 and 13).
8. PCIe title: fixed. "dom0 did not enumerate four hot-added PCIe devices (Qubes OS 4.3.2)".
9. Partition proof wording: fixed. "On systems with a USB qube, that qube handles USB disks." and "Only the 120-partition test produced a result."
10. File name: fixed (Opus, blocking 2). The published proof README, its workaround anchor and the short excerpts stay reused, as you proposed.

CHOICE: n/a.

## ai-gateway/gemini/gemini-4-neon

No answer: its session was stopped together with the lane before it wrote one. Round 5 runs on the revised text.
