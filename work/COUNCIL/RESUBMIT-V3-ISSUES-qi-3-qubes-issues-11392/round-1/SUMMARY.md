# Council RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11392, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 35 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11392/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An attacker who controls the GitHub repository that the installer clones, or a spoofed copy of it, can get unsigned code into dom0 without any maintainer key." WITH "An attacker controlling the GitHub repository the installer clones or a spoofed copy can get unsigned code into dom0 without a maintainer key."
- REPLACE "`install.sh` checks only the signed root commit from 2019 and then copies the `HEAD` version of the script to dom0." WITH "`install.sh` checks only the signed 2019 root commit but copies the script from `HEAD` to dom0."
- REPLACE "I showed this on bare-metal Qubes OS 4.3.2 by running the stock `install.sh` in dom0, as the README says." WITH "I reproduced this on bare-metal Qubes OS 4.3.2 with the stock `install.sh` in dom0 as documented."
- REPLACE "in the template that the resources qube is based on." WITH "in the resources qube's template."
- REPLACE "In the same template, serve that copy instead of GitHub, then shut the template down:" WITH "In that template, serve the copy instead of GitHub, then shut it down:"
- REPLACE "The installer stops because the newest commit isn't signed by a maintainer key, and it copies nothing to dom0." WITH "The installer rejects `HEAD` without a maintainer signature and copies nothing to dom0."
- REPLACE "With it, the same tampered copy stopped at the check, and the signed upstream tip 3da35c5 still installed." WITH "The fix rejected the same tampered copy but installed the signed upstream tip 3da35c5."
- REPLACE "A tip that isn't signed by a key in `maintainers.asc`, such as a GitHub web UI merge, will then be refused." WITH "The fix rejects tips without a signature from a key in `maintainers.asc`, including GitHub web UI merges."

### Reader

1. The Windows qube installer verifies the signature on the repository’s first commit but installs the script from its latest commit. Someone who controls the repository or supplies a spoofed copy can therefore put unsigned code in dom0 while the installer reports a good signature.

2. Users who follow the documented installation procedure can end up with a modified script in dom0 even if they check the signature output. The attacker doesn’t need a maintainer’s signing key.

3. QubesOS/qvm-create-windows-qube#102 verifies `HEAD` and rejects commits without a signature from a key in `maintainers.asc`.

4. The signature needs to cover the commit that supplies the installed script. A valid signature on the root commit says nothing about subsequent changes.

5. I’d check that the installer copies from the exact commit it verified. I’d also ask how maintainers plan to handle GitHub web UI merges, since the fix rejects them.

6. “I reproduced this on bare-metal Qubes OS 4.3.2 with the stock `install.sh` in dom0 as documented.”

   “Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There’s no “Testing and verification” section. I’d open “Decisive lines from the dom0 run” to confirm that the original installer accepted the modified script and the fix rejected it while still accepting the signed upstream tip.
