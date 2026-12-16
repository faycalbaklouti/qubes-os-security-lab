1. The public Arch Linux template RPM contains pacman's master secret key. An attacker who controls an update mirror can use that key to sign packages that pacman accepts as trusted.

2. Users of the community Arch Linux template, its clones and standalone qubes made from it are affected. A malicious update can compromise the template and every qube based on it. The report confirms this on R4.3; older builds may also be affected.

3. `qubes-builder-archlinux#83` keeps the secret key out of new template images. `qubes-core-agent-linux#712` removes it from existing installations on upgrade.

4. The build mounts the temporary key storage on the build host instead of inside the chroot. Correcting that prevents future exposure, but existing installations also need to stop trusting the exposed key.

5. Does the upgrade invalidate trust in the exposed key, or just delete the file? I'd check that an upgraded template rejects packages signed with the old key and still accepts official Arch packages. I'd also check whether the upgrade covers clones and standalone qubes.

6. I would have skimmed these sentences:
   - “The [proof page](PROOF_URL) shows each claim's evidence and links the full logs.”
   - “Written with AI assistance: the AI ran the tests and wrote this text, an Arch Linux maintainer confirmed the regression in this thread, and no person re-ran the steps by hand.”

7. Yes. The collapsed section is called “Test results” here. I'd open it to see whether the proposed upgrade was tested independently of the manual workaround, particularly whether pacman rejects the previously trusted key afterward.
