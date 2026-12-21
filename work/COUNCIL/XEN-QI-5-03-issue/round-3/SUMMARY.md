# Council XEN-QI-5-03-issue, round 3 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-5-03-issue/round-3/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This affects stub domains such as `sys-net-dm` or `sys-usb-dm` when the qube has an attached MSI-capable PCI device." WITH "The qube needs an attached MSI-capable PCI device, as in `sys-net` or `sys-usb`."
- REPLACE "The qube must first compromise QEMU, which wasn't demonstrated." WITH "Compromising QEMU first is required but wasn't demonstrated."
- REPLACE "No security impact demonstrated: the only effect is a crash that takes down every qube." WITH "No security impact demonstrated: the crash takes down every qube."
- REPLACE "The proof uses the probe `dmprobe` and the scripts" WITH "The proof uses `dmprobe` and"
- REPLACE "The multi-MSI vector count check is in `allocate_pirq()` in `xen/arch/x86/irq.c` (staging lines 2924-2969)." WITH "`allocate_pirq()` checks the multi-MSI vector count (`xen/arch/x86/irq.c`, staging lines 2924-2969)."
- REPLACE "It runs only in the `pirq < 0` branch, so a request with an explicit pirq number skips it." WITH "The check runs only when `pirq < 0`, so an explicit pirq skips it."
- REPLACE "A rebuild with a count check refused the request with `-EDOM`, and the host stayed up." WITH "A rebuild with the check returned `-EDOM` and kept the host running."
- REPLACE "I haven't reported this to the Xen Project." WITH "I haven't reported this upstream."

### Reader

1. A compromised QEMU stub domain can crash the entire Qubes host through a malformed multi-MSI request. A replacement device model reproduced the crash on Qubes OS 4.3.2, but the initial QEMU compromise wasn't demonstrated.

2. Every qube on the host goes down. This requires an HVM qube with an attached MSI-capable PCI device and a compromised device model. Stock QEMU doesn't trigger it.

3. The tested rebuild checks the vector count even when the request specifies a PIRQ. It rejects the malformed request with `-EDOM` instead of crashing.

4. The existing validation only runs when Xen allocates the PIRQ itself. An explicit PIRQ shouldn't exempt the request from the same validation.

5. Has this been reported to Xen upstream? I'd also want confirmation on the current R4.3 package and evidence that valid multi-MSI requests still work with the fix. The issue doesn't link a proposed patch.

6. I would have skimmed these sentences:

   > The proof uses `dmprobe` and `shipped-hypervisor/scripts/dm-install.sh`, `dm-run.sh`, `dmcmd.sh` and `restore-stubdom.sh`.

   > The same restriction remains in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.

   > Written with AI assistance: AI tools found the bug, ran the crash tests and checked the upstream source, and Claude Opus 5.5 wrote this report, which GPT 6.3 Astra reviewed.

7. There is no “Testing and verification” section in the rendered text. I'd open the proof page to check the distinction between what the replacement device model demonstrated and what a compromised stock QEMU could do, and to compare the original and rebuilt hypervisor results.
