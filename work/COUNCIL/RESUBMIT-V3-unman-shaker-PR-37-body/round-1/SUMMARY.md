# Council RESUBMIT-V3-unman-shaker-PR-37-body, round 1 (prose, unman/shaker), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 34 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-unman-shaker-PR-37-body/round-1/cut-body-r1.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "dnf rejects the `gh` package with `Transaction failed: Signature verification failed`, so `gh` is not installed." WITH "dnf refuses to install `gh`: `Transaction failed: Signature verification failed`."
- REPLACE "The other states still run, so this shows up as one failed state." WITH "Only that state fails; the others still run."
- REPLACE "The `gpgkey` line in `gh-cli.repo` names the same expired key on keyserver.ubuntu.com, so dnf's own key import fails too." WITH "`gpgkey` in `gh-cli.repo` points to the same expired key on keyserver.ubuntu.com, so dnf's import also fails."
- REPLACE "This PR replaces both `gh.asc` files with GitHub's current keyring, https://cli.github.com/packages/githubcli-archive-keyring.asc. It also points `gpgkey` in both `gh-cli.repo` files at that URL, as the `gh-cli.repo` that GitHub publishes does." WITH "Replace both `gh.asc` files with GitHub's current keyring, https://cli.github.com/packages/githubcli-archive-keyring.asc, and point `gpgkey` in both `gh-cli.repo` files at that URL."
- REPLACE "Both files are then exactly what GitHub publishes, so you can check each one with a single sha256." WITH "Both files match GitHub's copies byte for byte, so one SHA-256 check per file suffices."
- REPLACE "The keyring still carries the old key next to the new one." WITH "The keyring contains both keys."
- REPLACE "To check the key data without trusting this PR:" WITH "Keyring checksum and fingerprints:"
- REPLACE "On `main` both states fail at `gh` with `Signature verification failed`, and with this branch both install gh 2.107.0 and import the new key." WITH "Both fail at `gh` on `main` with `Signature verification failed`. On this branch both install `gh` 2.107.0 and import the new key."
- REPLACE "They fail on `main` and work with this branch, even without the import step, because dnf then fetches the keyring from the new `gpgkey` URL." WITH "They fail on `main` and work on this branch even without `rpm --import`, since dnf fetches the keyring from the new `gpgkey` URL."
- REPLACE "On Fedora 44 each state still reports one failed package, `nodejs` for qubes-doc and `pacman-key` for qubes-builder; both are package-name problems unrelated to the key." WITH "Fedora 44 still has two unrelated package-name failures: `nodejs` in qubes-doc and `pacman-key` in qubes-builder."
- REPLACE "I didn't run the states live on the formulas' own templates (`fedora-42`, `fedora-43-minimal`), and I didn't test the `create` and `clone` states; full logs are at PROOF_URL." WITH "I didn't run the states live on the formulas' templates (`fedora-42`, `fedora-43-minimal`) or test `create` and `clone`. Full logs: PROOF_URL."

### Reader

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
