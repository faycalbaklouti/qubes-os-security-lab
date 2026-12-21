# Council XEN-QI-14-issue, round 1 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-14-issue/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In Qubes OS that domain is a qube switched to `virt_mode=pv`, which is not the default, or the PV stub domain of an HVM qube after a QEMU compromise." WITH "In Qubes OS this means a qube switched to `virt_mode=pv` (not the default) or an HVM qube's PV stub domain after a QEMU compromise."
- REPLACE "I showed the crash with the shipped R4.3 hypervisor binary in a KVM VM under OVMF firmware with S3 enabled." WITH "I reproduced the crash with the shipped R4.3 hypervisor binary in KVM with OVMF and S3 enabled."
- DELETE "For the user, a compromised PV qube or stub domain can reset the whole machine."
- REPLACE "Xen rejects the cache flush or keeps it inside the guest's page, and keeps running." WITH "Xen keeps running and either rejects the flush or confines it to the guest's page."
- REPLACE "The fix is on stable-4.21 5304bfb157, stable-4.22 59e7e39179 and staging 4d908c5ec8, but not on stable-4.19 f671f965a5 or stable-4.20 fd2ecf4e2b." WITH "The fix is on stable-4.21, stable-4.22 and staging, but not on stable-4.19 or stable-4.20."
- REPLACE "R4.4 isn't affected, because Xen 4.22 contains the fix." WITH "R4.4 is unaffected because it uses Xen 4.22."
- REPLACE "I backported 5642a6055c to 4.19.6-9 and rebuilt. With the backport, the same call returned `-ENOSYS` and Xen kept running." WITH "I rebuilt 4.19.6-9 with 5642a6055c backported. The same call returned `-ENOSYS` and Xen kept running."
- REPLACE "I reported this to security@xenproject.org on 18 Dec 2026 as a public report." WITH "I reported this publicly to security@xenproject.org on 18 Dec 2026."
- REPLACE "Every run used a KVM VM with an Ubuntu dom0 kernel. I didn't test it on real hardware or with a Qubes dom0." WITH "All runs used KVM with an Ubuntu dom0 kernel. I didn't test on real hardware or with a Qubes dom0."

### Reader

1. A PV guest can crash Xen on Qubes OS 4.3 if its memory sits next to a gap in Xen’s direct map. An upstream fix exists for newer Xen releases, and the reporter tested a backport to 4.19.

2. The whole host resets. This affects users running non-default PV qubes or HVM qubes whose PV stub domain has been compromised. Whether real hardware meets the required memory-layout condition is unknown.

3. The backport disables the grant-table cache-flush operation on x86. Xen returns `-ENOSYS` instead of attempting the flush.

4. It follows the existing upstream fix. Why disabling the operation is preferable to correcting the flush range is not stated.

5. Can this happen on a physical Qubes installation? Does anything shipped with R4.3 depend on the operation succeeding? Is Xen planning a stable-4.19 backport, or would Qubes need to carry it?

6. I would have skimmed the four test guest names and these sentences:

   > The fix is on stable-4.21, stable-4.22 and staging, but not on stable-4.19 or stable-4.20.

   > The Qubes patches in qubes-vmm-xen `release4.3` don't touch this path.

   > Written with AI assistance: AI ran the tests and built the backport, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it.

7. There is no “Testing and verification” section to open. I would open the proof page to see how the test established the required memory layout and what the control guest demonstrated.
