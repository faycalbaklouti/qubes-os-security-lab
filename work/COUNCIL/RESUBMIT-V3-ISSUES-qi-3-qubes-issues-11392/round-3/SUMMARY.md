# Council RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11392, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 28 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 24 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11392/round-3/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "install.sh of qvm-create-windows-qube" WITH "qvm-create-windows-qube/install.sh"

### Reader

1. The Windows qube installer reports a good signature. It then installs code from an unsigned commit into dom0.

2. Users running `qvm-create-windows-qube/install.sh` can end up with unsigned code in dom0 despite seeing “Good signature”.

3. Not stated.

4. Not stated.

5. Which commit does the installer verify, and which does it install? Can someone who lacks the signing key control the installed code?

6. None.

7. Yes. I’d want to see the verified and installed commit IDs and evidence that the installer accepts the unsigned commit.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11392/round-3/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A user who checks the output sees" WITH "Users see"
- REPLACE "I reproduced this on bare-metal Qubes OS 4.3.2 with the stock `install.sh` in dom0, as the README says." WITH "I reproduced this with the stock `install.sh` in dom0."
- DELETE ", the commit it installs from,"
- REPLACE "With the fix, the installer refuses any tip not signed by a key in `maintainers.asc`, including GitHub web UI merges." WITH "The fixed installer rejects tips not signed by a key in `maintainers.asc`, including GitHub web UI merges."
- REPLACE "But it reads that key file from the same clone, so an attacker who controls the repository can add their own key and sign `HEAD` with it." WITH "But it reads that file from the same clone, so an attacker controlling the repository can add their own key and sign `HEAD` with it."

### Reader

1. The Windows qube installer verifies the repository’s first commit but installs the script from its latest commit. A compromised repository can therefore supply an unsigned script to dom0 while the installer reports a good signature.

2. Users installing `qvm-create-windows-qube` from a compromised or spoofed repository can unknowingly install unsigned code in dom0, even if they recognize the signer of the original commit.

3. PR #102 verifies `HEAD` instead of the root commit and rejects unsigned tips or tips signed by keys absent from `maintainers.asc`.

4. The signature needs to cover the revision being installed. Checking the root commit says nothing about subsequent changes.

5. I’d check that the installer verifies the exact revision it copies, that the fingerprint prompt makes the remaining trust decision clear, and that rejecting GitHub web UI merges is intentional. I’d also ask whether the maintainer keys could come from a trusted source independent of the clone.

6. I skimmed the disclosure: “Written with AI assistance: AI models found the bug, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There’s no “Testing and verification” section. I’d open “Decisive lines from the dom0 run” to check that the original installer accepted the altered script, the fix rejected it, and a legitimate installation still succeeded.
