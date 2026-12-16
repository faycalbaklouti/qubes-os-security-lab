# Council RESUBMIT-V3-unman-shaker-PR-37-body, round 2 (prose, unman/shaker), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 32 s |
| reader body-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-unman-shaker-PR-37-body/round-2/cut-body-r2.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Applying `qubes-doc.install` or `qubes-builder.install` fails at `pkg.installed`. dnf refuses to install `gh`:" WITH "`qubes-doc.install` and `qubes-builder.install` fail. At `pkg.installed`, dnf rejects `gh`:"
- REPLACE "Current `gh` packages are signed with GitHub's newer key 5612B36462313325." WITH "GitHub signs current `gh` packages with key 5612B36462313325."
- DELETE "Keyring checksum and fingerprints:"
- REPLACE "Old key, expired 2026-09-05" WITH "Old key"
- REPLACE "New key, created 2026-04-07, signs current packages" WITH "New key, created 2026-04-07"
- REPLACE "In Fedora 42, 43 and 44 containers, the formula's two steps (`rpm --import` of `gh.asc`, then `dnf install gh`) fail on `main` and work on this branch, also without `rpm --import`." WITH "In Fedora 42, 43 and 44 containers, installing `gh` fails on `main` and works on this branch with or without importing `gh.asc` first."
- REPLACE "The formula's two steps in a Fedora 44 qube (output shortened):" WITH "Fedora 44 qube (output shortened):"
- DELETE "The state, "

### Reader

1. The GitHub CLI signing key shipped with both Salt states has expired. The fix updates the bundled keys and the repository configuration so dnf can verify current `gh` packages.

2. Anyone running `qubes-doc.install` or `qubes-builder.install` hits a signature verification failure when dnf tries to install `gh`.

3. It replaces both copies of `gh.asc` with GitHub's current keyring and points both repository configurations at the official keyring URL.

4. Both ways dnf can obtain the key currently supply the same expired key. Updating both addresses the failure whether the key comes from the bundled file or the repository.

5. I'd check the new fingerprint against GitHub's published signing key and confirm both states complete on fresh installations and on systems that already have the expired key.

6. I skimmed the fingerprint and checksum table and this sentence: “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in Fedora containers without any manual check.”

7. Yes. I'd want to see whether both Salt states were run to completion on Qubes and whether the tests covered systems with the old key already imported.
