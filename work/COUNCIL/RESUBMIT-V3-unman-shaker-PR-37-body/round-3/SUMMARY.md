# Council RESUBMIT-V3-unman-shaker-PR-37-body, round 3 (prose, unman/shaker), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r3.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 28 s |
| reader body-r3.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r3.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-unman-shaker-PR-37-body/round-3/cut-body-r3.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When their install states run, dnf rejects the gh package with" WITH "dnf rejects gh with"
- DELETE ", and gh is not installed"
- REPLACE "The gpgkey line in gh-cli.repo points at the same old key on keyserver.ubuntu.com, so the key dnf falls back to doesn't help either." WITH "dnf falls back to the same expired key via gpgkey in gh-cli.repo on keyserver.ubuntu.com."
- REPLACE "This replaces both gh.asc files with" WITH "Replace both gh.asc files with"
- REPLACE ", and points gpgkey in both gh-cli.repo files at the same URL." WITH " and point gpgkey in both gh-cli.repo files at that URL."
- REPLACE "With this branch both install gh 2.107.0 and import the new key, and the same holds for the formula's rpm --import and dnf install steps in Fedora 42, 43 and 44 containers." WITH "With this branch both install gh 2.107.0 and import the new key, as do the formula's rpm --import and dnf install steps in Fedora 42, 43 and 44 containers."
- REPLACE "On Fedora 44 each state still reports one failed package, nodejs for qubes-doc and pacman-key for qubes-builder; those are package-name problems unrelated to the key." WITH "On Fedora 44 unrelated package-name errors still prevent installing nodejs for qubes-doc and pacman-key for qubes-builder."
- REPLACE "I didn't run it live on the formulas' own templates, and I didn't test the create and clone states." WITH "I didn't test the formulas' own templates live or run the create and clone states."
- REPLACE "The same commands. The state still reports `Result: False`, now only for nodejs, while gh is installed and the new key is imported:" WITH "The same commands. Only nodejs still causes `Result: False`:"

### Reader

1. The qubes-doc and qubes-builder formulas still trust an expired GitHub CLI signing key. This updates both formulas to use GitHub’s published keyring so dnf can verify current packages.

2. Users installing either formula can’t install `gh` because dnf rejects its signature. Both the bundled key and the repository’s fallback key are expired.

3. It replaces both copies of `gh.asc` with GitHub’s published keyring and updates both `gh-cli.repo` files to fetch keys from the same URL.

4. GitHub publishes the keyring and uses that URL in its own RPM repository configuration. This fixes both ways dnf obtains the key and avoids pinning the fallback to another individual key.

5. I’d check the new key’s full fingerprint against GitHub’s published keyring, confirm both formulas install `gh` on a clean system with signature verification enabled, and check that existing installations with the expired key also work.

6. “Both files then match what GitHub publishes, including https://cli.github.com/packages/rpm/gh-cli.repo.”

   “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in Fedora containers without any manual check.”

7. Yes. I’d want to see whether both formulas were tested on Qubes and whether the successful installs relied on a signing key already present in the RPM database.
