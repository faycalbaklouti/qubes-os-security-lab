# Council XEN-QI-5-05-issue, round 3 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 25 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 29 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-5-05-issue/round-3/cut-body.md` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. A compromised QEMU in an HVM qube’s stub domain can crash the entire Qubes host because Xen assumes a PCI device supports MSI-X without checking. The report demonstrates the crash on Qubes OS 4.3.2 and shows that a capability check prevents it.

2. Users running HVM qubes with both an MSI-only PCI device and an MSI-X device can lose the entire host if QEMU in the stub domain is compromised. How common that configuration is on real hardware is unknown.

3. The tested fix checks for MSI-X support and rejects an invalid interrupt bind with `-EINVAL` instead of crashing Xen. No upstream fix is reported.

4. The device lacks the MSI-X state that Xen tries to read. Checking the capability prevents that invalid access.

5. I’d check whether the current R4.3 package was tested or assessed from source, whether valid MSI and MSI-X bindings still work, and whether Xen upstream has been notified. I’d also ask why the report says “No security impact demonstrated” rather than distinguishing the demonstrated host denial of service from an isolation breach.

6. I would have skimmed these sentences:
   - “The proof runs `shipped-hypervisor/scripts/dm-install.sh`, `dm-run.sh` (`05`), `dmcmd.sh` and `restore-stubdom.sh`, with the probe `dmprobe`.”
   - “The unchecked read is still in xen.git staging 4d908c5ec8, stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.”
   - “Written with AI assistance: AI agents read the Xen source, ran the tests and searched xen.git and qubes-issues, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra and Gemini 4 Neon reviewed it.”

7. There’s no “Testing and verification” section. I’d open “Observed trace” to compare the shipped hypervisor, the unmodified rebuild and the checked rebuild.

## title.txt

Cut text: `/srv/lanes/council/XEN-QI-5-05-issue/round-3/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. A compromised stub domain can crash the Xen hypervisor. The reported condition is that its qube has an MSI-only PCI device.

2. Xen can crash, affecting the entire host rather than just the qube with the device.

3. Not stated.

4. Not stated.

5. Which Qubes and Xen versions are affected? Has the host crash been reproduced on real hardware? Does the proposed fix preserve normal operation of MSI-only devices?

6. None.

7. Yes. I'd want to see evidence of the host crash and the conditions required to trigger it. No testing section is visible in the supplied title.
