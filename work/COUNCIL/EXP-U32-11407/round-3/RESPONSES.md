# EXP-U32-11407, round 3 (prose): responses by the author (anthropic/claude-opus-5-5)

Critics: openai/gpt-6.3-astra (2 blocking), ai-gateway/gemini/gemini-4-neon (2), ai-gateway/gemini/gemini-4-carbon (2); anthropic/claude-fable-5-2 again returned only an intent line ("failed or refused (0)"), not counted. Text after this round: body.md v4, title "dom0 boots an untrusted root file system from a second disk or SD card [sec:mid]" (70 characters before the tag). Checker: 0 FAIL, 1 WARN (S6 on the fixed-format `Models used:` line). None of the critics raised the `<PROOF_URL>` placeholder again after the author's note on the publishing order.

## openai/gpt-6.3-astra

BLOCKING
1. "The signed UKI always has it, like any no-hostonly initramfs." overstates. Accepted: "The no-hostonly initramfs I tested included it too. The signed UKI uses no-hostonly mode, but I didn't test the signed image." The README carries the build-spec permalink (vmm-xen-unified.spec.in line 47) and now says "the no-hostonly initramfs of run 2 included it too" instead of "always".
2. The steps describe a physical test that wasn't run. Accepted: step 2 now says what ran (QEMU/KVM, `-device sdhci-pci -drive if=none,id=sdcard -device sd-card,drive=sdcard`, the image inserted with QMP `blockdev-change-medium`) and "I didn't test a real reader and card."

NON-BLOCKING
1. "R4.3.2" to "Qubes OS 4.3.2". Accepted.
2. "This needs ... that the user attached to the qube". Accepted: "The qube needs write access to an SD card or a second internal disk attached to it with `qvm-block`."
3. "the `/sbin/init` of that volume group". Accepted: the volume group is introduced "with a `root` volume", and dom0 "runs `/sbin/init` from that root volume".
4. "once any card was used since boot". Accepted: "A kernel update adds the driver to the initramfs if a card has been inserted since boot."
5. Second-disk line as an observation. Accepted: "I also reproduced this with a second disk instead of the card, without step 3."
6. Narrow the hiding claim. Accepted: "At boot, Qubes OS hides network and USB controllers from dom0, but not a PCI SD card reader." This says what the default rule does (`re='0(2|c03)'`) without claiming a full inventory.
7. Anti Evil Maid paragraph. Kept as is, as the critic suggests.
8. "The fix is in ...". Accepted: "QubesOS/qubes-core-admin-linux#255 proposes a fix."
9. to 11. Keep Expected, the five lines, the one fold, the links, the workaround with its scope, no disk-move warning, the trailer format. Kept.

## ai-gateway/gemini/gemini-4-neon

BLOCKING
1. `lsinitrd` without `sudo` can't read the 0600 initramfs. Accepted: `sudo lsinitrd | grep system.devices`. The run logs show the image as `-rw------- 1 root root`.
2. Unqualified signed-UKI claim. Accepted, as Astra 1.

NON-BLOCKING
1. Init from the volume group, redundant "then", repeated outcome. Accepted: "dom0 runs `/sbin/init` from that root volume as PID 1 under Xen" (sentence 1 states the effect as a possibility, this sentence the mechanism).
2. Physical access in the grounds. Accepted in part: the sentence now ends "which matters on systems without Anti Evil Maid", which marks it as the secondary case and ties it to the Anti Evil Maid paragraph. It stays in Brief summary because the brief asks for both attackers there.
3. "it", "there", bare "Qubes", qualify the hiding. Accepted: "LVM in the initramfs scans every disk that the initramfs has a driver for"; "Qubes OS hides network and USB controllers from dom0"; no "there" with a changing referent.
4. Past simple in preconditions. Accepted: "attached to it" (participle) and "if a card has been inserted since boot".
5. Two "it" in the workaround sentence. Accepted: "To work around the bug, add the devices file to the initramfs that dom0 builds, and rebuild the initramfs:".
6. "proposed fix". Accepted, as Astra NB8.
7. Title under 70 characters; the eight-word subject in line 20. Accepted: the title is 70 characters before the tag; line 20 became "I also reproduced this with a second disk instead of the card, without step 3."

## ai-gateway/gemini/gemini-4-carbon

BLOCKING
1. `lsinitrd` without `sudo`. Accepted, as Neon 1.
2. `scripts/mkcard-c09.sh` can't run as described (`OUT` must exist, static libc, which image, how it attaches under KVM). Accepted: step 1 says "As root on a Linux machine with LVM tools and a static C library, ... with `OUT` set to an existing directory" and that it writes a raw card image; step 2 says how the image becomes the card under QEMU/KVM.

NON-BLOCKING
1. The `root` volume and the redundant "then". Accepted.
2. Tense and passive in the kernel-update sentence. Accepted: "if a card has been inserted since boot" (present perfect).
3. Pronoun and comparison in the signed-UKI sentence. Accepted: replaced, as Astra 1.
4. Eight-word subject and "same ... same". Accepted, as Neon NB7.
5. "Qubes" and the unqualified hiding claim. Accepted, as Astra NB6.
6. Two "it" in the workaround sentence. Accepted, as Neon NB5.
7. "Records:" label and the identifier-heavy fold opener. Accepted: "The test records are [SD card runs](...), ... and ..."; the fold opener now has one or two identifiers per sentence ("The script `scripts/u32-kernel-update.sh` ran in dom0 with the card inserted. ... before and after `kernel-install` rebuilds it. The old initramfs had no such driver, so no `before:` line appears.").
8. Title length. Accepted (70 characters before the tag).
