1. The Windows qube installer verifies the signature on the repository’s first commit but installs the script from its latest commit. Someone who controls the repository or supplies a spoofed copy can therefore put unsigned code in dom0 while the installer reports a good signature.

2. Users who follow the documented installation procedure can end up with a modified script in dom0 even if they check the signature output. The attacker doesn’t need a maintainer’s signing key.

3. QubesOS/qvm-create-windows-qube#102 verifies `HEAD` and rejects commits without a signature from a key in `maintainers.asc`.

4. The signature needs to cover the commit that supplies the installed script. A valid signature on the root commit says nothing about subsequent changes.

5. I’d check that the installer copies from the exact commit it verified. I’d also ask how maintainers plan to handle GitHub web UI merges, since the fix rejects them.

6. “I reproduced this on bare-metal Qubes OS 4.3.2 with the stock `install.sh` in dom0 as documented.”

   “Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There’s no “Testing and verification” section. I’d open “Decisive lines from the dom0 run” to confirm that the original installer accepted the modified script and the fix rejected it while still accepting the signed upstream tip.
