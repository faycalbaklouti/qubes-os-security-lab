# XL-003 summary

All three leads reproduced in a live lab, each in three separate boots: X44-0011-02, X44-0020-01 and V-002-01. LAB.md has the setup, versions, KSM state, commands, decisive lines and the commands to test a fix. No fix was written, and nothing was queued.

| Lead | Verdict | What the lab showed | Runs |
|---|---|---|---|
| X44-0020-01 | reproduced | `SCHEDOP_poll` from a 32-bit PAE PVH guest makes Xen read PDPT slot 4, including the first 8 bytes of the frame after the PDPT's page: -14 with the slot empty, -22 with it pointing at the test's tables | 3 of 3 boots, plus a smoke run |
| V-002-01 | reproduced | `XENMEM_exchange` from the same guest reaches slots 4 and 19, including 0x78 bytes into the next frame | 3 of 3 |
| X44-0011-02 | reproduced | A domain with sys-usb's stub-domain privilege allocated 1570 host MSI IRQs (every free one) through `PHYSDEVOP_map_pirq` on sys-usb's pirq 20. They stayed allocated after it was destroyed. sys-net, restarted, couldn't map MSI-X, and its network card got no interrupts | 3 of 3 |

Where: a private nested Qubes OS R4.4 VM on aws (KVM, Intel VMX) with xen-hypervisor-4.22.0-1.18.fc41, the release build as shipped. KSM was off on aws (`run` = 0, VM with `mem-merge=off`) and in the lab dom0 (`run` = 0). r43 wasn't run; VERIFY.md says its code is the same.

## For the orchestrator

- X44-0011-02: upstream fixed this in xen.git staging `3b5ad9efd286` (per VERIFY.md); r43, r44 and dev-qubes don't have it. The effect shown is a host-wide denial of service for MSI and MSI-X, caused from a device-model (stub) domain and lasting until reboot. Qubes doesn't count DoS alone as a security issue. To test a fix, run `run-boot.sh` on a hypervisor with `3b5ad9efd286` (LAB.md).
- X44-0020-01 and V-002-01, and X44-0066-01 (lane XF44-0066, the same `guest_l3_table_offset()` macro): the runs show the out-of-range PDPT read, including the read past the end of the PDPT's page, but only into a frame the test owns. Whether a qube can turn this into a host crash or a read of another domain's memory, with a foreign frame or a direct-map hole after its PDPT page, wasn't tried. That would be the next step, in a nested lab only. VERIFY.md says upstream staging `4d908c5ec8` still has the same code.
- Duplicate check: no item in docs/submissions.md and none in the JUDGE-QUEUE items, claimed, done or held dirs names `map_domain_pirq`, `allocate_and_map_msi_pirq`, `guest_l3_table_offset`, `compat_poll` or the three lead ids.
- No text for posting was prepared, so the style check wasn't run and there are no WARNs to answer.

## Lab resources

Created and removed on aws: the nested VM (qemu `qubes-XL-003`), its qcow2 overlay, this lane's ssh key and all of /srv/e2e/XL-003. The p855 base disk was only read, as the overlay's backing file; its mtime is still 2026-12-17 18:28:47. Not used: perf2bm, perf3bm and amd1bm (only read-only state checks at the start) and no locks. The XL-001 and XL-002 labs weren't touched. On aws2, /srv/lanes/XL-003/scratch keeps the XTF build tree.

## Models

From this lane's transcripts (`message_end` events in attempt-1/out.jsonl, attempt-2/out.jsonl and out.jsonl under /srv/lanes/XL-003 on aws2):

| Step | Model |
|---|---|
| Attempts 1 and 2: read inputs only, ended on provider errors | anthropic/claude-opus-5-5 (ai-gateway-anthropic/claude-opus-5-5 only returned errors) |
| This attempt: check of the earlier attempts' state (07:34-07:38Z) | anthropic/claude-opus-5-5 |
| Reading the brief, inputs and trees, lab capacity and the VM list, read-only bare-metal state (07:38-07:41Z) | ai-gateway/gemini/gemini-4-neon (refusal fallback) |
| Reading r44 sources (irq.c, physdev.c, compat memory.c, guest_walk.c) and the skills (07:42-07:50Z) | ai-gateway/gemini/gemini-4-carbon (model fallback) |
| Remaining source checks, test plan, the two XTF tests (test harnesses only), dom0 and lab scripts, all lab runs, LAB.md, SUMMARY.md (07:54Z on) | anthropic/claude-opus-5-5 |

No model from another family checked these lab results in this lane.
