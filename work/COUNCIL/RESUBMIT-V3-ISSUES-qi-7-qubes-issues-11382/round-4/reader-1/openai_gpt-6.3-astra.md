1. AEM accepts a USB partition label that redirects the sealing service outside its intended directories. Even though unsealing fails, the service later mounts the stick over `/usr/lib` and writes the freshness token to `/var/lib`.

2. AEM users who boot with a relabelled stick and unlock the disk despite seeing no secret can end up with the stick mounted over a system directory. The report reproduced this in a Fedora VM, not on a running Qubes system.

3. QubesOS/qubes-antievilmaid#49 checks the label during installation, sealing and unsealing.

4. The current prefix check accepts a label whose suffix the sealing service later uses to construct paths. The text doesn't explain why all three checks are necessary or which labels remain valid.

5. I'd check that the fix accepts existing legitimate labels, rejects invalid ones before saving the suffix, and prevents both the mount and the misplaced token write. I'd also ask whether the same behavior occurs during an actual Qubes boot.

6. I would have skimmed these sentences:
   - “Upstream main has the same code.”
   - “The scripts, per-boot logs and full serial consoles are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/188922135a5ae3c132b8f35b8982ab7b86999a52/proofs/QubesOS__qubes-antievilmaid__49/README.md).”
   - “Written with AI assistance: AI models found the bug, ran the test in a VM and wrote this text, and nobody checked it by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines from the stock boot” to see whether the logs confirm the actual mount destination and token write after unsealing failed.
