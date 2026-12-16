1. A Gentoo template build can accept a stage3 tarball whose hash Gentoo never signed. The build verifies the signature on one part of the file but reads hashes from the whole file, then extracts the tarball as root.

2. Anyone controlling the mirror or network path can substitute their own tarball without a signing key. This affects people who build their own Gentoo templates. Neither R4.3 template repository distributes one.

3. The linked fix rejects the substituted tarball before extraction. How it changes signature or checksum verification is not stated.

4. Not stated.

5. I’d check that the fix accepts hashes only from the signed content and that a normal Gentoo template build still succeeds. I’d also ask why GnuPG reports an expired key, whether the test ran as root, and whether the full template build was tested. The proof link is still `PROOF_URL`.

6. I would have skimmed these sentences:
   > Tested alone on Linux, the build script reported a good signature on Gentoo's stage3 list despite an unsigned hash appended to it.

   > Written with AI assistance: an AI agent ran the steps and wrote this text, and no person checked them by hand.

7. There’s no “Testing and verification” section to open. I’d follow the proof link once it works to check the before and after logs, especially the expired key warning and where the patched script stops.
