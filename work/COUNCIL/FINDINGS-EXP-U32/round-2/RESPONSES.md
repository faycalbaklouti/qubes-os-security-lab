# Responses, round 2

From 21:07 UTC this lane runs on Claude Opus 5.5, because Claude Fable 5.2 declined a turn. All edits answering this round were made by Claude Opus 5.5, and the pages' model lines now say "text by Claude Fable 5.2 and Claude Opus 5.5". Outcomes: fixed (in the page named), rejected (with the reason and evidence), or out of scope (recorded as a follow-up in SUMMARY.md). The prose only grew where a critic asked for a limit or a missing fact: 8,203 words before, 8,810 after (advisory +232, SD card proof +215 with a new evidence section, audit notes +97).

Two changes in this round came from the author, not from a critic. The lane that prepares the #11407 issue edit ran the advisory's workaround commands on a second test install at 20:00 UTC; its three files are now in the SD card proof folder (byte-identical) with a short section that quotes the decisive lines. The audit notes now quote what the #11407 text actually says about Anti Evil Maid ("someone with brief physical access on an Anti Evil Maid setup").

## openai/gpt-6.3-astra

Blocking:

1. "You are affected if both of these hold": fixed in the advisory. The rule now says the system is "exposed" when dom0 drives the reader and the image of the booted kernel lacks the devices file. It then names what an attack still needs (a `qubes_dom0` card in the slot at boot) and that Anti Evil Maid should stop it. The second command now checks every image in `/boot`, because the next boot can use a newer one.
2. Workaround and Verify: fixed. Taking the card out stays the first and tested workaround. The `dracut.conf.d` form now says before its commands that no image built this way was booted, and it cites the new evidence that the commands put the file into all three images on a second test install. "Verify" is now "Verify the image" and says it shows only that the file is in the image. The console line is attributed to the image that got the file from #255.
3. "and so over every qube and the decrypted data": fixed. What was shown is stated in the past tense (root in dom0 with the disk unlocked; the LVM label was read). The consequence now uses "would", and the page says it was not tried.
4. "In both runs the card was ignored with it": fixed. The first run used the commit of #255. The second used a draft with the same hostonly change, and the fix table says so.
5. "No result here depends on timing or memory accounting": fixed on all pages. They now say that none of the results is a timing or memory measurement. The SD card proof and the audit notes also say that the order of card detection and disk unlock changed one boot. The emergency-shell attempt now sits next to the result it belongs to.
6. Audit lead ("reached nothing in dom0", "add nothing to an issue"): fixed. It now says that dom0 did not enumerate four PCIe devices hot-added in a test, and that FireWire, Thunderbolt, USB4 and CardBus were read in source only, and what the source shows is the subject of an open upstream issue. The PCIe proof now says "so it doesn't enumerate a device that appears in a slot".
7. Finding 3 ("keeps ... busy", "which this setup inflates", "doesn't depend on the reader"): fixed in part. The titles and leads now say "in one (emulated) test" in the past tense. Both unsupported claims are gone, and the pages say "No security impact was shown" and that the duration on real hardware is unknown. Kept: the measured duration (684 s from the monitor timestamps) and the counts, with the KSM note, because they are what the run recorded.

Non-blocking:

1. "Three limits belong to the last row", "The route through a qube is the reason for this page": fixed (the first removed, the second merged into the rating sentence).
2. Precondition "a rebuild packs it if a card was used since dom0 booted": kept in substance and reworded ("A rebuild adds it once a card was used since boot, even after the card is removed"). Run 2 shows it: the slot was checked empty while `mmc_block` was still loaded, and the rebuilt image contained it (`logs/run2/empty-slot-rebuild-and-boot.log`). USB sentence: fixed ("so the card doesn't reach dom0's initramfs").
3. The udev rule beside the fix table: fixed ("It is an experiment, not a workaround", with the setups it breaks).
4. Audit lead and process sentences: fixed. The lead opens with the SD card result, and the sentence on our submission policy is gone. Kept "Where the two passes disagreed, the second verdict stands": the task requires the page to say where the verifier's verdict replaced the finder's.
5. "Widened", "Downgraded to a tracker note": fixed ("Corrected. ...", "Corrected to hardening only. ...").
6. "It was tested in three arms" and the 120-partition row: fixed. The text now says what the tests compared, results and cost are in separate paragraphs, the row links finding 3's proof, and the logs sentence names both proofs.
7. "None of this is new": fixed (removed). Kept "QEMU emulates none of these controllers", which says why nothing was run.
8. "Run and arm", the run 2 section and the emergency shell: fixed ("Run and case"; section "Run 2: the no-hostonly image and the draft of #255"; the emergency-shell attempt moved next to the no-hostonly result).
9. "One udev rule stops all of it", "The boot was repeated as well": fixed. `logs/phase-chain4.log` confirms the order (stock rule restored 12:19, #255 applied and booted, #255 reverted, boot with the card's root at 12:54). The README now says that this later boot, with all stock files restored, is in the SD card boot record.
10. "Another model repeated the three arms", the dracut sentence and the sys-usb heading: fixed ("An independent second run repeated the comparison"; "The dracut 103 source suggests ..."; heading "Giving the reader to sys-usb instead").
11. PCIe "A control run shows what that protects against", "only root in dom0 can cause that": fixed ("After a manual bus rescan by root in dom0, all four devices got dom0 drivers. That rescan is the control of this test."; "such a rescan needs root in dom0").
12. Partition proof wording: fixed (`lsblk` opening device nodes, `lsblk` per partition, "did not reproduce it", and the timeout sentence with the measured 684 s).
13. "arm" in all proofs: fixed in the prose. File paths and quoted traces are unchanged.

CHOICE: agreed.

## anthropic/claude-opus-5-5

Blocking:

1. The file name `docs/audits/exp-u32-2026-12-14.md` carries an internal audit ID: rejected for this lane, and listed as a follow-up in SUMMARY.md. The task brief prescribes this exact path, and the sibling findings lanes use the same pattern (for example `docs/audits/exp-u33-2026-12-14.md`). The page text doesn't use the ID. A consistent rename of all audit notes pages before the first push is the orchestrator's decision.
2. "Am I affected?" tells some exposed readers they are safe: fixed. The rule now turns on the missing devices file. `mmc_block.ko` decides only whether the next boot is exposed now; without it, a rebuild after any card use adds the driver. After the `lsblk` hint, the page says that inserting a card loads the driver, so the devices file should be added afterwards.

Non-blocking:

1. "the built-in reader": fixed. The advisory title and both proof titles now say "a PCI card reader".
2. The folder sentence: fixed (merged into the limits paragraph).
3. "Three limits belong to the last row": fixed (removed).
4. Precondition cell: fixed (split as suggested).
5. The devices file may be missing: fixed ("This needs the file in dom0: if `ls /etc/lvm/devices/system.devices` finds no such file, only the first step applies.").
6. The Anti Evil Maid secret: fixed (sentence added to the Impact section).
7. Fix state time: fixed (20:22 UTC; #11407 and #255 are unchanged in that snapshot).
8. The audit's process sentence: fixed by removing it. The suggested reason ("no user has reported them") is rejected: finding 2's area has a user report, QubesOS/qubes-issues#2055. The page now says only that both findings have no demonstrated security impact and were not reported upstream.
9. USB4 missing from the lead: fixed.
10. The two-sentence model line: kept, and now used on all six pages. As one sentence the line exceeds the 35-word limit of the style check (S6); split, it still lists every step and model.
11. "So the work grows with the square of the partition count": fixed ("Reading the script shows that ...").
12. 690 against 684 seconds: fixed (684).
13. 45 against 56 seconds: fixed (step 2 says the second record was taken 56 seconds after the hot-add).
14. The usbguard lines: fixed (removed from the excerpt; they stay in the log).
15. "Files" heading: fixed in the PCIe and partition proofs.
16. The `U32` markers and the `run 1` placeholder: fixed (one sentence explains the `U32-` and `U32VER-` markers; the replacement row says the placeholder is the run that the page calls run 1).

CHOICE: agreed.

## ai-gateway/gemini/gemini-4-neon

Blocking:

1. The advisory fails `style-check --sec` ("missing: what was shown"): fixed. I had run the check without `--sec`. The opening paragraph now states what was shown ("Two test runs on Qubes OS 4.3.2 in QEMU/KVM showed the boot with a harmless test init on the card, and another test showed a qube with write access to the whole card") and what the attacker controls ("A malicious qube that has the card attached controls what is on it"). `style-check --kind issue --sec` now gives 0 failures and 0 warnings. The `qvm-block` clause is narrowed: "A card attached with `qvm-block` is writable unless it is attached read-only."
2. Internal ID in the file name, the process sentence and the routing row: the file name is rejected for this lane, as in the answer to Opus (the task brief prescribes `docs/audits/exp-u32-2026-12-14.md`; listed as a follow-up in SUMMARY.md). The process sentence was already removed. The routing row is fixed by removing it: the finder had already rated finding 2 as hardening (its SUMMARY.md row 02: "hardening (`existing-issue` #2055)"), so the only change was where the finding goes, which is not a corrected technical claim. The Findings table still says "hardening only" and "Not sent upstream".
3. Published commit against draft: fixed. The fix-state row says the first run used the commit of #255 and the second a draft with the same hostonly change. Rows 5 to 7 of the SD card proof table now read "2, draft of #255, ...".
4. Workaround safety and scope: fixed. The workaround now says to take every card out of the slot before running the commands, and that they change only the images in `/boot`, not the initramfs of the signed unified image. The devices-file check was added in the answer to Opus.
5. Kernel-update row and the source-only table: fixed. `logs/stock-kernel-update.txt` has an empty "opened a card device node" section and lists the storage tools that ran, none of which names the card. The row now says that an audit watch on the device nodes saw no open and that tools such as `vgs` and `blkid` didn't name the card. Below the FireWire table, the page now cites the dom0 kernel configuration in the baseline record (`CONFIG_FIREWIRE_SBP2=m`, `CONFIG_CARDBUS=y`; also checked `CONFIG_FIREWIRE_OHCI=m`, `CONFIG_YENTA=m`). It says that a search of the 204 audited repositories found no blacklist for these modules, and that the reach of FireWire DMA under the Xen IOMMU was not checked. The Thunderbolt row now says that other PCIe devices of a dock present at power-on stay in dom0, which follows from the hide-list pattern `0(2|c03)`.
6. The tier of the udev-rule claim in the partition proof: fixed. The sentence now says the script still runs with the rule "by reading the rules", that `qvm-block` still offered every card and its partitions with the rule in the finding 2 tests, and that a card with 120 partitions was not tried with the rule. The heading was already changed to "The second run did not reproduce it".

Non-blocking:

1. The two-sentence model line: kept, as in the answer to Opus (S6). All three critics of this round returned valid answers, so the "review by" list (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5) matches the record.
2. Possessive chains (W12): fixed where one sentence had two: the boundary and "what was shown" cells of the advisory, the finding 2 title row of the audit notes, "the LVM devices file", "Mounts and swap of dom0", "the stock image of run 1". Table cells with one `'s` each are kept.
3. Heavy subjects (S2, W2): fixed ("An attack through physical access alone ...", "USB readers and Anti Evil Maid were only checked in the source", "So Qubes OS hides network and USB controllers only at boot", "as each of their rebuild logs records", "Qubes OS offers block devices to qubes through a rule that doesn't need the probe"). "The chain from a qube to the boot" and the PCIe lead were already rewritten.
4. Pronouns and agentless retry (W7, S3): fixed ("dom0 starts the card's root", "describe the rule", the rebuild-log sentence, "doesn't need the probe", and "The tester typed it again at the waiting prompt 23 minutes later", which `logs/revert-NOTE.txt` records as a manual retype at 13:27:53 UTC).
5. Bare "Qubes" and formatting: fixed ("Qubes OS" in the three places, sys-usb without backticks, no space before `#` in the two fix-table links).
6. Tenses and precision: fixed (the Results table of the finding 2 proof is now in the past tense; the sys-usb sentence says both failures were the same qrexec timeout with and without the rule; "at cards that carried those UUIDs"; the snapshot time stays because it is exact; the usbguard lines were removed; Files headings were added).

CHOICE: n/a.
