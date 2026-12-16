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
