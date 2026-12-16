# Council RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11406, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11406/round-2/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A malicious qube controls the contents of any USB drive or second disk attached to it. It can label a filesystem there `OEMDRV` and put a `/ks.cfg` and driver-update RPMs on it." WITH "A malicious qube can label a filesystem on any attached USB drive or second disk `OEMDRV` and write `/ks.cfg` and driver-update RPMs to it."
- REPLACE "I showed this by booting the official ISO in KVM with a stick labelled `OEMDRV`: it ran the stick's `%pre` script and an unsigned driver-update RPM as root." WITH "In KVM, the official ISO ran the `OEMDRV` stick's `%pre` script and an unsigned driver-update RPM as root."
- DELETE "This is not the `QUBES_OEM` path."
- REPLACE "Upstream Anaconda's dracut hooks pick up `OEMDRV` without any menu entry, and nothing in GRUB or the installer shows that the volume was used." WITH "Anaconda picks up `OEMDRV` without a menu entry. Neither GRUB nor the installer shows that it did."
- REPLACE "The cause is upstream Anaconda's dracut hook. When the boot entry has no `inst.ks=`, it waits for a disk labelled OEMDRV and fetches its kickstart file:" WITH "Without `inst.ks=`, upstream Anaconda's dracut hook waits for a disk labelled `OEMDRV` and fetches its kickstart file:"
- REPLACE "I made the stick with `mkfs.vfat` outside Qubes, not from a qube, and I didn't run `%post` in an installed dom0." WITH "I made the stick with `mkfs.vfat` outside Qubes and didn't run `%post` in an installed dom0."
- REPLACE "Explicit `inst.ks=` and `inst.dd=` options that point to the OEMDRV volume still work, and the `QUBES_OEM` entry is not affected." WITH "Explicit `inst.ks=` and `inst.dd=` pointing to `OEMDRV` still work, as does the `QUBES_OEM` entry."
- REPLACE "With the patched initrd, the installer ignored the same stick and the normal graphical installer started." WITH "With the patched initrd, the graphical installer ignored the same stick and started normally."
- REPLACE "The test's marker lines are shown without their run prefix; the full log is on the proof page." WITH "Marker lines omit the run prefix. The proof page has the full log."

### Reader

1. The default Qubes installer silently trusts installation instructions and driver updates on a disk labelled `OEMDRV`. A compromised qube with write access to that disk could influence a subsequent reinstall even when the user boots a clean, official ISO.

2. Users who leave such a disk connected during installation can unknowingly run untrusted code as root in the installer. The report demonstrates this in KVM. Execution in the newly installed dom0 remains untested.

3. The linked fix removes automatic `OEMDRV` discovery for both kickstart files and driver updates. Explicit boot arguments and the existing `QUBES_OEM` menu entry still work.

4. Users should be able to choose an automated installation explicitly without an attached disk silently making that choice for them.

5. I’d check that both automatic paths are disabled in the shipped installer and that explicit kickstart, driver updates and `QUBES_OEM` still work. I’d also ask whether any supported OEM installation workflow relies on automatic `OEMDRV` discovery.

6. I would have skimmed these sentences:
   - “Without `inst.ks=`, upstream Anaconda's dracut hook waits for a disk labelled `OEMDRV` and fetches its kickstart file: https://github.com/rhinstaller/anaconda/blob/4dff289f11d954babafc8895e2c643f22d841984/dracut/kickstart-genrules.sh#L35-L41.”
   - “`dracut/driver-updates-genrules.sh` does the same for driver updates.”
   - “`QubesOS/qubes-anaconda` main has the same code.”
   - “Written with AI assistance: AI models found the bug, ran the tests in a KVM virtual machine and wrote this text, with nothing checked by hand.”

7. There’s no “Testing and verification” section here. I’d open the serial console fold to check the root execution claim and follow the proof link for the patched installer and regression tests.
