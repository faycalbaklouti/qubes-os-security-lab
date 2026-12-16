# Council RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11406, round 4 (issue, QubesOS/qubes-issues), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 95 s |
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 1 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11406/round-4/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The Qubes installer’s default boot entry trusts any volume labelled `OEMDRV`. It automatically runs a Kickstart configuration and accepts unsigned driver updates from that volume.

2. Anyone installing Qubes with such a volume attached could unknowingly run untrusted installation instructions or driver updates.

3. Not stated.

4. Not stated.

5. Can an attached USB drive trigger both behaviors without user confirmation? Which installer versions are affected, and how would a fix preserve intentional automated installations?

6. None. I read the entire title.

7. Yes. I’d want to see both behaviors demonstrated on the default boot entry. No testing section is visible in the supplied text.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11406/round-4/cut-body.md` (5 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "I reproduced this in KVM: the official ISO ran" WITH "In KVM, the official ISO ran"
- REPLACE "Anaconda uses `OEMDRV` without a menu entry or any indication in GRUB or the installer." WITH "Neither GRUB nor the installer indicates that Anaconda uses `OEMDRV`."
- REPLACE "The installer ignores the `OEMDRV` volume and starts the normal interactive install." WITH "The installer ignores `OEMDRV` and starts an interactive install."
- REPLACE "With the patched initrd, the graphical installer ignored the same stick and started normally." WITH "The patched initrd let the graphical installer start normally and ignore the same stick."
- REPLACE "Markers omit the run prefix. Full log on the proof page." WITH "Markers omit the run prefix. See proof for full log."

### Reader

1. The default Qubes OS installer automatically trusts a disk labelled `OEMDRV` without telling the user. A malicious qube that previously had write access to that disk could use it to run code as root during a subsequent installation.

2. Anyone installing Qubes OS 4.3.2 with such a disk still connected is affected. The report demonstrates root execution in the installer, but not execution in the newly installed dom0.

3. QubesOS/qubes-anaconda#43 removes automatic discovery of kickstart files and driver updates on `OEMDRV`. Explicit boot arguments and the `QUBES_OEM` menu entry still work.

4. It removes implicit trust in attached disks while preserving installation methods the user explicitly selects.

5. I'd check that both automatic paths are disabled in the rebuilt ISO, that explicit kickstart and driver updates still work, and whether any supported OEM deployment relies on automatic discovery. I'd also want to know whether the malicious-qube scenario was tested end to end.

6. I skimmed these sentences:
   - “Without `inst.ks=`, upstream Anaconda's dracut hook waits for a disk labelled `OEMDRV` and fetches its kickstart file: https://github.com/rhinstaller/anaconda/blob/4dff289f11d954babafc8895e2c643f22d841984/dracut/kickstart-genrules.sh#L35-L41.”
   - “`dracut/driver-updates-genrules.sh` does the same for driver updates.”
   - “`QubesOS/qubes-anaconda` main has the same code.”
   - “Written with AI assistance: AI models found the bug, ran the tests in a KVM virtual machine and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open the serial console fold to confirm root execution and follow the proof link to check the patched installer and regression tests.
