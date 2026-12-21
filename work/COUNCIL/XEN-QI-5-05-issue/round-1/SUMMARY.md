# Council XEN-QI-5-05-issue, round 1 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 35 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 23 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 26 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-5-05-issue/round-1/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The current 4.19.6-9.fc41 is affected too." WITH "Current 4.19.6-9.fc41 is also affected."
- REPLACE "A compromised QEMU in the stub domain of an HVM qube can crash Xen, and with it the whole host." WITH "A compromised QEMU in an HVM qube's stub domain can crash Xen and the host with one interrupt bind."
- REPLACE "Two things must be true first: QEMU is already compromised, and the qube has an MSI-only device plus at least one MSI-X device." WITH "The qube must have both an MSI-only device and at least one MSI-X device."
- REPLACE "I did not check how often real hardware puts both kinds of device in one qube." WITH "I didn't check how common this combination is on real hardware."
- DELETE "For the user: one interrupt bind from that stub domain crashes Xen, and every qube goes down with it."
- REPLACE "A rebuild with such a check returned `-EINVAL` and stayed up. An unmodified rebuild crashed the same way as the shipped build." WITH "A rebuild with the check returned `-EINVAL` and stayed up. An unmodified rebuild crashed like the shipped build."
- REPLACE "Upstream: there is no fix and no XSA." WITH "No upstream fix or XSA."
- REPLACE "I have not reported this to the Xen Project." WITH "I haven't reported this to the Xen Project."

### Reader

1. A compromised QEMU stub domain can crash the entire Qubes host through an interrupt request that Xen fails to validate. The report demonstrates the crash on Qubes OS 4.3.2 and describes a successful test of a proposed fix.

2. Users running an HVM qube with both MSI-only and MSI-X PCI devices can lose the whole host if that qube's QEMU is compromised. How common that configuration is on physical hardware is unknown.

3. The tested change checks whether the device supports MSI-X and rejects an invalid request with `-EINVAL` instead of crashing Xen. No upstream fix is reported.

4. Xen assumes the device has MSI-X state when it may not. Checking that assumption prevents the null pointer dereference.

5. I'd ask how the reporter established that 4.19.6-9 is affected, whether the proposed fix preserves normal interrupt handling, and whether the Xen Project has since been notified. I'd also ask whether the intended claim is that only denial of service was demonstrated, rather than no security impact at all.

6. I skimmed these sentences:

   - “The proof runs `shipped-hypervisor/scripts/dm-install.sh`, `dm-run.sh` (`05`), `dmcmd.sh` and `restore-stubdom.sh`, with the probe `dmprobe`.”
   - “The unchecked read is still in xen.git staging 4d908c5ec8, stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.”
   - “Written with AI assistance: AI agents read the Xen source, ran the tests and searched xen.git and qubes-issues, Claude Opus 5.5 wrote this text and GPT 6.3 Astra reviewed it.”

7. Yes, but there's no “Testing and verification” fold in the rendered issue. I'd open the proof page to compare the shipped, unmodified rebuild and fixed rebuild results, and to distinguish tested versions from source-only assessments.

## title.txt

Cut text: `/srv/lanes/council/XEN-QI-5-05-issue/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. A compromised stub domain can crash the Xen hypervisor. This requires its qube to have an MSI-only PCI device.

2. Xen can crash for users running qubes with MSI-only PCI devices if the corresponding stub domain is compromised.

3. Not stated.

4. Not stated.

5. Does this reproduce on a supported Qubes release with physical hardware? How common is the affected configuration, and what justifies the low priority for a hypervisor crash?

6. None.

7. Yes. I'd want to see evidence of the Xen crash and the device configuration required to trigger it. No such section is visible here.
