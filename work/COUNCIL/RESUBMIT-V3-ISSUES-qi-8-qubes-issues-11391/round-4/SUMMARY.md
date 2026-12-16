# Council RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11391, round 4 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 28 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11391/round-4/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An attacker who can modify downloads on the network path or through a compromised mirror can put template RPMs without a valid Qubes signature into the cache of an ISO build that sets `cache.templates`." WITH "An attacker who can alter downloads in transit or through a compromised mirror can inject template RPMs without a valid Qubes signature into the ISO build cache when `cache.templates` is set."
- REPLACE "I reproduced this in Fedora 41 and 44 containers, where `make iso-templates-cache` accepted an unsigned template RPM and one signed with an unrelated key. It exited 0 despite `gpgcheck=1` in the repository file." WITH "In Fedora 41 and 44 containers, `make iso-templates-cache` accepted an unsigned template RPM and one signed with an unrelated key despite `gpgcheck=1`."
- REPLACE "Serve it from a local repository and point the kickstart's template repository (`qubes-templates-itl`) at it, with `gpgcheck=1` and a `gpgkey` set." WITH "Serve it from a local repository. Point `qubes-templates-itl` in the kickstart at it. Set `gpgcheck=1` and `gpgkey`."
- REPLACE "The builder's kickstart parser wrote this repository file, and the Fedora 44 run (rpm 6.0.2) gives the same results (prefix-fc44.log)." WITH "The builder's kickstart parser wrote this file. Fedora 44 (rpm 6.0.2) gave the same results (prefix-fc44.log)."

### Reader

1. The Qubes ISO builder caches template RPMs without verifying their signatures, even with `gpgcheck=1`. The weekly testing configuration uses this path. The report demonstrates the cache failure but doesn't establish that an affected ISO was built or distributed.

2. Anyone building an ISO with `cache.templates` enabled could unknowingly include a template RPM supplied by a compromised mirror or an attacker who can alter downloads. Whether release builds use this configuration is unknown.

3. QubesOS/qubes-builderv2#275 checks every cached template RPM against the keys configured for non-Fedora repositories in the kickstart.

4. The download command and subsequent build steps don't check signatures, so the builder needs to verify the cached RPMs explicitly. Why all non-Fedora repository keys are appropriate is not stated.

5. I'd check whether the accepted keys are restricted to those authorized to sign templates. I'd also want to see both invalid RPMs rejected, a legitimate template accepted, and a complete ISO build succeed with the fix.

6. I would have skimmed:
   - “The target fails for any template RPM not signed with a Qubes template key.”
   - “make exits 0 and caches the RPM.”
   - “Written with AI assistance: an AI found the bug, ran the container tests, checked the published ISOs and wrote this text, but no person re-ran the steps.”

7. There is no “Testing and verification” section. I'd open “Stock make iso-templates-cache, Fedora 41” to see the evidence that signature checking was enabled when the target accepted the RPM.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11391/round-4/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The "

### Reader

1. The ISO builder caches template RPMs that lack a valid Qubes signature. The issue flags this as a high-priority security problem.

2. The builder caches RPMs without a valid signature. Who is affected and what happens to those RPMs afterward are not stated.

3. Not stated.

4. Not stated.

5. Can an invalid RPM reach the finished ISO, or does a later check reject it? Who controls the RPM source? Does the fix cover existing cache entries as well as new downloads?

6. None.

7. Yes. I’d want to see whether an invalid RPM is actually used to build the ISO and whether valid signed templates still work. No testing section is visible in the supplied text.
