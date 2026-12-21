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
