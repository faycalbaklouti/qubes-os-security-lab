# Council RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11391, round 3 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 28 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 28 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 36 s |

RESULT: blocking (2 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Don't run another round: this was round 3, so hold the item for the orchestrator with the reader's gaps.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11391/round-3/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I reproduced this in Fedora 41 and 44 containers, where `make iso-templates-cache` accepted" WITH "In Fedora 41 and 44 containers, `make iso-templates-cache` accepted"
- REPLACE "I think the signed ISO built from that cache would contain both RPMs." WITH "A signed ISO built from that cache would likely contain both RPMs."
- REPLACE "I don't know whether release builds set it." WITH "Whether release builds set it is unknown."
- REPLACE "make exits 0 and the RPM is in the template cache." WITH "make exits 0 and caches the RPM."
- REPLACE "`dnf download` does not check signatures, and no later step checks them:" WITH "Neither `dnf download` nor any later step checks signatures:"
- REPLACE "The fix, QubesOS/qubes-builderv2#275, checks the signature of every cached template RPM with the keys of the kickstart's repositories, except the Fedora ones." WITH "QubesOS/qubes-builderv2#275 verifies every cached template RPM against the kickstart's non-Fedora repository keys."

### Reader

1. The ISO builder caches template RPMs without checking their signatures, even when the repository requires signature verification. A compromised mirror could supply untrusted templates to builds that enable `cache.templates`.

2. Builders using `cache.templates`, including the weekly testing configuration, can unknowingly cache unsigned or incorrectly signed RPMs. Whether release builds use this setting is unknown. The published R4.3.0 through R4.3.2 ISOs passed signature checks.

3. The linked PR, qubes-builderv2#275, verifies every cached template RPM against the non-Fedora repository keys specified in the kickstart.

4. `dnf download` skips signature verification, and no later step performs it. The text doesn't explain why all non-Fedora repository keys are appropriate for verifying templates.

5. I'd check whether the accepted keys are restricted to authorized template signers, whether valid templates still build, and whether a full ISO build rejects an invalid template before signing. I'd also confirm which release configurations enable caching.

6. “Written with AI assistance: an AI found the bug, ran the container tests, checked the published ISOs and wrote this text, but no person re-ran the steps.”

7. There is no “Testing and verification” section. I'd open “Stock make iso-templates-cache, Fedora 41” to check the evidence that the target accepted an invalid RPM despite `gpgcheck=1`.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11391/round-3/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The Qubes ISO builder stores template RPMs in its cache even when they lack a valid Qubes signature. The issue is classified as a high-priority security problem.

2. The ISO builder caches RPMs whose authenticity it hasn't established. Who is affected and what happens to those RPMs afterward are not stated.

3. not stated

4. Not stated.

5. Can an invalidly signed RPM reach the finished ISO, or does a later step reject it? Who can supply such an RPM, and under what build configuration?

6. None. I read the entire title.

7. Yes, to see whether the tests demonstrate an effect beyond caching. No testing section is visible here.
