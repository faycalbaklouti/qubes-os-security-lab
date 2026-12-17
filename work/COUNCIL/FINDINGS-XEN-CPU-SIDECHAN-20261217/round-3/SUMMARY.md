# Council FINDINGS-XEN-CPU-SIDECHAN-20261217, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 73 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 52 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-XEN-CPU-SIDECHAN-20261217/round-3/cut-docs-prose.patch` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "It is hardening. Linux adopted it in 2016 on all x86 CPUs, including AMD." WITH "Linux adopted this hardening in 2016 on all x86 CPUs, including AMD."
- REPLACE "The new hardware bugs since 2023 were each fixed by microcode plus small Xen changes, and none needed any of the four options in the issue." WITH "Microcode and small Xen changes fixed every new hardware bug since 2023 without any of the four options in the issue."
- DELETE "The nested re-check below used an AMD CPU identity."
- REPLACE "The verdicts below supersede conflicting claims in the second, wider analysis of the same defaults." WITH "These verdicts supersede conflicting claims in the second, wider analysis."
- REPLACE "confirmed in the source of 4.19.6 and of staging" WITH "confirmed in the 4.19.6 and staging sources"
- DELETE "(found during the verification) "
- REPLACE "The issue itself asks for an evaluation of four defaults and carries `[feat:mid]`." WITH "The issue asks about four defaults and carries `[feat:mid]`."
- REPLACE "The AMD identity was spoofed on Intel silicon under KVM. This shows how the shipped Xen build selects FPU mode and what that does, not how AMD hardware behaves." WITH "Spoofing the AMD identity on Intel silicon under KVM shows how the shipped Xen build selects FPU mode and its effect, not how AMD hardware behaves."
- REPLACE "KSM, which merges identical memory pages, was off (`ksm_run=0`)," WITH "KSM was off (`ksm_run=0`),"
- REPLACE "no memory page merging (KSM off)" WITH "KSM off"
- DELETE "The AMD side rests on Xen's choice under an AMD identity and on the real Zen 4 check above."
- DELETE "Xen reported the expected settings for all three workarounds."
- REPLACE "The folder also keeps the source excerpts behind the verdicts on the [audit notes page](../../docs/audits/xen-cpu-mitigations-review-2026-12-16.md#verification-of-17-december-2026), and read-only checks of two bare-metal Qubes OS 4.3.2 hosts." WITH "This folder includes sources for the [audit verdicts](../../docs/audits/xen-cpu-mitigations-review-2026-12-16.md#verification-of-17-december-2026) and read-only checks of two bare-metal Qubes OS 4.3.2 hosts."

### Reader

1. This reviews which Xen CPU mitigations Qubes OS 4.3 should enable by default. It recommends eager FPU switching because it removes a measurable signal between qubes, and explains why the evidence doesn't justify changing the other defaults.

2. On systems where Xen switches FPU state lazily, a qube can tell whether the previous qube on the same core used AVX. The tests showed activity, not register contents. The AMD default was reproduced using a spoofed CPU identity on Intel hardware, not by running Xen on AMD hardware.

3. It updates the advisory and workarounds, adds a comparison of existing protections and remaining risks, and publishes the Xen 4.19.6-9 test results and source checks. It also corrects earlier recommendations for two ineffective boot options. It doesn't change the shipped Xen configuration.

4. Eager switching eliminated the observed signal, had no measurable cost on the tested Xeon, and follows the direction Linux and Xen have already taken. Its cost on AMD remains unknown. The other proposed changes lack comparable evidence of benefit.

5. Before merging, I'd ask:

   - What supports the claim that Qubes blocks *every* cross-domain CPU attack covered by a Xen advisory? The verification shown is narrower than that conclusion.
   - Why does the options table still describe `ibpb-entry` and `bhb-entry` for dom0 as documented opt-ins when the verification table rejects the previously recommended syntax? Which forms actually work?
   - Does the evidence establish that Xen performs the additional predictor flush at runtime, or only that it reports the setting? The workaround states the former more confidently than the proof supports.
   - What is the “second, wider analysis” that the verdicts supersede? I couldn't identify it from the text.
   - Can the AMD limitation stay prominent wherever the recommendation appears? The distinction between selecting AMD defaults and measuring AMD hardware matters here.

6. I would have skimmed these sentences:

   - “The first record agrees, including its nested Intel Family 15 boot (KSM on at the outer host).”
   - “And two to four new hardware bugs arrive each year.”
   - “Verification of 17 December 2026 covers every claim, the lazy FPU retest on the current R4.3 build and the hardening boot tests.”
   - “These verdicts supersede conflicting claims in the second, wider analysis.”
   - “The other topics in row 13 received no further checks.”
   - “The issue asks about four defaults and carries `[feat:mid]`.”
   - “The finding in row 1 carries the `sec:low` of advisory 77, in line with the `security` label the maintainers gave the issue.”
   - “Merged memory pages don't change what one process reads from its own registers.”
   - “The ISO has no `openssh-server`, so the lab reached dom0 through a small root command runner on a virtio-serial port (lab-agent.py).”
   - “The runner was installed offline, with the Qubes first-run screen masked (offline-fix3.sh).”
   - “The first two boots ran the Xen 4.19.5 of the ISO.”

   I'd also skim the repeated model attribution paragraphs after the first one.

7. Yes, although there's no collapsed “Testing and verification” section in the supplied text. I'd follow the linked test records to check the comparison between lazy and eager switching, the limitations of the spoofed AMD identity, and which conclusions come from boot messages rather than runtime measurements.
