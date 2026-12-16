1. The GitHub CLI signing key shipped with both Salt states has expired. The fix updates the bundled keys and the repository configuration so dnf can verify current `gh` packages.

2. Anyone running `qubes-doc.install` or `qubes-builder.install` hits a signature verification failure when dnf tries to install `gh`.

3. It replaces both copies of `gh.asc` with GitHub's current keyring and points both repository configurations at the official keyring URL.

4. Both ways dnf can obtain the key currently supply the same expired key. Updating both addresses the failure whether the key comes from the bundled file or the repository.

5. I'd check the new fingerprint against GitHub's published signing key and confirm both states complete on fresh installations and on systems that already have the expired key.

6. I skimmed the fingerprint and checksum table and this sentence: “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in Fedora containers without any manual check.”

7. Yes. I'd want to see whether both Salt states were run to completion on Qubes and whether the tests covered systems with the old key already imported.
