# Council XEN-QI-5-03-issue, round 1 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 39 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 24 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-5-03-issue/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Affected stub domains are those of qubes with an attached PCI device that has MSI, such as `sys-net-dm` or `sys-usb-dm`." WITH "This affects stub domains such as `sys-net-dm` when the qube has an attached MSI-capable PCI device."
- REPLACE "The stock QEMU never sends it, so the qube would have to compromise QEMU first, which wasn't demonstrated." WITH "Stock QEMU never sends it. The qube would first have to compromise QEMU, which wasn't demonstrated."
- REPLACE "I ran a test program in place of QEMU in the stub domain of the default `sys-net`, and it crashed the shipped Qubes OS 4.3.2 hypervisor." WITH "A test program replacing QEMU in the default `sys-net` stub domain crashed the shipped Qubes OS 4.3.2 hypervisor."
- REPLACE "For the user, Xen goes down and takes every qube with it." WITH "The crash takes down every qube."
- DELETE "2. The proof uses the probe `dmprobe` and the scripts `shipped-hypervisor/scripts/dm-install.sh`, `dm-run.sh`, `dmcmd.sh` and `restore-stubdom.sh`."
- REPLACE "1. Follow the proof page:" WITH "Follow the proof page:"
- REPLACE "Xen refuses the request with an error, and the host keeps running." WITH "Xen returns an error and the host keeps running."
- REPLACE "There is no fix upstream and no XSA." WITH "No upstream fix or XSA exists."
- REPLACE "The count check is still limited to that branch in" WITH "The same restriction remains in"

### Reader

1. **What is this about?** A compromised QEMU stub domain can crash the entire Qubes host by sending Xen a malformed interrupt request. The report demonstrates the crash with a replacement for QEMU, not a compromise of stock QEMU.

2. **What goes wrong today, and for whom?** Every qube on the host goes down. The trigger requires an HVM qube with an attached MSI-capable PCI device and control of its device model, as demonstrated with `sys-net`.

3. **What does the change do?** An experimental Xen rebuild checks the requested vector count even when the request specifies a PIRQ. It rejects the malformed request with `-EDOM` instead of crashing. No upstream fix is proposed here.

4. **Why this approach?** Xen already checks the vector count when allocating a PIRQ, but requests specifying one bypass that check.

5. **What would you check or ask before merging?** This is an issue, not a merge request. I'd ask whether the crash reproduces on the listed 4.19.6-9 package, whether valid multi-MSI requests still work with the check, and who will report the bug upstream.

6. **Which sentences would I skim or skip?**

   - “Upstream Xen allows this request from a device model (`XSM_DM_PRIV`).”
   - “The same restriction remains in xen.git staging 4d908c5ec8 (18 Dec), stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.”
   - “The Xen contributor guide treats defects that need "the privileges of a device-model or stub domain over its target domain" as ordinary bugs to fix in public (`AGENTS.md` section 5.1 in xen.git staging).”
   - “Written with AI assistance: AI tools found the bug, ran the crash tests and checked the upstream source, and Claude Opus 5.5 wrote this report, which GPT 6.3 Astra reviewed.”

7. **Would I open “Testing and verification”?** Yes, but there's no such fold in the rendered issue. I'd open the linked proof page to check the test setup, the crash trace and the result with the additional check.

## title.txt

Cut text: `/srv/lanes/council/XEN-QI-5-03-issue/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. A compromised stub domain can crash the Xen hypervisor. The trigger is a multi-MSI request for zero vectors.

2. Xen crashes, affecting the entire host. Which Qubes configurations are affected is not stated.

3. Not stated.

4. Not stated.

5. Was this reproduced on a stock Qubes installation? Which Xen versions and configurations are affected? Does the proposed fix preserve valid multi-MSI requests?

6. None.

7. Yes. I'd want to see evidence of the host crash and the result with the fix applied. No such section is visible here.
