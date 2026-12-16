1. The Qubes installer imports more RPM signing keys into dom0 than its update repositories need. This PR limits the keys trusted on new installations and leaves cleanup of existing installations to a separate PR.

2. On R4.3, a compromised UpdateVM can offer an existing development build signed with a key that dom0 trusts even though none of its update repositories use it. The package passed the first signature check on a fresh R4.3.2 installation. Successful installation and harm weren't demonstrated.

3. It removes the kickstart script that imports every key in `/etc/pki/rpm-gpg` and lets Anaconda import the three keys listed in the Qubes OS profile instead.

4. Removing just the two unnecessary keys would leave the installer trusting any new key added to that directory. An explicit list prevents that from happening again.

5. I'd check that normal dom0 updates still work on both release and development installations, whether the failed import on development installs is avoidable, and whether custom kickstarts need migration instructions.

6. I'd have skimmed these sentences:

   > The first `qubes-receive-updates` check, `rpmcanon`, accepted such a package on a fresh R4.3.2 install and refused it on a patched install.

   > R4.3 has neither change, and this commit cherry-picks to `release4.3` unchanged.

   > Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests in KVM virtual machines and a container, with nothing checked by hand.

7. Yes. I'd want to see which keys actually ended up in the RPM database after installation and whether legitimate updates still passed. The visible text gives the result for the unwanted package but doesn't say whether normal updates were tested.
