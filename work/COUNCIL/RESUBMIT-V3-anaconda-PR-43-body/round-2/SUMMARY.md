# Council RESUBMIT-V3-anaconda-PR-43-body, round 2 (prose, QubesOS/qubes-anaconda), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round2.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 39 s |
| reader body-round2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-anaconda-PR-43-body/round-2/cut-body-round2.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I ran 15 boots of the R4.3.2 ISO's Xen, kernel and initrd in a KVM virtual machine, with an `OEMDRV` USB drive holding a `/ks.cfg` and an unsigned driver-update RPM that each print a marker when they run." WITH "I booted the R4.3.2 ISO's Xen, kernel and initrd 15 times in KVM with the `OEMDRV` USB drive described above (full logs: PROOF_URL)."
- REPLACE "with the released initrd and with the hook scripts built from `main`. With the scripts built from this change, neither ran, and the installer stopped at its first question." WITH "with the released initrd and the `main` hooks; with the patched hooks, neither ran and the installer stopped at its first question."
- REPLACE "`inst.ks=hd:LABEL=OEMDRV:/ks.cfg` and `inst.dd=hd:LABEL=OEMDRV` still work. Bare `inst.dd` still shows the driver disk menu." WITH "Explicit kickstart and driver disk paths still work, and bare `inst.dd` still shows the driver disk menu."
- REPLACE "I didn't test real hardware, a UEFI boot through GRUB, an install to the end, or a qube writing the label. All logs are on the proof page: PROOF_URL" WITH "I didn't test real hardware, UEFI boot through GRUB, a full installation or a qube writing the label."

### Reader

1. The default Qubes installer trusts installation instructions and driver updates on an attached drive labeled `OEMDRV`. This patch removes both automatic loading paths so a compromised qube can't use that drive to run code as root during a subsequent installation.

2. Anyone who boots the default installer entry with a USB drive that an untrusted qube could write to risks running attacker-controlled code as root before dom0 is installed. The installer gives no warning.

3. It removes the two udev rules that automatically load kickstart files and unsigned driver updates. Boots without an explicit driver disk also skip the default five-second wait for `OEMDRV`.

4. Qubes already has an explicit boot menu entry for unattended installation, so it doesn't need to discover installation instructions automatically on ordinary boots.

5. I'd check that the explicit OEM installation entry still works, that explicitly requested driver disks still load, and that removing the wait doesn't affect discovery of slow installation media.

6. I would have skimmed these sentences:

   > I reproduced this with the R4.3.2 ISO's Xen, kernel and initrd in a KVM virtual machine.

   > The kickstart's `%pre` script and a file from the unsigned RPM ran as root, and the installer switched to automated installation.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests in a KVM virtual machine, with nothing checked by hand.

7. Yes. I want to see that the patched installer ignores both inputs on a default boot and that the explicitly requested installation paths still work. The visible description gives the before result but not the after result.
