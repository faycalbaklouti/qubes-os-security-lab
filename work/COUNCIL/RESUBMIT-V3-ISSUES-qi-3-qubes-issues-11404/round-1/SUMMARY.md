# Council RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11404, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 48 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11404/round-1/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The UpdateVM can't sign anything. It does decide which files dom0 receives as updates, so it can pick devel builds that Qubes already signed and that are newer than the R4.3 builds of many dom0 packages." WITH "The UpdateVM can't sign anything, but it chooses which files dom0 receives as updates. For many dom0 packages, Qubes has already signed devel builds newer than the R4.3 builds."
- REPLACE "This works because a fresh R4.3 dom0 trusts two keys that no dom0 repository uses:" WITH "A fresh R4.3 dom0 trusts two keys no dom0 repository uses:"
- REPLACE "Dom0 has only the keys that its repository files name (Fedora 41, Qubes 4.3 and Qubes 4.3 unstable), and it refuses the devel build." WITH "Dom0 has only the keys listed in its repository files (Fedora 41, Qubes 4.3 and Qubes 4.3 unstable) and refuses the devel build."
- REPLACE "Dom0 has five keys, and it accepts the devel build and offers it as an upgrade." WITH "Dom0 has five keys, accepts the devel build and offers it as an upgrade."
- REPLACE "Step 1 shows that the installer's `%post` scripts imported the last three keys:" WITH "Step 1: The installer's `%post` scripts imported the last three keys:"
- DELETE "Dom0 needs neither key."
- REPLACE "QubesOS/qubes-core-admin-linux#254 was merged into main on 15 Dec 2026, and it makes dom0 check update packages only against the keys of the repositories the update uses." WITH "QubesOS/qubes-core-admin-linux#254 merged into main on 15 Dec 2026. It limits dom0's package signature checks to keys from the repositories used for that update."

### Reader

1. A fresh Qubes OS 4.3.2 installation trusts two signing keys that its dom0 repositories don't use. A compromised UpdateVM can exploit that trust to offer an already signed development build as a dom0 upgrade.

2. Users of a fresh, default R4.3.2 installation can receive development packages through normal dom0 updates if their UpdateVM is compromised. The test demonstrated acceptance of an upgrade, not installation or arbitrary code execution.

3. The installer fix restricts which keys it imports. A second fix removes the two extra keys from existing installations. A third fix, already merged into main, restricts signature checks to keys belonging to the repositories used for each update.

4. The installer imports every key file it finds, including keys intended for other purposes. Templates have their own verification mechanism, and users who opt into development repositories get the development key separately.

5. I'd check that the cleanup preserves deliberately enabled development repositories, that development ISOs still work, and that ordinary dom0 and template updates succeed after both fixes. I'd also ask whether the signature verification change will reach R4.3.

6. I would have skimmed these sentences:

   > `qubes-release` started shipping the devel key file for the devel ISOs in #10973, so that glob now imports the key on stable installs too.

   > This is #8632 again: `qubes-release` now imports keys by name, but the installer still uses the glob.

   > Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.

7. There is no “Testing and verification” section in the rendered issue. I'd open the linked proof page to check whether the actual patches were tested on fresh and existing installations, since the visible text establishes that manually removing the keys works.
