# Council DOCS-ADV-02-2-A2-28, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 28-LOW-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md: ai-gateway/gemini/gemini-4-neon | 12 cuts applied, 0 not found | - | - | 287 s |
| reader 28-LOW-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 162 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 28-LOW-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-28/round-2/cut-28-LOW-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md` (12 cuts applied, 0 not found in the text).

### Cuts

- DELETE "A process with access to `/dev/xen/*` can trigger them only in its own domain, dom0 or a qube. On Qubes OS only members of group `qubes` may open them, so keep untrusted accounts out of that group."
- DELETE ": they corrupt kernel memory"
- DELETE ", where `/dev/xen/{gntalloc,gntdev,evtchn,privcmd}` are `0660 root:qubes`"
- DELETE "The eighth is an upstream bug in code that Qubes builds without."
- DELETE ", for a local PV dom0 only"
- DELETE "`kdata.num` is a 64-bit `__u64`, not 32-bit."
- DELETE "No privilege escalation on a default installation is claimed, because `%qubes` already has `NOPASSWD: ALL`."
- DELETE " (`v-w2-linux`)"
- DELETE "The `/dev/xen/*` device nodes are reachable only by local `root` or `qubes` processes in the same domain."
- DELETE "On 12 December 2026 the upstream note was corrected: `#11331` was split as a maintainer asked, and its policy-handler part became `#11399`."
- DELETE "It fixes the two `qrexec-daemon` bugs. Two of the four kernel fixes went to the Linux Xen maintainers instead, and two were not sent, as [Upstream](#upstream) shows."
- DELETE "The hostile verifier was `v-w2-linux`."

### Reader

1. This is a LOW-severity advisory documenting eight kernel memory-corruption bugs (use-after-free, double free, and out-of-bounds reads) in Linux 6.18's Xen `/dev/xen/*` drivers (`gntalloc`, `gntdev`, `evtchn`, `privcmd`) and core event-channel lookup code. It explains why they fall outside the Qubes OS threat model — triggering them requires local `qubes`-group access to `/dev/xen/*` within one domain, where default Qubes installations already grant passwordless root — while pointing to four per-driver patches in this repository, sanitizer test results, and upstream RFC status. It also clarifies that the earlier bundled issue (`QubesOS/qubes-issues#11331`) and PR (`QubesOS/qubes-core-qrexec#256`) only cover `qrexec-daemon` bugs, not these kernel bugs.

2. **What goes wrong:** Eight memory-corruption bugs in Linux `6.18.63` and `6.18.64` (seven confirmed present in Qubes OS 4.3.2 `kernel-6.18.64-1.qubes.fc41.x86_64` via `objdump`; the eighth requires `CONFIG_XEN_PRIVCMD_EVENTFD`, which Qubes disables):
   - `gntalloc` walks different lists on allocation vs. close, freeing a grant another open file still links (kernel UAF, double free, corrupted global grant list).
   - `gntdev` lacks an `mremap` handler, leaving a stale start address after `mremap()` and causing an unchecked array index read of kernel heap and dereference of a fake `struct page *` (local PV dom0 only).
   - `gntdev` reuses one embedded unmap record across split ranges or concurrent `MADV_DONTNEED` calls (overwriting pending delayed-work or timer objects), and updates its notify flag unlocked against the notify ioctl (double `evtchn_put()`, UAF).
   - `gntdev` dma-buf import publishes and unlocks before copying to user space (a racing release can leak up to 256 KiB of freed kernel heap), and export publishes a map before mapping it (UAF or double free).
   - `IOCTL_EVTCHN_BIND_STATIC` on a live kernel-only event channel fails and frees that channel's IRQ structures (UAF), while a second open file binding an already-bound user port drops its refcount from 2 to 1.
   - Core kernel event-channel-to-IRQ lookups run without RCU protection, and the late-EOI list races delayed IRQ frees (UAF).
   - `privcmd_ioctl_mmap_resource()` fails to check the target VMA or roll back page allocations on error, causing a deterministic OOB read and `BUG_ON` on close (even after `-EPERM` and on restricted file descriptors in PVH/HVM qubes), and in PV dom0 can overwrite another VMA's foreign PTE.
   - With `CONFIG_XEN_PRIVCMD_EVENTFD`, hang-up deactivates an irqfd without checking list membership (heap UAF / double free of `struct privcmd_kernel_irqfd`).
   No cross-domain path or instruction-pointer control (`PC_CONTROLLED = 0`) was shown.

   **For whom:** Local users or processes in group `qubes` (which has `0660 root:qubes` access to `/dev/xen/*` on Qubes OS 4.3.2) inside one domain, specifically where that group is not already equivalent to root — app qubes with `qubes-core-agent-passwordless-root` removed, hardened `sys-gui*`, or hardened dom0 — plus upstream Linux Xen users. In default dom0 and default Fedora app qubes, `%qubes` already has passwordless root via `/etc/sudoers.d/qubes`, so no privilege boundary is crossed. For Bug 6 (core event-channel lookups), how a local `qubes`-group user triggers it and whether guest kernels are also affected are not stated. For Bug 8, Qubes OS 4.3.2 is unaffected because the config option is disabled.

3. **For the four referenced kernel patches (`11331b`–`11331e`):** Mostly not stated. The visible text names the four standalone Linux `6.18.65` patch files and says they replace withdrawn combined patch 22, but does not explain what code changes fix Bugs 1–4, 6, or 8, or even which patch covers Bug 6 (core event-channel RCU/late-EOI) or Bug 8 (`privcmd` irqfd). The only concrete patch behavior mentioned is tucked into `Upstream`: `11331d` adds `BIND_STATIC` hardening as a two-patch RFC with a new `IOCTL_EVTCHN_STATUS`, and `11331e` validates the VMA in `privcmd_ioctl_mmap_resource()` (with a separate RFC forbidding `mremap()` on `privcmd` VMAs).

   **For this advisory update itself:** Not stated beyond the brief note under `Corrections to this page` mentioning a 12 December rename from `28-HIGH-LOCAL` to `28-LOW-LOCAL` and an 18 December edit removing the implication that `qubes-core-qrexec#256` fixed these kernel bugs.

4. **For the kernel patch design:** Not stated — the text does not explain why the four per-driver patches replaced combined patch 22, why `11331d` introduces a new `IOCTL_EVTCHN_STATUS` ioctl instead of only fixing the `BIND_STATIC` error path, or why the other fixes took their shape.

   **For upstream submission choices:** Partially stated — `gntalloc` and `gntdev` were not sent because the trigger stays inside one domain, though why `evtchn` and `privcmd` were sent (with the Xen security team Cc'd on `privcmd`) despite also being same-domain triggers is not stated.

   **For severity and placement:** Stated — rated LOW and placed outside the Qubes threat model because default Qubes installs already grant `%qubes` passwordless root, no cross-domain path was shown, and `PC_CONTROLLED = 0`.

5. Before merging, I would check or ask about:
   - **Bug-to-patch and upstream mapping:** Confirm which patch fixes Bug 6 (`events_base` RCU/late-EOI) and Bug 8 (`privcmd` irqfd), and whether either was included in the upstream RFCs. Right now four per-driver patches are listed for eight bugs across five components, and the `Upstream` table only names Bug 5 (`BIND_STATIC`) and Bug 7 (`privcmd_ioctl_mmap_resource`).
   - **Stray `privcmd` `mremap` RFC and `UPSTREAM-STATUS.md` contradiction:** Ask why a separate `xen/privcmd` `mremap` RFC that is not one of the eight bugs is introduced under `Upstream`, what the Xen security team's private 13 December reply concluded (if anything shareable), and whether `UPSTREAM-STATUS.md` should be updated instead of documenting a live disagreement where it says "Qubes OS not affected" for Bug 7 while this page says Bug 7 is in the Qubes kernel.
   - **Upstream submission asymmetry and missing link:** Clarify why `evtchn` and `privcmd` were sent upstream while `gntalloc` and `gntdev` were held back for being same-domain, and add the missing `lore.kernel.org` link for the `11331d` `evtchn` RFC if it went to a public list.
   - **Kernel version mismatch (`6.18.63`, `6.18.64`, `6.18.65`) and testing scope:** Clarify whether the `6.18.65` patches apply to `kernel-6.18.64-1.qubes.fc41.x86_64`, whether unpatched `6.18.65` is also affected, whether the sanitizer harnesses ran on `6.18.63` or `6.18.65` and whether they included TSan (paragraph 1 says ASan/UBSan while paragraph 4 says ASan/UBSan/TSan), and whether the live PV dom0 check for `gntdev` `mremap` reproduced the failure before the patch or only checked the patched kernel.
   - **Technical accuracy and threat-model edge cases:** Verify whether any Qubes component hands restricted `privcmd` file descriptors (mentioned under Bug 7) to a less-privileged process, verify whether dom0 and Debian app qubes have the exact `/etc/sudoers.d/qubes` setup claimed in the intro, clarify how Bug 6 (`events_base`, built into the kernel core rather than one of "the four driver modules") is triggered via `/dev/xen/*` and whether guest kernels are affected, reconcile the `18 December 2026` table date with `Status on 17 December 2026` in `Upstream`, and verify that all relative patch, trace, reproducer, and advisory links resolve.
   - **Internal audit IDs and provenance:** Remove or explain the opaque audit IDs (`S3b-03`–`S3b-06`, `P2-06`) in the cross-reference to Advisories 39 and 48. Check the bottom model-disclosure line: verify whether records really omit which model wrote the four patches, confirm whether the patches received independent cross-family review rather than review solely by the same model (`Gemini 4 Neon`) that did finding and verification, and check that the disclosure matches the repository's standard wording.
   - **Repetition and leftover `qrexec-daemon` text:** Consolidate the verification summary that is currently repeated across the top table, `The eight bugs`, and two separate paragraphs of `Fix and how it was tested`, and drop or explain the unrelated reference to `the related qrexec-daemon bug` under `Control-flow check`.

6. Sentences I skimmed or would have skipped:
   - "That disassembly shows the vulnerable code is present in the live kernel." (restates the previous sentence)
   - "The bugs matter only where a member of group `qubes` isn't fully trusted." (repeats the intro)
   - "Keep untrusted accounts out of `qubes` in dom0 and `sys-gui*`." (repeats the top table's `Workaround` row)
   - "Don't run untrusted processes as a group member." (same point again)
   - "Verification included line-by-line review, live `objdump` disassembly of the four driver modules on `6.18.64`, and 9 ASan/UBSan/TSan regression harnesses that fail before the fixes and pass afterward (Trace 21)." (repeats the top table, `The eight bugs`, and the first paragraph of `Fix and how it was tested`)
   - "The tested package was `kernel-6.18.64-1.qubes.fc41.x86_64`, with `CONFIG_XEN_PV_DOM0=y`, `CONFIG_FIND_NORMAL_PAGE=y`, `CONFIG_XEN_GNTDEV_DMABUF=y`, `CONFIG_PANIC_ON_OOPS=y` and `CONFIG_DEBUG_LIST=y`, together with the Linux `6.18.63` source." (config-flag list skimmed unless verifying kernel options)
   - "See also Advisory 39 (`S3b-03`–`S3b-06`) and Advisory 48, whose `P2-06` fixes a `gntdev` `copy_to_user` deadlock and is rebased on `11331c`." (opaque internal IDs without context for Advisory 39)
   - "These bugs first went upstream in the bundled issue QubesOS/qubes-issues#11331." (issue-triage history)
   - "A maintainer asked for separate issues, so on 3 December 2026 it was narrowed to a `qrexec-daemon` bug, and on 12 December its policy-handler part moved to #11399." (issue-splitting diary unrelated to the kernel bugs)
   - "A separate check tested whether these bugs or the related `qrexec-daemon` bug could give an attacker control of the instruction pointer (`RIP`)." (out-of-place `qrexec-daemon` reference for a negative check on a LOW advisory)
   - "No tested case gave control, before or after the fixes (`PC_CONTROLLED = 0`)." (negative result with an internal-looking flag)
   - "On 12 December 2026 the file was renamed from `28-HIGH-LOCAL` to `28-LOW-LOCAL` to match the evidence." (editing diary)
   - "The 18 December 2026 correction removed the implication that `qubes-core-qrexec#256` fixed these kernel bugs." (editing diary)

7. There is no collapsed `"Testing and verification"` section in this document — testing details are shown inline in the top summary table, under `The eight bugs`, and under `Fix and how it was tested`. Of the three collapsed blocks that are present:
   - I would open `Files, lines and mechanisms of the eight bugs` to see exact source locations, confirm how Bugs 6 and 8 map to the four patches, and check how Bug 6 is reached locally.
   - I would open `Finding IDs and review` only to check whether it resolves the provenance gap in the footer (`patches by a model the records don't name` and same-model review).
   - I would not open `Results, proof files and rerun command` under `Control-flow check`, because a negative `RIP`-control check does not change anything for a LOW out-of-threat-model advisory.
   - If the inline testing paragraphs were moved into a collapsed `"Testing and verification"` block, I would open it to resolve the `6.18.63`/`6.18.64`/`6.18.65` version mismatch, the ASan/UBSan vs. TSan discrepancy, and whether the live PV dom0 `gntdev` `mremap` check included a pre-fix failure.
