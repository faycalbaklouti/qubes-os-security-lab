# Council RESUBMIT-V3-anaconda-PR-43-body, round 1 (prose, QubesOS/qubes-anaconda), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round1.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 47 s |
| reader body-round1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-anaconda-PR-43-body/round-1/cut-body-round1.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A qube that can write to a USB drive, such as a compromised sys-usb, can get its code run as root by the installer before dom0 is installed." WITH "A qube with write access to a USB drive, such as a compromised sys-usb, can run code as root in the installer before dom0 is installed."
- REPLACE "Nothing has to be typed, and nothing in the boot menu or on screen shows it." WITH "This requires no input and gives no indication in the boot menu or on screen."
- DELETE "I booted the R4.3.2 ISO's Xen, kernel and initrd in a KVM virtual machine with such a drive attached."
- REPLACE "A `%pre` script from its `/ks.cfg` and a file from its unsigned RPM both ran as uid 0, and the installer switched to an automated install." WITH "The kickstart's `%pre` script and a file from the unsigned RPM ran as root, and the installer switched to automated installation."
- REPLACE "Two udev rules in Anaconda's dracut module cause this." WITH "The patch removes two udev rules from Anaconda's dracut module."
- REPLACE "The other applies driver updates from it unless the driver disk menu is requested, also when `inst.ks` is given, and it doesn't check signatures." WITH "The other applies driver updates without checking signatures, even with `inst.ks`, unless the driver disk menu is requested."
- DELETE "The new patch removes both."
- DELETE "Kickstarts and driver disks named with `inst.ks=` or `inst.dd=` work as before, and so does the OEM installation entry."
- REPLACE "The one other change in behaviour is that boots that name no driver disk no longer wait for disks (`inst.wait_for_disks`, 5 seconds by default). Upstream added that wait for OEMDRV." WITH "Boots without an explicit driver disk also skip the wait upstream added for OEMDRV (`inst.wait_for_disks`, 5 seconds by default)."
- REPLACE "For `release4.3`, the patch file applies unchanged, but the spec line conflicts because that branch ends at patch 0045." WITH "On `release4.3`, the patch applies unchanged, but the spec line conflicts because the branch ends at patch 0045."
- REPLACE "With this change, `inst.ks=hd:LABEL=OEMDRV:/ks.cfg` and `inst.dd=hd:LABEL=OEMDRV` still work, bare `inst.dd` still shows the driver disk menu, and the OEM installation entry still runs the `QUBES_OEM` kickstart but no longer applies the driver update." WITH "`inst.ks=hd:LABEL=OEMDRV:/ks.cfg` and `inst.dd=hd:LABEL=OEMDRV` still work. Bare `inst.dd` still shows the driver disk menu. The OEM entry still runs the `QUBES_OEM` kickstart but no longer applies the driver update."

### Reader

1. The installer trusts an attached drive labelled `OEMDRV` even when the user selects the default boot entry. A compromised qube that previously wrote to that drive can get code running as root during installation. The patch removes both ways the installer automatically loads code from it.

2. Anyone installing Qubes with such a drive still attached can unknowingly run a kickstart script or unsigned driver update as root before dom0 is installed. The boot menu gives no warning.

3. It removes the two udev rules that automatically load kickstart files and driver updates from `OEMDRV`. It also skips the default five-second wait for the drive when no driver disk is explicitly requested.

4. Qubes already offers a visible boot menu entry for unattended installation. There's no need to enable it implicitly on an ordinary boot.

5. I'd check that the default entry ignores both files, that the explicit OEM installation entry still works, and that users can still request a driver disk. I'd also check whether removing the wait affects discovery of slow installation media.

6. I skimmed these sentences:

   > marmarek agreed in the issue to disable OEMDRV as extra hardening.

   > On `release4.3`, the patch applies unchanged, but the spec line conflicts because the branch ends at patch 0045.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests in a KVM virtual machine, with nothing checked by hand.

7. Yes. I'd want to see evidence that both automatic paths were disabled independently and that the explicit installation options still work. The visible text describes the original failure but doesn't give those results.
