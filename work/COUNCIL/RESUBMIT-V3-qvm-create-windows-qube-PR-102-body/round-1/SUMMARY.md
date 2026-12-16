# Council RESUBMIT-V3-qvm-create-windows-qube-PR-102-body, round 1 (prose, QubesOS/qvm-create-windows-qube), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 42 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-qvm-create-windows-qube-PR-102-body/round-1/cut-body.md` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An attacker who controls the GitHub repository that `install.sh` clones, but holds no maintainer signing key, can get their code into dom0." WITH "An attacker who controls the GitHub repository the installer clones can get their code into dom0 without a maintainer signing key."
- REPLACE "On Qubes OS 4.3.2, I observed `install.sh` from `master` print" WITH "On Qubes OS 4.3.2, `install.sh` from `master` printed"
- REPLACE "and then install the program from an unsigned commit added on top of the signed history." WITH "and installed the program from an unsigned commit atop the signed history."
- REPLACE "The cause is that `install.sh` runs `git verify-commit` on the repository's root commit from 2019, not on HEAD." WITH "`install.sh` runs `git verify-commit` on the 2019 root commit, not on HEAD."
- REPLACE "So the out-of-band key check that the installer asks for can't catch a tampered HEAD." WITH "The installer's out-of-band key check therefore can't catch a tampered HEAD."
- REPLACE "This change verifies HEAD instead. If the tip is unsigned, or signed with a key that isn't in `maintainers.asc`, the installation now stops before anything is copied to dom0." WITH "The installer now verifies HEAD and stops before copying anything to dom0 if HEAD is unsigned or signed with a key outside `maintainers.asc`."
- REPLACE "The key gpg prints is then the one that signed the commit being installed." WITH "gpg now prints the key that signed the installed commit."
- REPLACE "Because of this, the tip of `master` must be signed by a key in `maintainers.asc`." WITH "The tip of `master` must therefore be signed by a key in `maintainers.asc`."
- REPLACE "A merge made in GitHub's web interface would stop the installation, as the web merge `f542537` does with" WITH "GitHub web merges stop installation, as `f542537` does with"
- REPLACE "The keys still come from `maintainers.asc` in the same clone, so someone who controls the repository can add their own key there. The check then passes and gpg prints that key, which is the key the user is asked to verify out of band." WITH "Because `maintainers.asc` comes from the same clone, an attacker controlling the repository can add their own key and sign HEAD with it. The check passes, and gpg prints that key for the user to verify out of band."
- REPLACE "I ran `install.sh` unchanged, as root, in dom0 of a bare-metal Qubes OS 4.3.2 system, with a Fedora 44 and a Debian 13 default template." WITH "I ran `install.sh` unchanged as root in bare-metal Qubes OS 4.3.2 dom0 with Fedora 44 and Debian 13 as default templates."
- REPLACE "The test host has no internet for qubes, so the clone came from local mirrors: the upstream history, and the same history plus one unsigned commit." WITH "The qubes had no internet access, so I used local mirrors of upstream with and without one extra unsigned commit."
- REPLACE "With that tampered mirror, `master` installed the tampered program. This branch stopped at the check and installed nothing, with both templates, and reverting the fix brought back the `master` behaviour." WITH "With the tampered mirror, `master` installed the modified program. This branch stopped at the check and installed nothing with either template. Reverting the fix restored `master`'s behaviour."
- REPLACE "With the upstream mirror, this branch showed Marek's signature on `3da35c5` and installed a program byte-identical to upstream's." WITH "With the upstream mirror, this branch showed Marek's signature on `3da35c5` and installed an exact copy of the upstream program."

### Reader

1. The installer verifies the repository’s first commit but installs the latest one into dom0. This PR makes it verify the commit it actually installs, so an unsigned change can no longer pass on the strength of an older signature.

2. Anyone installing or updating through `install.sh` can unknowingly install attacker-controlled code into dom0 despite seeing “Good signature”. An attacker who controls the cloned repository doesn't need a maintainer’s signing key.

3. The installer verifies HEAD before copying anything into dom0. It rejects unsigned commits and signatures from keys outside `maintainers.asc`. GPG displays the signing key for the user to check independently.

4. HEAD contains the program being installed. Verifying the root commit says nothing about subsequent changes. Checking HEAD also makes the displayed signature relevant to the user's out-of-band key check.

5. How does the user verify the signing key independently before installation proceeds? Since the clone also supplies `maintainers.asc`, I'd check whether replacing that file and signing HEAD with a new key leaves the user a meaningful opportunity to reject the installation. I'd also confirm that maintainers accept the restriction on GitHub web merges.

6. I would have skimmed these sentences:
   - “Every HEAD with that history passes, and the "Good signature" line is the same for all of them.”
   - “The current tip `3da35c5` passes.”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and on a Linux host, with nothing checked by hand.”

7. Yes. I'd want to see which cases were tested on Qubes itself, whether failed verification leaves dom0 untouched, and whether the tests cover a substituted signing key as well as an unsigned HEAD.
