1. The installer verifies the repository’s first commit but installs the latest one into dom0. This PR makes it verify the commit it actually installs, so an unsigned change can no longer pass on the strength of an older signature.

2. Anyone installing or updating through `install.sh` can unknowingly install attacker-controlled code into dom0 despite seeing “Good signature”. An attacker who controls the cloned repository doesn't need a maintainer’s signing key.

3. The installer verifies HEAD before copying anything into dom0. It rejects unsigned commits and signatures from keys outside `maintainers.asc`. GPG displays the signing key for the user to check independently.

4. HEAD contains the program being installed. Verifying the root commit says nothing about subsequent changes. Checking HEAD also makes the displayed signature relevant to the user's out-of-band key check.

5. How does the user verify the signing key independently before installation proceeds? Since the clone also supplies `maintainers.asc`, I'd check whether replacing that file and signing HEAD with a new key leaves the user a meaningful opportunity to reject the installation. I'd also confirm that maintainers accept the restriction on GitHub web merges.

6. I would have skimmed these sentences:
   - “Every HEAD with that history passes, and the "Good signature" line is the same for all of them.”
   - “The current tip `3da35c5` passes.”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and on a Linux host, with nothing checked by hand.”

7. Yes. I'd want to see which cases were tested on Qubes itself, whether failed verification leaves dom0 untouched, and whether the tests cover a substituted signing key as well as an unsigned HEAD.
