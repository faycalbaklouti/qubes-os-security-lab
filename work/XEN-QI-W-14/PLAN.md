# PLAN: XEN-QI-14-issue (new-issue, QubesOS/qubes-issues, [bug:low], Minor bug report template)

Problem. On Qubes OS 4.3 (Xen 4.19), the kernel of an x86 PV domain can crash Xen and reset the host with a grant-table cache flush at a non-zero page offset, on hosts whose memory map has a RAM region ending right before a range Xen doesn't map. Upstream Xen fixed it for 4.21 and later with one commit (5642a6055c), and R4.3 can take it as a backport.

What the reader must learn first. What breaks (a PV domain can crash and reset the host), who can reach it (only a qube switched to `virt_mode=pv`, not the default, or a PV stub domain after a QEMU compromise; HVM and PVH guests can't), and that a one-commit upstream fix exists that R4.3 can backport.

Facts that carry the severity (all from FACTS.md):
- Denial of service only: "No security impact demonstrated" goes in the Brief summary.
- The attacker is non-default (PV qube) or needs a prior QEMU compromise (stub domain).
- Precondition: the guest owns the last page of a RAM region followed by a page Xen doesn't map. Which real hosts have that layout is unknown.
- Evidence tier: shipped R4.3 hypervisor binary in a nested lab under OVMF with S3, Ubuntu dom0 kernel, XTF PV test guest; not on real hardware or a Qubes dom0. Controls stayed up (offset 0 returned 0; SeaBIOS run over 630,016 pages).
- The backport returned `-ENOSYS` and Xen kept running.

Options for the text:
- A. Pointer issue: two sentences and the proof link. Short, but the maintainer can't judge severity or the precondition without opening the proof.
- B. The six template headings with the decisive facts visible and short: grounds and the user-facing sentence in Brief summary, proof link and command names in Steps, one line each for Expected and Actual, upstream refs, the security report date, the limitation and the workaround in Additional information. No folds: the fact sheet has no trace lines beyond `FATAL PAGE FAULT`.
- C. B plus a fold with the memory layout and the control runs. More to read for a minor report, and it repeats the proof page.

Maintainers' preference: B. The qubes-issues templates (`templates.md`: human reports run about 144 words, Expected 9 and Actual 11 words) want short, observable sections; D3.7 says Additional information points and doesn't narrate; marmarek's Minor bug template is meant for exactly this kind of AI-found low-priority report; and the action Qubes can take (backport one upstream commit) must be easy to spot.

What the text leaves out: the judge's process notes (`[corrected]` marks, which branches the judge read, the `CONFIG_HAS_GRANT_CACHE_FLUSH` check), the duplicate search, the internal reasoning for the tag beyond "denial of service only", the @ben-grande decision, how the bug was found, and the full memory-map numbers beyond what proves the precondition.

Writer task: Write a minor qubes-issues bug report (title tag [bug:low]) asking Qubes OS to backport upstream Xen commit 5642a6055c to R4.3, using exactly the six template headings in order; the Brief summary opens with the grounds (the attacker is the kernel of an x86 PV domain, which in Qubes OS is a qube switched to virt_mode=pv, not the default, or a PV stub domain after a QEMU compromise; HVM and PVH guests can't reach it; the effect is a Xen crash and host reset; the memory-layout precondition and that which real hosts have it is unknown; what was shown, where) and says "No security impact demonstrated", then one plain sentence of what breaks for the user; Steps to reproduce gives only the proof link and the names of the script and the XTF PV test guests the proof runs, no exploit steps or code; Expected and Actual are one line each; Additional information gives the upstream status with its commit and branch refs, the backport and its result, the 18 Dec report to security@xenproject.org, the one limitation (nested lab, not real hardware or a Qubes dom0), and "No workaround known" with the virt_mode note; the last line is "Written with AI assistance: AI ran the tests in a nested lab and built and tested the backport, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it."

Decision: option B. Council: one round on the text (`--kind issue`, cut pass and reader test), as the brief asks; the plan decides no reply strategy and the tag and template come from the priority judge, so no plan round.
