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
