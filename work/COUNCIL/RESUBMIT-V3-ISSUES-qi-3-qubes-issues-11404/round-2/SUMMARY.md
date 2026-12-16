# Council RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11404, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 28 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11404/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. Fresh Qubes OS 4.3 installations trust the RPM signing keys for development and community templates in dom0. The issue rates this as a medium-priority security problem.

2. Newly installed R4.3 systems trust those keys by default. What that trust allows and how it could affect users are not stated.

3. Not stated.

4. Not stated.

5. Are these keys trusted for all RPMs or only for specific repositories? What can a holder of either key get dom0 to install, and under what conditions? Is this trust intentional?

6. None.

7. Yes, if available. I’d want to see evidence of what dom0 accepts under each key on a fresh installation. No testing section is visible in the supplied text.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11404/round-2/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The UpdateVM can't sign anything, but it chooses which files dom0 receives as updates." WITH "The UpdateVM can't sign packages but chooses which ones dom0 receives."
- REPLACE "For many dom0 packages, Qubes has already signed devel builds newer than the R4.3 builds." WITH "Many dom0 packages already have newer Qubes-signed devel builds than their R4.3 versions."
- REPLACE "On R4.3, dom0 accepts an update package signed by any key in its RPM database." WITH "Dom0 accepts updates signed by any key in its RPM database."
- REPLACE "In the UpdateVM, set up a stand-in for a compromised UpdateVM. Download" WITH "In the UpdateVM, download"
- REPLACE "Then bind-mount it over the real script:" WITH "Bind-mount it over the real script:"
- REPLACE "This is #8632 again: `qubes-release` now imports keys by name, but the installer still uses the glob." WITH "Since #8632, `qubes-release` imports keys by name, but the installer still uses the glob."
- REPLACE "It limits dom0's package signature checks to keys from the repositories used for that update." WITH "It limits dom0's signature checks to keys from that update's repositories."
- REPLACE "With the two keys removed, dom0 refused the same devel build and still accepted the normal R4.3 build." WITH "After removal, dom0 refused the same devel build and accepted the normal R4.3 build."

### Reader

1. A fresh Qubes OS 4.3.2 installation trusts two signing keys that its dom0 repositories don't use. A compromised UpdateVM can exploit that trust to offer an existing Qubes-signed development build as a stable dom0 upgrade.

2. Users with a default R4.3.2 installation and a compromised UpdateVM can receive development packages they never opted into. The test demonstrated acceptance and an upgrade offer, not installation or arbitrary code execution.

3. The installer fix restricts which keys it imports. A separate fix removes the extra keys from existing installations. A third fix, already merged into main, restricts signature checks to keys belonging to the repositories used for that update.

4. The installer imports every key file it finds, including keys intended for other purposes. Importing keys by name avoids that problem. Template verification already uses a separate keyring, and users who opt into development packages get the required key from `qubes-repo-devel`.

5. Does the cleanup preserve the devel key for users who deliberately installed `qubes-repo-devel`? Have fresh installations and upgrades both been tested, including normal dom0 updates and community template installation? Will the repository-specific signature checks reach R4.3?

6. I would have skimmed these sentences:

   > Many dom0 packages already have newer Qubes-signed devel builds than their R4.3 versions.

   > Since #8632, `qubes-release` imports keys by name, but the installer still uses the glob.

   > R4.3.2 as released still accepts the devel build.

   > Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.

7. There is no “Testing and verification” fold in the rendered issue. I would open the linked proof to check how dom0 rejected the development build after key removal and whether the tests covered the proposed fixes themselves.
