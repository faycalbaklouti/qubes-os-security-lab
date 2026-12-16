1. The installer verifies a historical commit but installs the current repository tip into dom0. This PR makes it verify the commit it actually installs, while still relying on the user to confirm the signing key independently.

2. Users who install or update through `install.sh` can see “Good signature” even when the program they install comes from an unsigned commit. Someone controlling the repository could get their code into dom0 without a maintainer’s signing key.

3. The installer verifies HEAD and stops before copying files into dom0 if the commit is unsigned or its signing key isn’t in `maintainers.asc`. GPG displays the actual signer.

4. Verifying the root commit says nothing about subsequent changes. Verifying HEAD ties the signature to the code being installed. The key list itself still comes from the potentially compromised clone.

5. Does the user get a chance to check the signer’s fingerprint against an independent source before anything is copied into dom0? How will maintainers keep `master` installable after GitHub web merges?

6. “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and on a Linux host, with nothing checked by hand.”

7. Yes. I’d want to see that verification fails before any files reach dom0, and that installation succeeds from a genuine upstream checkout despite the signing requirement.
