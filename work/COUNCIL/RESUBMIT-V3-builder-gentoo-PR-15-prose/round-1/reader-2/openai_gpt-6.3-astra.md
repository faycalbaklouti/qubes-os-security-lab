1. This is a low-priority security change to how the Gentoo builder prepares the base chroot. It concerns the authenticity of the stage3 archive.

2. Not stated.

3. `prepare-chroot-base` verifies the detached signature for stage3.

4. Not stated.

5. Which signing keys does the builder trust? Does it reject a missing or invalid signature before extracting the archive? Does a normal build still succeed?

6. None.

7. Yes. I'd look for evidence that the builder rejects a tampered archive and accepts a correctly signed one. The title alone doesn't establish either result.
