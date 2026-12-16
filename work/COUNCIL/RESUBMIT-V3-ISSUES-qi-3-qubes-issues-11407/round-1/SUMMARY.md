# Council RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11407, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 48 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11407/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I showed this under KVM with an emulated PCI SD card reader, and again with a second disk." WITH "I reproduced this under KVM with an emulated PCI SD card reader and separately with a second disk."
- REPLACE "I wrote to an attached card from a qube in a separate run, but I didn't boot a card written that way." WITH "Separately, I wrote to an attached card from a qube but didn't boot from it."
- REPLACE "A default install attaches neither device to a qube. A PCI SD card reader stays in dom0 by default." WITH "By default, neither device is attached to a qube, and PCI SD card readers stay in dom0."
- REPLACE "With a second disk instead of the card, step 3 isn't needed." WITH "For a second disk, skip step 3."
- REPLACE "In the running dom0, LVM uses only the LUKS container, because that is the only device listed in `/etc/lvm/devices/system.devices`." WITH "In the running dom0, LVM uses only the LUKS container listed in `/etc/lvm/devices/system.devices`, the file's sole entry."
- REPLACE "Workaround for hostonly images. It doesn't change the signed UKI, which dom0 doesn't build:" WITH "Workaround for hostonly images only. It doesn't affect the signed UKI, built outside dom0:"
- REPLACE "After these commands, every image had the devices file. I didn't boot with the card after running them." WITH "Every rebuilt image contained the devices file. I didn't test booting with the card afterward."
- REPLACE "I didn't test Anti Evil Maid. From its source, I think `anti-evil-maid-check-mount-devs` should stop this boot, because the root volume isn't on dm-crypt." WITH "I didn't test Anti Evil Maid. Its source suggests `anti-evil-maid-check-mount-devs` should stop this boot because the root volume isn't on dm-crypt."
- REPLACE "The marker program printed the `U32-...` lines." WITH "The marker printed the `U32-...` lines."

### Reader

1. A compromised qube can trick dom0 into booting from an SD card or second disk the user gave it. The device's code runs as PID 1 after the user unlocks the encrypted system disk.

2. Users who give a qube write access to such a device and leave it connected through reboot are affected. For SD cards, the initramfs must also contain the SD driver. Neither device is assigned to a qube by default.

3. QubesOS/qubes-core-admin-linux#255 restricts which devices LVM scans during boot. Hostonly images inherit dom0's devices file. No-hostonly images build one from the LUKS devices specified on the kernel command line.

4. Running dom0 already restricts LVM to its own encrypted container, but dracut omits that restriction from the initramfs. The signed UKI is built outside dom0, so it needs another way to identify the intended devices.

5. I'd ask whether the same card written by a qube was subsequently used to boot dom0. The report explicitly tests those steps separately. I'd also check whether the fix was boot-tested with both image types, both device types, and supported installations with multiple encrypted disks.

6. I would have skimmed these sentences:
   - “A no-hostonly initramfs built in dom0 had the driver too.”
   - “Every rebuilt image contained the devices file.”
   - “I didn't test Anti Evil Maid.”
   - “Its source suggests `anti-evil-maid-check-mount-devs` should stop this boot because the root volume isn't on dm-crypt.”
   - “Written with AI assistance: AI models found the bug, ran the tests in KVM virtual machines and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section in the rendered text. I'd open “Serial console, stock boot with the card left in” to check that the marker ran as PID 1 and the unlocked system volume was visible to it.
