# Council RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11387, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 37 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11387/round-1/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An attacker who controls the Git server that a Gentoo template build fetches Qubes sources from can serve an older signed release under the version tag that an ebuild asks for." WITH "An attacker controlling the Git server supplying Qubes sources for a Gentoo template build can serve an older signed release under the tag the ebuild requests."
- REPLACE "By default, that server is github.com over HTTPS." WITH "The default is github.com over HTTPS."
- REPLACE "The overlay's source check accepts the older release. It looks for a trusted signature on any tag that points at the requested tag's commit, not on the requested tag itself." WITH "The overlay accepts the older release because it checks for a trusted signature on any tag pointing to the same commit, not necessarily the requested tag."
- REPLACE "The attacker can only pick among releases that the Qubes developers signed." WITH "The attacker can choose only releases signed by Qubes developers."
- REPLACE "I showed this in a plain clone of the core agent sources, outside Portage." WITH "I reproduced this in a plain core agent clone outside Portage."
- REPLACE "I ran these steps on Ubuntu 24.04 with Git 2.43 and GnuPG 2.4.4." WITH "Tested on Ubuntu 24.04 with Git 2.43 and GnuPG 2.4.4."
- REPLACE "In the core agent clone, point the tag `v4.2.38` at the commit of the older release `v4.2.26`:" WITH "Point `v4.2.38` at the older `v4.2.26` commit:"
- REPLACE "With its head (e122cb9), the same check rejects the moved tag. It still accepts the signed release tag." WITH "At e122cb9, the check rejects the moved tag and accepts the signed release tag."
- REPLACE "This issue now covers only the tag check. The earlier body also described the `gentoo-minimal` net qube problem, and that is now described in the PR." WITH "This issue covers only the tag check. The PR describes the separate `gentoo-minimal` net qube problem."
- REPLACE "The moved tag is a bare commit, and the signed `v4.2.26` tag points at the same commit:" WITH "The moved tag points directly to the same commit as signed tag `v4.2.26`:"

### Reader

1. The Qubes Gentoo overlay can accept an older signed release when an ebuild requests a newer one. It verifies a signature on any tag pointing to the selected commit, rather than checking that the signature authenticates the requested release.

2. Users building Qubes packages through Portage with the Gentoo overlay could install older code under a newer version number if an attacker controls the Git server. The attacker is limited to releases signed by Qubes developers.

3. The linked fix rejects the moved tag and accepts the genuine signed release tag. How it implements that check is not stated.

4. The signature needs to authenticate the release the ebuild requested. A valid signature on another release doesn't establish that.

5. I'd check whether the fix verifies the signed tag's embedded name against the requested version. I'd also want to know whether the result holds in an actual Portage build and whether the `release4.2` overlay is the intended branch for R4.3.

6. I would have skimmed or skipped:
   - “Tested on Ubuntu 24.04 with Git 2.43 and GnuPG 2.4.4.”
   - “Neither R4.3 template repository lists a Gentoo template ([templates-community](https://yum.qubes-os.org/r4.3/templates-community/rpm/), [templates-community-testing](https://yum.qubes-os.org/r4.3/templates-community-testing/rpm/)).”
   - “This issue covers only the tag check.”
   - “The PR describes the separate `gentoo-minimal` net qube problem.”
   - “Written with AI assistance: an AI agent found the bug, ran the steps and wrote this text, and no person checked them by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines” to see the rejection after the fix and the successful check of a genuine release. The visible output shows only the original failure.
