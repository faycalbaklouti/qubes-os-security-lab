# Council XEN-QI-5-03-issue, round 2 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-5-03-issue/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- DELETE " or `sys-usb-dm`"
- REPLACE "The qube would first have to compromise QEMU, which wasn't demonstrated." WITH "The qube must first compromise QEMU, which wasn't demonstrated."
- REPLACE "No security impact demonstrated: the only effect is a crash. The crash takes down every qube." WITH "No security impact demonstrated: the only effect is a crash that takes down every qube."
- REPLACE "Use a test system only, because the request crashes an affected host." WITH "Use a test system only. The request crashes affected hosts."
- REPLACE "The proof uses the probe `dmprobe` and the scripts `shipped-hypervisor/scripts/dm-install.sh`, `dm-run.sh`, `dmcmd.sh` and `restore-stubdom.sh`." WITH "The proof uses `dmprobe` and its test scripts."
- REPLACE "Xen crashes with `GENERAL PROTECTION FAULT` in `pci_enable_msi`, and the whole host goes down." WITH "Xen crashes with `GENERAL PROTECTION FAULT` in `pci_enable_msi`."

### Reader

1. A compromised QEMU in an HVM qube’s stub domain can crash the entire Qubes host with a malformed interrupt request. The reporter demonstrated the crash by replacing QEMU with a test program, not by compromising stock QEMU.

2. Users running HVM qubes with an attached MSI-capable PCI device, such as `sys-net`, could lose every running qube if the corresponding QEMU is compromised. The reported impact is denial of service only.

3. A test build adds a vector count check that rejects the malformed request with `-EDOM` instead of crashing Xen. No patch is proposed for merging here.

4. The existing validation covers only automatically allocated interrupt numbers. The additional check covers requests that bypass it.

5. Has the crash been reproduced on the listed 4.19.6-9 package or physical hardware? Does the fix preserve legitimate multi-MSI requests? Is the reporter planning to submit the bug to Xen upstream?

6. I would have skimmed these sentences:
   - “The proof uses `dmprobe` and its test scripts.”
   - “The same restriction remains in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.”
   - “Written with AI assistance: AI tools found the bug, ran the crash tests and checked the upstream source, and Claude Opus 5.5 wrote this report, which GPT 6.3 Astra reviewed.”

7. There is no “Testing and verification” section in the rendered issue. I would open the linked proof page to check the crash trace, the test environment and the result with the additional validation.
