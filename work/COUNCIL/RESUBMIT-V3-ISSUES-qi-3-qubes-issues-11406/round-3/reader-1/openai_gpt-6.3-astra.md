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
