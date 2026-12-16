# Council RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11391, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 35 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 33 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 98 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 2 | not stated: 2, 3 | 36 s |

RESULT: blocking (3 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11391/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An ISO build that sets `cache.templates` can be attacked by someone who can modify its downloads, either on the network path or through a compromised mirror. That attacker can put template RPMs without a valid Qubes signature into the template cache." WITH "An attacker who can modify downloads on the network path or through a compromised mirror can put template RPMs without a valid Qubes signature into the cache of an ISO build that sets `cache.templates`."
- REPLACE "I tested this in Fedora 41 and Fedora 44 containers. In both, `make iso-templates-cache` accepted an unsigned template RPM and also one signed with an unrelated key." WITH "In Fedora 41 and 44 containers, `make iso-templates-cache` accepted an unsigned template RPM and one signed with an unrelated key."
- REPLACE "The target exited 0, even though the repository file has `gpgcheck=1`." WITH "It exited 0 despite `gpgcheck=1` in the repository file."
- REPLACE "The build then signs the ISO made from that cache, so I think that ISO would contain both RPMs." WITH "I think the signed ISO built from that cache would contain both RPMs."
- REPLACE "Build a test template RPM, either unsigned or signed with a key that is not a Qubes template key." WITH "Build a test template RPM, unsigned or signed with a non-Qubes template key."
- REPLACE "`dnf download` does not check signatures, and nothing checks the downloaded template RPMs afterwards:" WITH "`dnf download` does not check signatures, and no later step checks them:"

### Reader

1. The Qubes ISO builder accepts template RPMs without a valid Qubes signature when `cache.templates` is enabled. The report demonstrates this in the cache step, but whether those RPMs reach a signed ISO remains unverified.

2. Someone who controls a mirror or can modify downloads in transit can put untrusted template RPMs into an ISO builder’s cache. The weekly testing configuration enables this feature. Whether release builds use it is unknown, and the published R4.3.0 through R4.3.2 ISOs passed signature checks.

3. Not stated. The issue links to qubes-builderv2#275 but doesn’t describe what the patch changes.

4. Not stated. The issue explains why `gpgcheck=1` is insufficient, but not why the linked fix takes its particular approach.

5. I’d check whether the fix rejects both unsigned RPMs and RPMs signed by unrelated keys while accepting legitimate Qubes templates. I’d also want to know whether release builds enable caching and whether a full ISO build performs any subsequent signature checks.

6. “Written with AI assistance: an AI found the bug, ran the container tests, checked the published ISOs and wrote this text, but no person re-ran the steps.”

7. There’s no “Testing and verification” section. I’d open “Stock make iso-templates-cache, Fedora 41” to confirm that the target succeeded and cached the untrusted RPM despite the repository settings.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11391/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. The Qubes ISO builder can cache template RPMs that lack a valid Qubes signature. The report classifies this as a high-priority security issue.

2. People building Qubes ISOs can end up with unverified template RPMs in their cache. Whether those RPMs reach the resulting ISO is not stated.

3. Not stated.

4. Not stated.

5. Can an attacker supply such an RPM? Does the builder reuse it without checking its signature before including it in an ISO? What evidence supports the high priority?

6. None.

7. Yes. I’d want to see whether the builder merely caches the RPM or also trusts it during a subsequent build. No testing section is visible in the supplied text.
