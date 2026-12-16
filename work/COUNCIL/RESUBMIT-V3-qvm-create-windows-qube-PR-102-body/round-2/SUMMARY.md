# Council RESUBMIT-V3-qvm-create-windows-qube-PR-102-body, round 2 (prose, QubesOS/qvm-create-windows-qube), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 47 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-body/round-2/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The out-of-band key check that the installer asks for therefore can't catch a tampered HEAD." WITH "The installer's out-of-band key check therefore can't detect a tampered HEAD."
- REPLACE "The tip of `master` must therefore be signed by a key in `maintainers.asc`." WITH "A key in `maintainers.asc` must sign the tip of `master`."
- REPLACE "The qubes had no internet access, so I used local mirrors of upstream with and without one extra unsigned commit." WITH "The qubes were offline, so I used local upstream mirrors with and without one extra unsigned commit."
- REPLACE "With the tampered mirror, `master` installed the modified program. This branch stopped at the check and installed nothing with either template. Reverting the fix restored `master`'s behaviour." WITH "With the tampered mirror, `master` and this branch with the fix reverted installed the modified program; the fixed branch stopped at verification and installed nothing with either template."
- REPLACE "I didn't test a full installation cloning from GitHub, creating a Windows qube, or starting `install.sh` with `sudo`. All logs and scripts are on the proof page: PROOF_URL" WITH "I didn't test a full install from GitHub, creating a Windows qube or running `install.sh` with `sudo` ([all logs and scripts](PROOF_URL))."

### Reader

1. The installer verifies a historical commit but installs the current repository tip into dom0. This PR makes it verify the commit it actually installs, while still relying on the user to confirm the signing key independently.

2. Users who install or update through `install.sh` can see “Good signature” even when the program they install comes from an unsigned commit. Someone controlling the repository could get their code into dom0 without a maintainer’s signing key.

3. The installer verifies HEAD and stops before copying files into dom0 if the commit is unsigned or its signing key isn’t in `maintainers.asc`. GPG displays the actual signer.

4. Verifying the root commit says nothing about subsequent changes. Verifying HEAD ties the signature to the code being installed. The key list itself still comes from the potentially compromised clone.

5. Does the user get a chance to check the signer’s fingerprint against an independent source before anything is copied into dom0? How will maintainers keep `master` installable after GitHub web merges?

6. “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and on a Linux host, with nothing checked by hand.”

7. Yes. I’d want to see that verification fails before any files reach dom0, and that installation succeeds from a genuine upstream checkout despite the signing requirement.
