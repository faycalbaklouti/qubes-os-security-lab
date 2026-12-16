1. Both the documentation and builder installation states use an outdated GitHub CLI signing key. The PR updates the bundled keys and the repository configuration so dnf can verify current `gh` packages.

2. Users applying `qubes-doc.install` or `qubes-builder.install` get a signature verification error when dnf tries to install `gh`. The other states still run.

3. It replaces both bundled `gh.asc` files with GitHub’s published keyring and points both `gh-cli.repo` files at that keyring.

4. Both the bundled key and the configured download source provide only the expired key. GitHub’s keyring includes the old key and the one that signs current packages.

5. I’d check that the new fingerprint matches an independent GitHub source, that both states work on fresh and previously configured templates, and that signature verification remains enabled. I’d also clarify whether “Both files” means the two `gh.asc` copies or the keyring and repository file.

6. I skimmed these sentences:
   - “Only that state fails; the others still run.”
   - “Both files match GitHub's copies byte for byte, so one SHA-256 check per file suffices.”
   - “The keyring contains both keys.”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in Fedora containers without any manual check.”

   I also skimmed the checksum and fingerprint table. I’d consult it when checking the keys.

7. Yes. I’d want to see whether both Salt states actually installed `gh` on Qubes after the change, particularly on a template that already had the expired key imported.
