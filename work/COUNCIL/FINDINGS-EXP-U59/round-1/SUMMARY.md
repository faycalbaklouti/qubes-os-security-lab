# Council FINDINGS-EXP-U59, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 31 cuts applied, 0 not found | - | - | 43 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U59/round-1/cut-docs-prose.patch` (31 cuts applied, 0 not found in the text).

### Cuts

- DELETE "Everything else it tested held."
- DELETE "All four bugs stay in this tracker."
- REPLACE "The audit also ran two known failure cases of `qubes-firewall` on the minimal templates. They leak there as they do on the full templates, over IPv6 too." WITH "Two known `qubes-firewall` failures also leaked traffic on minimal templates, including IPv6, as on full templates."
- REPLACE "The workaround is a drop-in for the uplink unit in the gateway template. It makes the uplink skip its start when the Whonix firewall left its failure marker in the same boot." WITH "A drop-in for the gateway template's uplink unit prevents startup if the Whonix firewall left a failure marker during that boot."
- REPLACE "The counts of the restarts depend on timing, and these ran with KSM off." WITH "Restart counts depend on timing. KSM was off."
- REPLACE "The audit ran twice, with different models. The second run repeated the Whonix finding with its own qubes and scripts, and it corrected two points of the first. Its results stand." WITH "A second model reproduced the Whonix finding with its own qubes and scripts and corrected two claims from the first run."
- REPLACE "But its capture of that step holds no packet at all, not even Tor traffic, so it showed nothing." WITH "The capture was empty, even of Tor traffic, so it proved nothing."
- REPLACE "No fuzzing was part of this audit." WITH "Fuzzing."
- REPLACE "Of five failures of the firewall qube, two let forbidden packets through, as they do on the full templates: `qubes-firewall` failing at start, and restarts of `qubes-firewall`. The other three leaked nothing." WITH "As on full templates, only two of five failures let forbidden packets through: `qubes-firewall` failing to start and `qubes-firewall` restarts."
- DELETE "The two leaking cases are known and have their own records."
- REPLACE "This record adds the minimal templates and the IPv6 side to them." WITH "This record adds minimal-template and IPv6 results."
- REPLACE "The tests ran on Qubes OS 4.3.2 on bare metal with KSM off, which matters for the restarts: their counts depend on timing." WITH "The tests ran on Qubes OS 4.3.2 on bare metal with KSM off because restart counts depend on timing."
- DELETE "The tables of that service are missing from the list of tables."
- REPLACE "Two net qubes from the same two templates ran `qubes-firewall` for a client connected to them directly." WITH "One net qube per template ran `qubes-firewall` for a directly connected client."
- REPLACE "The DNS queries of the Fedora run didn't leave the net qube." WITH "Fedora's DNS queries stayed in the net qube."
- REPLACE "A second run of these cases. The audit's second run added the counts again from the raw summaries and didn't repeat the runs." WITH "A repeat of these tests. The second audit run only rechecked the counts against the raw summaries."
- REPLACE "A later test on bare metal, on 15 December 2026, captured the traffic." WITH "A bare-metal test on 15 December 2026 captured the traffic."
- REPLACE "A later audit recorded four more templates with the same scripts. It also checked live how a Whonix 18 workstation opens a desktop entry. Nothing new was found, and no security issue." WITH "The audit used the same scripts on four more templates and tested how a live Whonix 18 workstation opens a desktop entry. It found no new bug or security issue."
- DELETE "These differences matter most:"
- REPLACE "The Whonix 18 gateway template loads AppArmor with 28 profiles in enforce mode, and the workstation template with 26." WITH "AppArmor enforces 28 profiles on the Whonix 18 gateway template and 26 on the workstation template."
- REPLACE "When the Whonix firewall can't load at boot and its fallback lockdown can't load either, sys-whonix still gives its network uplink an address and a default route." WITH "If the Whonix firewall and its fallback lockdown both fail at boot, sys-whonix still gives its uplink an address and a default route."
- REPLACE "Programs that run in sys-whonix itself can then reach the network without Tor." WITH "Programs in sys-whonix can then reach the network without Tor."
- REPLACE "The one unit that requires the Whonix firewall is `qubes-whonix-network.service`, and it sets up the internal interface, not `eth0`." WITH "Only `qubes-whonix-network.service` requires the Whonix firewall. It sets up the internal interface, not `eth0`."
- DELETE "Upstream knows about the gap."
- REPLACE "A search on 15 December 2026 found no pull request by anyone that changes the uplink side." WITH "A search on 15 December 2026 found no pull request changing the uplink."
- DELETE "The last column is the lockdown doing its job."
- REPLACE "The drop-in adds no `Requires=`. That is the part Whonix disabled in its own attempt, because it broke networking on package upgrades." WITH "The drop-in omits `Requires=` because Whonix disabled it after it broke networking on package upgrades."
- REPLACE "The first run found the gap in four sys-whonix runs of its own, on the same test system and dom0 boot, with qubes from the same two Whonix templates." WITH "The first audit found the gap in four sys-whonix tests on the same system and dom0 boot, using the same two Whonix templates."
- REPLACE "The second run corrected two points of the first, and its results stand:" WITH "The second run corrected two claims:"
- REPLACE "But its capture of that step holds no packet at all, not even Tor traffic, so it shows nothing." WITH "The capture was empty, even of Tor traffic, so it proves nothing."
- REPLACE "the record of each run of the second run, with the state of `gateway`, the boot order, the probe results and the counts." WITH "each test in the second audit, with the state of `gateway`, boot order, probe results and counts."

### Reader

1. This documents a follow-up audit of Whonix and minimal-template networking on Qubes OS 4.3.2. It found one new Whonix boot failure, confirmed two known firewall failures on minimal templates and corrected two conclusions from the first audit run.

2. If both the Whonix firewall and its fallback lockdown fail at boot, programs running in sys-whonix can send traffic outside Tor. Workstations behind it lose connectivity but showed no direct traffic leak. On Debian and Fedora minimal templates, a failed firewall startup or restart lets client qubes send packets their rules forbid.

3. It adds the audit report, test results, supporting records and a tested Whonix workaround. It also extends the earlier template comparison. It doesn't change the shipped software.

4. The earlier minimal-template traffic test was inconclusive and omitted Whonix. The workaround checks for a firewall failure marker before starting the uplink because a stronger service dependency previously broke networking during package upgrades. The existing upstream requests already cover the problems.

5. I'd ask for clarification on four points:

   - Does “Workstations behind sys-whonix aren't affected” mean only that no traffic escaped? Their Tor checks timed out, so they were affected.
   - What supports the categorical claim that nothing outside sys-whonix can cause the failure? The tests injected it.
   - Why does the opening say “no security issue” rather than “no security impact demonstrated”? The distinction matters given the existing upstream security label and the observed forbidden traffic.
   - Does the desktop-entry test establish only which handler was selected? The text says FeatherPad opened the files but later says it never started.

6. I would have skimmed these sentences:

   - “Nothing was sent upstream.”
   - “The audit continues the [audit of the Debian 13, GNOME and minimal templates](exp-u40-2026-12-14.md) of 14 December 2026.”
   - “The last three rows are in the [template comparison][cmp], the Whonix rows in the [uplink record][f1], and the others in the [minimal-template record][f2].”
   - “The two templates were installed for this test and removed afterwards.”
   - “The audit ran twice, with different models.”
   - “The test qubes had unique names on a test system that other tests share.”
   - “Work directories and the names of test systems were replaced in the same way.”
   - “Written with AI assistance.”

7. There is no collapsed “Testing and verification” section in the supplied text. I'd open one if present to check the evidence for workstation isolation, the workaround's normal-use results and the distinction between independently reproduced findings and counts checked against existing summaries.
