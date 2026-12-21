# Council XEN-QI-5-03-issue-body, round 1 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-5-03-issue-body/round-1/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- DELETE " or `sys-usb-dm`"
- REPLACE "Compromising QEMU first is required but wasn't demonstrated." WITH "The required QEMU compromise wasn't demonstrated."
- DELETE "The proof uses `dmprobe` and `shipped-hypervisor/scripts/dm-install.sh`, `dm-run.sh`, `dmcmd.sh` and `restore-stubdom.sh`."
- REPLACE "I tested this in Qubes OS 4.3.2 under KVM" WITH "I tested under KVM"
- REPLACE "Observed trace (decisive lines; full logs on the proof page)" WITH "Observed trace (full logs on the proof page)"

### Reader

1. A compromised QEMU in an HVM stub domain can crash the entire Qubes host with a malformed multi-MSI request. The reporter reproduced the crash by replacing QEMU with a test program, not by compromising stock QEMU.

2. Users running HVM qubes with an attached MSI-capable PCI device, such as `sys-net`, could lose all running qubes if the device model is compromised. Stock QEMU doesn't send the malformed request.

3. The tested rebuild checks the multi-MSI vector count even when the request specifies a PIRQ. Xen returns `-EDOM` instead of crashing. No upstream fix is proposed here.

4. The existing check only runs when Xen allocates the PIRQ itself. Applying the same check to explicit PIRQs closes that gap.

5. Has this been reported to Xen since the report was written? Does it reproduce on 4.19.6-9 and physical hardware? Does the proposed check preserve valid multi-MSI requests?

6. I would have skimmed these sentences:
   - “The same restriction remains in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.”
   - “Written with AI assistance: AI tools found the bug, ran the crash tests and checked the upstream source, and Claude Opus 5.5 wrote this report, which GPT 6.3 Astra reviewed.”

7. There is no “Testing and verification” section. I'd open “Observed trace” to check the crash and the rebuilt hypervisor's response, particularly because the test replaced QEMU and used emulated hardware.
