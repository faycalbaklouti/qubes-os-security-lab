# Council DOCS-ADV-02-2-A2-37, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md: openai/gpt-6.3-astra | 28 cuts applied, 0 not found | - | - | 49 s |
| reader 37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-37/round-2/cut-37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md` (28 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The fix is the open pull request [qubes-vmm-xen#226][pr226]." WITH "The fix is in [qubes-vmm-xen#226][pr226]."
- REPLACE "The interrupt bug is in the class of earlier Xen advisories, so this audit reported it to the Xen security team." WITH "The audit reported the interrupt bug to Xen security because it matches earlier Xen advisories."
- REPLACE "The attacker would be a compromised device-model stubdomain of a qube with PCI passthrough, such as `sys-net-dm` or `sys-usb-dm`, and the boundary is the one between that stubdomain and Xen. It needs a prior compromise of that stubdomain and a release build of Xen." WITH "On release builds of Xen, an attacker who has compromised a PCI passthrough qube's device-model stubdomain can cross the boundary from that stubdomain into Xen."
- REPLACE "The only demonstration was on upstream Xen `staging`, booted in QEMU with Intel VT-d, where an unprivileged domain crashed Xen." WITH "An unprivileged domain crashed Xen only in tests on upstream `staging` under QEMU with Intel VT-d."
- DELETE "All of them are still worth fixing: the lock leak turns a refused qube start into a machine that has to be powered off, and the interrupt bug corrupts the hypervisor's memory."
- DELETE "| Shown by | The lock leak live on a throwaway nested Xen 4.19, the interrupt crash booted on upstream Xen `staging`, and the rest with builds, a CPU-differential harness and sanitizer suites |"
- DELETE "| Fix | Patches in this repository |"
- REPLACE "But on that error path, and on the `-EINVAL` and `-EEXIST` ones, `XEN_DOMCTL_createdomain` returns without releasing `domctl_lock`." WITH "On all three errors (`-ENOMEM`, `-EINVAL`, `-EEXIST`), `XEN_DOMCTL_createdomain` leaves `domctl_lock` held."
- DELETE "Running qubes can't shut down cleanly, forcing a hard power-off."
- REPLACE "A harness found that the version of patch 1011 in `qubes-vmm-xen` `main`, on Xen 4.22 `domid.c`, is correct." WITH "The harness confirmed that patch 1011 on `qubes-vmm-xen` `main` is correct for Xen 4.22 `domid.c`."
- REPLACE "The bug class is that of XSA-428" WITH "The bug is in the same class as XSA-428"
- REPLACE "So it goes to the Xen security process first, and it stays below the QSB bar until a live proof on bare metal with an IOMMU." WITH "Xen security handles it first. It stays below the QSB bar pending live proof on bare metal with an IOMMU."
- REPLACE "VMX: with `vpid=0` set or VPID hidden, Xen never runs `INVEPT` after any EPT or P2M map change, for the whole host uptime" WITH "VMX: with `vpid=0` or VPID hidden, Xen skips `INVEPT` after every EPT or P2M map change throughout host uptime"
- REPLACE "AMD 3DNow!: `FEMMS` needs `get_fpu()` under lazy FPU switching, and without it the host can crash" WITH "AMD 3DNow!: `FEMMS` can crash the host without `get_fpu()` under lazy FPU switching"
- REPLACE "later fixed the remaining over-read of the input in `lz4_uncompress()` of `unlz4`." WITH "later fixed the remaining input over-read in `unlz4`'s `lz4_uncompress()`."
- REPLACE "Domain IDs are handed out in order, so the ID of a qube you start now shows how many IDs have been used since boot." WITH "IDs are sequential, so a newly started qube's ID shows how many have been used since boot."
- REPLACE "To keep an untrusted qube from churning disposable domain IDs without confirmation before the fix, clear its `default_dispvm`" WITH "Until the fix ships, clear the untrusted qube's `default_dispvm`"
- REPLACE "The patches are the `20` files in" WITH "The fixes are `20` patches in"
- REPLACE "The sources tested were" WITH "Sources tested:"
- REPLACE "The audit read these parts of Qubes's `xen-4.19.6-7` line by line, `74,295` lines in all:" WITH "The audit covered all `74,295` lines of these Qubes `xen-4.19.6-7` components:"
- REPLACE "On a throwaway nested Xen `4.19`, the lock leak hung before the fix and returned a clean error after it." WITH "On a throwaway nested Xen `4.19`, domain creation hung before the fix and returned a clean error afterward."
- REPLACE "which is exactly the fix of this audit's earlier" WITH "which matches this audit's earlier fix"
- REPLACE "The GRUB mail's message ID is" WITH "GRUB message ID:"
- REPLACE "What the check found, the proof files and the command to re-run it" WITH "Results, proof files and rerun command"
- REPLACE "The proof files its result as Class A1 / A2 / B / C." WITH "Verdict: Class A1 / A2 / B / C."
- REPLACE "To re-run it from a clone of this repository:" WITH "To rerun from a repository clone:"
- REPLACE "Finding IDs and the hostile reviews (links)" WITH "Finding IDs and hostile reviews"
- REPLACE "They found that none of the findings meets the live-demonstrated QSB bar, and `16-opus` noted the unbounded `digl`/`girq` allocation." WITH "Neither review found live evidence meeting the QSB bar. `16-opus` also noted the unbounded `digl`/`girq` allocation."

### Reader

1. This advisory covers a Xen lock leak that can prevent anyone from shutting down qubes on Qubes R4.3, an interrupt handling bug, and 16 smaller hypervisor and boot loader bugs. The interrupt bug crashed upstream Xen in a test, but its security impact on Qubes remains unproven.

2. Any qube allowed to start disposables can exhaust the host's domain IDs. The next failed start leaves Xen holding a lock, and nobody can stop, pause or unpause qubes until a hard power-off. Separately, a compromised device-model stubdomain for a qube with PCI passthrough can supply invalid interrupt parameters that cause Xen to write outside its interrupt table.

3. The lock fix releases the lock on all three domain creation errors. The interrupt fix validates the supplied values before binding or unbinding interrupts. The remaining patches address processor emulation, memory translation, device handling and boot loader errors.

4. Releasing the lock preserves Qubes' intentional policy of never reusing domain IDs. The interrupt checks follow an existing Xen interface and enforce bounds that previously disappeared in release builds.

5. I'd check whether the lock test confirmed that existing qubes could still be stopped, paused and unpaused after domain creation failed. I'd also ask which interrupt claims have been verified on a Qubes host with an IOMMU. The separate `Upstream` and `Workaround` rows near the top appear to have fallen outside the status table. I'd check the rendered page before merging.

6. I would have skimmed or skipped these sentences:

   - “This is the same boundary as [Advisory 00a][a00a] and [qubes-issues#11325][i11325].”
   - “The `INVEPT` bug dates to `8eb2235599` (2015) and remains in `staging`.”
   - “The audit covered all `74,295` lines of these Qubes `xen-4.19.6-7` components: `x86_emulate`, `vmx`/`svm`, `passthrough`/VT-d/AMD-Vi, `libelf`/`lz4` and `libxenguest`.”
   - “It also covered all 10 boot and hypervisor packaging repositories.”
   - “`xen-hypervisor-4.19.6-7.fc41` was then in `current-testing` and `security-testing`.”
   - “As of 18 December 2026, the submission records show no reply from the Xen security team or xen-devel to the interrupt report.”

7. There is no collapsed “Testing and verification” section. I would read the visible “Fix and how it was tested” section and open “Results, proof files and rerun command” to see which results came from a running hypervisor and which came from harnesses.
