# Council DOCS-ADV-02-2-A2-37, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md: openai/gpt-6.3-astra | 21 cuts applied, 0 not found | - | - | 44 s |
| reader 37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-37/round-1/cut-37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md` (21 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "On Qubes R4.3, once Xen has used up its domain IDs, the next qube start fails and leaves a lock held, and no qube can then be stopped, paused or unpaused until a hard power-off." WITH "When Xen runs out of domain IDs on Qubes R4.3, the next qube start fails and leaves a lock held. No qube can stop, pause or unpause until a hard power-off."
- REPLACE "The fix is the open pull request [qubes-vmm-xen#226][pr226]." WITH "The fix is in [qubes-vmm-xen#226][pr226]."
- REPLACE "The page also covers missing bounds checks in a Xen interrupt hypercall, and 16 smaller hypervisor and boot-loader bugs." WITH "A Xen interrupt hypercall also lacks bounds checks. The other 16 bugs affect the hypervisor and boot loaders."
- REPLACE "The attacker is a compromised device-model stubdomain of a qube with PCI passthrough, such as `sys-net-dm` or `sys-usb-dm`, which crosses into Xen. This needs a prior compromise of that stubdomain and a release build of Xen." WITH "On release builds of Xen, an attacker who has compromised a PCI-passthrough device-model stubdomain, such as `sys-net-dm`, can cross into Xen."
- REPLACE "They are still worth fixing: the lock leak turns a refused qube start into a machine that has to be powered off, and the interrupt bug corrupts the hypervisor's memory." WITH "The interrupt bug corrupts hypervisor memory."
- REPLACE "Qubes R4.3's patch `1011` gives each new domain a fresh domain ID and never reuses one." WITH "Qubes R4.3's patch `1011` never reuses domain IDs."
- REPLACE "Running qubes such as `vault` and `work` can't shut down cleanly, and the machine needs a hard power-off." WITH "Running qubes can't shut down cleanly, forcing a hard power-off."
- REPLACE "This was reproduced live on a throwaway nested Xen `4.19` build. With the fix, those error paths leave through `domctl_lock_release()`, and dom0 no longer locks up in the same test." WITH "The fix routes those errors through `domctl_lock_release()`, preventing the dom0 lockup."
- REPLACE "The version of patch 1011 in `qubes-vmm-xen` `main`, on Xen 4.22 `domid.c`, is correct (harness)." WITH "The harness confirmed that `qubes-vmm-xen` `main` handles patch 1011 correctly on Xen 4.22 `domid.c`."
- REPLACE "On Qubes, this bug was shown only by source review and structure layout, because the virtual machines that run the Qubes tests have no IOMMU." WITH "On Qubes, only source review and structure layout confirm the bug: the test VMs lack an IOMMU."
- REPLACE "So it goes to the Xen security process first, and it stays below the QSB bar until a live proof on bare metal with an IOMMU." WITH "It goes to Xen security first and stays below the QSB bar pending live proof on bare metal with an IOMMU."
- REPLACE "A hostile review noted a remaining defect on the same hypercall: it has no duplicate check or entry cap, so a compromised stubdomain can make Xen allocate `digl` and `girq` heap entries without bound. The patch doesn't fix that." WITH "The hypercall still lacks a duplicate check or entry cap. A compromised stubdomain can make Xen allocate unlimited `digl` and `girq` heap entries."
- REPLACE "The `INVEPT` bug (`S1B-04`) is broken since `8eb2235599` (2015) and unfixed in `staging`." WITH "The `INVEPT` bug dates to `8eb2235599` (2015) and remains in `staging`."
- DELETE "The `FEMMS` bug (`S1B-03`) matters on old AMD hosts."
- REPLACE "The remaining over-read of the input in `lz4_uncompress()` of `unlz4` was closed later by patch `0011` in [Advisory 45](45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md)." WITH "Patch `0011` in [Advisory 45](45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md) later fixed the remaining input over-read in `unlz4`'s `lz4_uncompress()`."
- REPLACE "Every Qubes R4.3 system has the lock leak until the fix ships. It shows only when the domain IDs run out." WITH "Until the fix ships, every Qubes R4.3 system is affected when domain IDs run out."
- REPLACE "The audit read `74,295` lines of Qubes's `xen-4.19.6-7` line by line:" WITH "The audit reviewed `74,295` lines of Qubes's `xen-4.19.6-7`:"
- DELETE "None of the findings met the QSB bar, which needs a live demonstration."
- REPLACE "A separate check asked whether these Xen bugs could give a guest or stubdomain control of Xen's instruction pointer (`RIP`). They can freeze domain creation or crash the host on an unmapped NULL-pointer data read (`cr2=0x18`), but no tested case took over the instruction pointer, before or after the fixes (`PC_CONTROLLED = 0`)." WITH "These bugs can freeze domain creation or crash the host on an unmapped NULL-pointer data read (`cr2=0x18`). No tested guest or stubdomain gained control of Xen's instruction pointer (`RIP`) before or after the fixes (`PC_CONTROLLED = 0`)."
- REPLACE "The proof files its result as Class A1 / A2 / B / C: `0` dynamic indirect calls across 9 `xen-syms` builds, and `0` function pointers in `struct hvm_irq_dpci`." WITH "The proof classifies the result as A1 / A2 / B / C."
- REPLACE "On 18 December 2026 the upstream table was brought up to date from this repository's submission records: neither the Xen security team nor xen-devel has answered the report of the interrupt bug." WITH "As of 18 December 2026, the submission records show no reply from the Xen security team or xen-devel to the interrupt report."

### Reader

1. This advisory covers 18 Xen and boot loader bugs affecting Qubes R4.3. The two main findings are a failed qube start that can freeze domain management and an interrupt handling bug that lets a compromised device-model stubdomain corrupt Xen memory. The latter crashed upstream Xen but hasn't been demonstrated on a live Qubes system.

2. Any qube allowed to start disposables can exhaust the available domain IDs. The next failed start leaves Xen's management lock held, so users can't stop, pause or unpause qubes and must power off the machine. The interrupt bug affects systems with PCI passthrough and requires a compromised device-model stubdomain. The remaining bugs depend on specific hardware, configurations or boot inputs.

3. The lock fix releases the lock on all three error paths. The interrupt fix rejects invalid interrupt parameters before Xen uses them. The remaining patches correct emulation, memory handling, IOMMU and boot loader errors.

4. Releasing the lock through the existing cleanup path preserves the intentional policy of never reusing domain IDs. The interrupt checks follow an existing Xen interface and enforce limits that release builds currently omit. The rationale for grouping all 18 findings into one advisory isn't stated.

5. I'd ask why the opening says no security vulnerability was shown under the Qubes threat model but then says a compromised stubdomain can cross into Xen on release builds. Which part was demonstrated on Qubes, and which was inferred? I'd also check whether `xl list` actually shows the highest ID allocated since boot after disposables have exited, and whether the lock fix allows existing qubes to shut down normally after ID exhaustion.

6. I would have skipped these sentences:

   > The other bugs are hardening.

   > The interrupt bug corrupts hypervisor memory.

   > The audit reviewed `74,295` lines of Qubes's `xen-4.19.6-7`: `x86_emulate`, `vmx`/`svm`, `passthrough`/VT-d/AMD-Vi, `libelf`/`lz4` and `libxenguest`.

   > It also covered all 10 boot and hypervisor packaging repositories.

   > The GRUB mail's message ID is `<email>`.

   > As of 18 December 2026, the submission records show no reply from the Xen security team or xen-devel to the interrupt report.

7. Yes, particularly to check the distinction between the live Xen tests, the Qubes source review and the sanitizer results. There is no collapsed “Testing and verification” section in this rendering. “Fix and how it was tested” is already visible.
