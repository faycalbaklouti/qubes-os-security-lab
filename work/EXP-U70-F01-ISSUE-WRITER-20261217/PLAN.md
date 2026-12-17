# Plan: issue for the privcmd PV ioreq alias on QubesOS/qubes-issues

## Problem
On the unreleased qubes-dev kernel (QubesOS/linux-next, commit 625da9654a88), a PV dom0 that sets up a privcmd ioeventfd maps the ioreq page of a qube over one of its own RAM pages. Both independent runs showed dom0 clearing a page for its own process through the alias, the mapping outliving the qube, and a dying domain. Only the second run checked the interval tree of /dev/xen/privcmd, which the same store of the frame leaves inconsistent; the tested prototype keeps that store. The text is one short [sec:low] issue that lets maintainers and the commit author act, with no urgency for released systems.

## Already decided elsewhere (not reopened)
- Kind sec:low, one issue on QubesOS/qubes-issues, no PR on the force-pushed linux-next branch, the virtio-bits and gntdev side results stay in our tracker: the independent priority verdict.
- Template: "Bug report (Markdown template)" (orchestrator decision of 17 Dec 18:16Z, ORCHESTRATOR-DECISIONS.md: the Minor template is only for [bug:low]). The first plan named Minor, as for #11413.
- Duplicate check clean (logs/dup-check.log). Val's July [PATCH] on xen-devel has the same mapping, got a Reviewed-by, was dropped from xen-tip for the init_mm export; nobody mentioned the aliasing.

## Decisions, options, trade-offs, maintainers' preference
D1. First thing in Brief summary.
- A: a scope sentence first (only the unreleased qubes-dev kernel, commit 625da9654a88, no shipped release), then the grounds: attacker, what it controls, boundary, precondition, what was shown.
- B: one sentence with effect and scope together, then grounds. C: scope only under "Qubes OS release", grounds first in the summary (D4.1).
- A answers the first triage question ("does this affect a release?") and is what the brief and priority verdict ask for; it puts the effect one sentence later. B gives a sentence of 35+ words. C hides the zero-release fact under a heading readers skip.
- Prefer A. Evidence: QSB "Affected systems" uses short "Only ..." sentences (skill references/security-writing.md section 3); #11413 opens with its setting before the attack; the style check reads the whole Brief summary for the four grounds, so A still meets D4.1.
D2. Interval-tree corruption: same issue or its own. It comes from the same line (`vma->vm_pgoff = pfns[0]`) that the alias relies on; a complete fix has to stop storing the frame there, which the tested prototype doesn't do. A second issue would split one fix in two. Prefer (after round 1): same issue, one bullet under Additional information as a limitation of the prototype, the tree trace only on the proof page (D3.8: one actionable problem).
D3. Steps to reproduce. A: numbered steps in the order the frontend uses, naming the test program that does each step (proof page). B: prose only. Prefer A (D3.5). Nothing can be pasted without the harness, so the steps say so once and link it.
D4. Evidence placement. Visible: scope, grounds, cause in one sentence, what was observed. Bold "Testing and verification" spoiler: where it ran, both runs, the kicks difference, limits, proof link. Plain folds: decisive lines of a stock arm, the fixed arm, the interval tree. Alternative: D3.7's single fold and no spoiler. Prefer the spoiler plus three plain folds: the user's 15 Dec rule keeps testing info out of visible text, and the brief asks for plain trace folds.
D5. Additional information. `Related to #8552`; fix direction in 3-4 short sentences (map at an unpopulated page from xen_alloc_unpopulated_pages(), unmap in ioreq_free(), read the VMA fields before mmap_write_unlock(), stop storing the frame in vm_pgoff); the July upstream version maps the same way, so the next upstream posting needs the fix too; mainline Linux doesn't contain the change (July posting and August drop linked); the lock concern marked as found by reading only, apart from the tested mapping and cleanup changes.
- Option: @-mention the commit author. Rejected: no such request from them (unlike ben's for his areas, D3.10); the commit and #8552 route it, and maintainers assign.
D6. Left out: the virtio-bits, vdpa and gntdev side results; the boot warnings; how it was found; any model narration. The two overclaims from the README review stay out: no claim that 0xdeadc0de was seen inside the aliased page, no claim that every arm of both runs got 3 of 3 kicks.
D7. Title. A: "Dom0 maps a qube's ioreq page over its own RAM page on the qubes-dev kernel [sec:low]" (brief's example; symptom, place, no component prefix). B: "PV dom0 on the qubes-dev kernel maps a VirtIO-GPU qube's ioreq page over a dom0 RAM page [sec:low]" (more precise, longer, two possessives). Prefer A (D3.3, W12).
D8. Disclosure: one sentence naming finder, verifier and fallback, priority judge, writer and critic(s), "with no step done by hand" (house form of #11413's and EXP-U33's issues).

## Choice
After round 1 (answers in council round-1/RESPONSES.md):
- D1 B: Brief summary opens with the grounds and "on the unreleased qubes-dev kernel"; the next sentence says no released kernel has the code; the commit goes under Qubes OS release.
- D2: one issue about the alias; the interval tree as one Additional information bullet and a limitation of the prototype.
- D3 A: numbered steps, the test program named as the stand-in for the frontend; one observable Expected and its Actual.
- D4: bold Testing and verification spoiler, then plain folds "Unmodified development kernel" and "With the prototype".
- D5 as narrowed above; D6 unchanged; D7 "PV dom0 can map a qube's ioreq page over its own RAM on the qubes-dev kernel [sec:low]"; D8 one sentence.
