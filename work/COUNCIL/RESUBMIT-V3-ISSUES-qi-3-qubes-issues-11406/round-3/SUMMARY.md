# Council RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11406, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11406/round-3/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "that has a USB drive or a second disk attached" WITH "with a USB drive or second disk attached"
- DELETE ", for example to reinstall after a compromise"
- REPLACE "I reproduced this in KVM: the official ISO" WITH "In KVM, the official ISO"
- REPLACE "adds a visible" WITH "adds a"
- REPLACE "Anaconda picks up `OEMDRV` without a menu entry. Neither GRUB nor the installer shows that it did." WITH "Anaconda uses `OEMDRV` without a menu entry or any indication in GRUB or the installer."
- REPLACE "Marker lines omit the run prefix. The proof page has the full log." WITH "Markers omit the run prefix. Full log on the proof page."

### Reader

1. The Qubes 4.3.2 installer automatically trusts attached filesystems labelled `OEMDRV`, even when the user selects the normal installation option. A malicious qube can prepare such a disk before the user reinstalls Qubes.

2. Anyone who leaves an affected disk connected during installation can have untrusted scripts or unsigned driver updates run as root without warning. Execution in the installer was demonstrated in KVM. Execution in the newly installed dom0 was not tested.

3. QubesOS/qubes-anaconda#43 removes automatic `OEMDRV` discovery for kickstart files and driver updates. Explicit boot arguments and the existing `QUBES_OEM` menu entry still work.

4. The normal installation should require an explicit choice before trusting installation instructions or drivers from another disk. Removing the two automatic rules preserves intentional unattended installations.

5. I'd check that both automatic paths are disabled in the shipped installer, that explicit kickstart and driver updates still work, and whether any supported OEM installation relies on automatic discovery. I'd also ask which of those compatibility checks were run.

6. I would have skimmed these sentences:
   - “Without `inst.ks=`, upstream Anaconda's dracut hook waits for a disk labelled `OEMDRV` and fetches its kickstart file: https://github.com/rhinstaller/anaconda/blob/4dff289f11d954babafc8895e2c643f22d841984/dracut/kickstart-genrules.sh#L35-L41.”
   - “`dracut/driver-updates-genrules.sh` does the same for driver updates.”
   - “`QubesOS/qubes-anaconda` main has the same code.”
   - “Written with AI assistance: AI models found the bug, ran the tests in a KVM virtual machine and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section in this issue. I'd open “Serial console of the stock ISO with the OEMDRV stick” to check the evidence for root execution, then follow the proof link for the patched installer and compatibility tests.
