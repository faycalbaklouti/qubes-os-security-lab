# Council RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11387, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 35 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11387/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The overlay accepts the older release because it checks for a trusted signature on any tag pointing to the same commit, not necessarily the requested tag." WITH "The overlay accepts a trusted signature on any tag pointing to the same commit, not just the requested tag."
- REPLACE "Portage could then build and install older code under the newer version number." WITH "Portage could build and install older code under the newer version."
- REPLACE "I reproduced this in a plain core agent clone outside Portage." WITH "Reproduced in a plain core agent clone outside Portage."
- REPLACE "The check fails for the moved tag `v4.2.38`." WITH "The check rejects the moved tag."
- REPLACE "QubesOS/qubes-gentoo#41 checks the signature of the requested tag itself, so another tag on the same commit no longer counts." WITH "QubesOS/qubes-gentoo#41 requires a signature on the requested tag itself."
- REPLACE "This issue covers only the tag check. The PR describes the separate `gentoo-minimal` net qube problem." WITH "This issue covers only the tag check. The PR also covers the `gentoo-minimal` net qube problem."

### Reader

1. An attacker controlling the Git server used for a Gentoo template build can substitute an older Qubes release for the requested one. The overlay accepts the substitution because it checks for a trusted signature on any tag pointing to the commit.

2. People building Qubes components through the Gentoo overlay could install older code under a newer version number. The attacker is limited to releases signed by Qubes developers. The verification failure was reproduced outside Portage.

3. QubesOS/qubes-gentoo#41 requires a signature on the requested tag itself.

4. A trusted signature on another tag proves that a developer signed the commit as part of a release, but it doesn't establish that the commit belongs to the requested release.

5. I'd check whether the fix verifies that the signed tag object names the requested release. I'd also want an actual Portage build confirming that the substitution fails and a legitimate release still builds. The proof link is still `PROOF_URL`.

6. I would have skimmed these sentences:
   - “The default is github.com over HTTPS.”
   - “Tested on Ubuntu 24.04 with Git 2.43 and GnuPG 2.4.4.”
   - “The PR also covers the `gentoo-minimal` net qube problem.”
   - “Written with AI assistance: an AI agent found the bug, ran the steps and wrote this text, and no person checked them by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines” to see the rejection and successful verification results for the fix.
