# Council DOCS-ADV-02-2-A2-37, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md: openai/gpt-6.3-astra | 21 cuts applied, 0 not found | - | - | 41 s |
| reader 37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-37/round-3/cut-37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md` (21 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The fix is the open pull request [qubes-vmm-xen#226][pr226]." WITH "The fix is in [qubes-vmm-xen#226][pr226]."
- REPLACE "None of these was shown to be a security vulnerability under the Qubes threat model." WITH "None met the Qubes threat model's security bar in testing."
- REPLACE "The interrupt bug is in the class of earlier Xen advisories, so this audit reported it to the Xen security team." WITH "We reported the interrupt bug to Xen's security team because it resembles earlier Xen advisories."
- REPLACE "The attacker would be a compromised device-model stubdomain of a qube with PCI passthrough, such as `sys-net-dm` or `sys-usb-dm`, and the boundary is the one between that stubdomain and Xen. It needs a prior compromise of that stubdomain and a release build of Xen." WITH "The bug crosses the boundary between a PCI-passthrough qube's device-model stubdomain and Xen. It requires prior compromise of that stubdomain and a release build of Xen."
- REPLACE "On Qubes the bug is confirmed in the source only, and no security impact was demonstrated there." WITH "On Qubes, only the source confirms the bug. No security impact was demonstrated."
- DELETE "All of them are still worth fixing: the lock leak turns a refused qube start into a machine that has to be powered off, and the interrupt bug corrupts the hypervisor's memory."
- DELETE "Running qubes can't shut down cleanly, forcing a hard power-off."
- REPLACE "The fix routes those errors through `domctl_lock_release()`, preventing the dom0 lockup." WITH "The fix calls `domctl_lock_release()` on all three errors."
- REPLACE "On the next-release branch, `QubesOS/xen` `dev-qubes` commit" WITH "On `QubesOS/xen`'s next-release branch `dev-qubes`, commit"
- REPLACE "for domains other than the hardware domain" WITH "for non-hardware domains"
- REPLACE "The hypercall still lacks a duplicate check or entry cap." WITH "The hypercall still allows unlimited duplicate entries."
- REPLACE "later fixed the remaining over-read of the input in `lz4_uncompress()` of `unlz4`." WITH "later fixed the remaining input over-read in `unlz4`'s `lz4_uncompress()`."
- DELETE "On Qubes R4.3, the boot decompressors see only dom0's own kernel image."
- REPLACE "The sources tested were" WITH "Tested sources:"
- REPLACE "The audit read these parts of Qubes's `xen-4.19.6-7` line by line, `74,295` lines in all:" WITH "The audit reviewed `74,295` lines of Qubes's `xen-4.19.6-7` line by line:"
- REPLACE "On a throwaway nested Xen `4.19`, the toolstack hung before the fix, and after it the failed domain creation returned a clean error." WITH "On a throwaway nested Xen `4.19`, failed domain creation hung the toolstack before the fix and returned a clean error after."
- REPLACE "The proof files its result as Class A1 / A2 / B / C." WITH "Verdict: Class A1 / A2 / B / C."
- REPLACE "To re-run it from a clone of this repository:" WITH "Rerun from a repository clone:"
- REPLACE "The hostile reviews are" WITH "Reviews:"
- REPLACE "was also covered by the completed" WITH "also passed the"
- REPLACE "of 6 December 2026: PASS, with no change needed." WITH "of 6 December 2026 without changes."

### Reader

1. This advisory covers a Xen lock leak that can freeze qube management on Qubes R4.3, a missing interrupt bounds check, and 16 other hypervisor and boot bugs. It explains which failures were reproduced, what users can do until fixes ship, and why none qualified for a Qubes security bulletin.

2. Any qube allowed to start disposables can exhaust the available domain IDs. The next failed start leaves Xen holding a lock, so users cannot stop, pause or resume qubes without powering off the machine. A compromised PCI device-model stubdomain can also write beyond an interrupt table. That crashed upstream Xen in testing, but the crash was not demonstrated on Qubes.

3. The patches release the domain-control lock on all three error paths and validate interrupt parameters before Xen uses them. The remaining patches address emulation, memory management, interrupt handling, boot loaders and image loading.

4. Releasing the lock preserves Qubes’ deliberate policy of never reusing domain IDs while allowing existing qubes to remain manageable. The interrupt fix follows an existing Xen validation rule because the current assertions disappear in release builds.

5. I’d check whether the lock fix lets users stop and pause existing qubes after ID exhaustion, and whether ordinary PCI passthrough still works with the new checks. I’d also ask which finding produced the NULL-pointer crash in the control-flow section. The earlier interrupt trace describes a different fault. Finally, does the `xl list` example need to say explicitly that it cannot show the highest ID ever allocated if that qube has stopped?

6. I would have skimmed these sentences:

   > This is the same boundary as [Advisory 00a][a00a] and [qubes-issues#11325][i11325].

   > The bug is in the same class as XSA-428 ([QSB-088](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-088-2023.txt)) and XSA-506 / QSB-116.

   > The audit reviewed `74,295` lines of Qubes's `xen-4.19.6-7` line by line: `x86_emulate`, `vmx`/`svm`, `passthrough`/VT-d/AMD-Vi, `libelf`/`lz4` and `libxenguest`.

   > It also covered all 10 boot and hypervisor packaging repositories.

   > The GRUB mail's message ID is `<email>`.

   > As of 18 December 2026, the submission records show no reply from the Xen security team or xen-devel to the interrupt report.

   > Models used: finding by a model the records don't name, review by Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, patches by a model the records don't name, text by Claude Opus 5.5.

7. There is no collapsed “Testing and verification” section. I’d read the visible “Fix and how it was tested” section and open “Results, proof files and rerun command” to check which results came from a running hypervisor and which came from harnesses. That distinction matters particularly for the interrupt bug.
