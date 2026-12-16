1. The qubes-doc and qubes-builder formulas still trust an expired GitHub CLI signing key. This updates both formulas to use GitHub’s published keyring so dnf can verify current packages.

2. Users installing either formula can’t install `gh` because dnf rejects its signature. Both the bundled key and the repository’s fallback key are expired.

3. It replaces both copies of `gh.asc` with GitHub’s published keyring and updates both `gh-cli.repo` files to fetch keys from the same URL.

4. GitHub publishes the keyring and uses that URL in its own RPM repository configuration. This fixes both ways dnf obtains the key and avoids pinning the fallback to another individual key.

5. I’d check the new key’s full fingerprint against GitHub’s published keyring, confirm both formulas install `gh` on a clean system with signature verification enabled, and check that existing installations with the expired key also work.

6. “Both files then match what GitHub publishes, including https://cli.github.com/packages/rpm/gh-cli.repo.”

   “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in Fedora containers without any manual check.”

7. Yes. I’d want to see whether both formulas were tested on Qubes and whether the successful installs relied on a signing key already present in the RPM database.
