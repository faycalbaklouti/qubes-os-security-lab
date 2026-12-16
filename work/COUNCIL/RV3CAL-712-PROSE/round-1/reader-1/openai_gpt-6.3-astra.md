1. Community Arch Linux templates trust a pacman signing key whose private half is public. This PR repairs existing installations on upgrade, while a separate builder fix covers new images.

2. Someone controlling an update mirror can get a malicious package installed as root in an affected template, compromising the qubes based on it. Templates built since January 2021, their clones and standalone qubes are affected.

3. On upgrade, `qubes-vm-core` signs the installed keyrings' keys with the master key held in RAM, then removes the published key from the keyring and disk. If signing fails, it leaves the old key in place and retries on the next upgrade.

4. Replacing the compromised trust without rebuilding the whole keyring preserves manually added keys. Signing before deletion keeps updates working if the repair fails.

5. How does the repair distinguish a published key from a legitimate private key below the ramfs? I'd also check that the repaired trust survives a reboot, ordinary updates still work, and a failed repair can safely run again.

6. I skimmed these sentences:
   > Pacman installed a package from a test repository signed with the key from the public template package.

   > It refused the same package after the patched qubes-vm-core upgrade.

   > Written with AI assistance: AI models found the bug, wrote the patch and this description, and ran the tests on Qubes OS 4.3.2, with no step done by hand (the proof page names the model for each step).

7. Yes. I'd want to see that pacman rejects the compromised signature after a reboot but still accepts legitimate packages, including those signed by manually trusted keys.
