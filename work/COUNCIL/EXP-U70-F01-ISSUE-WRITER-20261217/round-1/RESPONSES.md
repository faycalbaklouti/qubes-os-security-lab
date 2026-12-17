# Round 1 responses (plan, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

Critic: openai/gpt-6.3-astra (actual gpt-6.3-astra), ok, 3 blocking points, "blocks submission". Every point is answered below.

## Blocking

1. D2/D4/D5, "the fix removes that line" contradicts the tested prototype. Accepted. The sentence meant the proposed fix, but it reads as if the tested prototype removed the store, and it doesn't: the proof README ("Results: the interval tree") and the verifier's facts note say the prototype keeps `vma->vm_pgoff = pfns[0]`, and `verifier/logs/arm2-fixed.log` still shows `subtree_last_violations=1`. Change: the issue stays about the alias. The interval tree gets one bullet under Additional information: what the store does to the tree, that only the second run checked it, and that the prototype keeps the store, so it doesn't fix that part. Keeping the frame out of `vm_pgoff` is described as proposed and untested. The tree trace stays on the proof page, with no fold in the issue. PLAN.md D2 and D5 are corrected.

2. D1/D6, "Two independent runs showed ... the same commit corrupting the interval tree". Accepted. The issue says that the alias, the uncleared page and the dying domain showed in both runs, and that only the second run checked the tree. The Problem paragraph of PLAN.md is corrected.

3. D1, "a scope sentence first" postpones the security grounds. Accepted, with one adjustment. Sentence 1 of Brief summary carries the attacker (a compromised qube), what it controls (its MMIO requests to a VirtIO device that dom0 serves), the effect across the boundary (Xen writes them into a page that dom0 uses as its own RAM) and "on the unreleased qubes-dev kernel" (D4.1, T1, the QSB Impact shape in SECURITY-WRITING.md section 2). The commit goes under "Qubes OS release", as proposed. The adjustment: the brief asks that the first paragraph of Brief summary state that no released kernel is affected, so its next sentence says so; it no longer opens the summary. The collision condition (Xen picks the frame, the qube doesn't) follows in the second paragraph, with what was shown and its limits.

## Non-blocking

1. Routing and template. Agreed, no change: `[sec:low]`, Minor bug template, six headings, one issue, no PR.
2. D3, numbered steps. Accepted: numbered steps, the test program named as the stand-in for qubes-vhost-frontend with a link to the proof page that holds the version that ran, one observable Expected and the matching Actual.
3. D4, "stock arm" and "fixed arm". Accepted: the plain folds are "Unmodified development kernel" and "With the prototype", below the bold Testing and verification spoiler. The spoiler holds the notification (kick) difference between the runs, the boot with the prototype reverted, the untested frontend and the full-log link.
4. D5, "mainline is unaffected". Accepted: "Mainline Linux doesn't contain this change", with links to the July submission and the August drop. The configuration sentence is left out: "No released Qubes OS kernel has this code" already answers the scope question, and the configuration fact isn't on the proof page (D6 check 9). The mapping and cleanup changes, which the prototype tested, are kept apart from the lock concern, which is marked "found by reading only". Implementation alternatives stay on the proof page.
5. D5, no direct mention of the commit author. Agreed, no change: `Related to #8552` only.
6. D6, exclusions. Agreed, no change: the virtio feature bits, vDPA, gntdev, boot warnings and the discovery story stay out, and so do both overclaims (the `0xdeadc0de` value in the aliased page, 3 of 3 kicks in every boot).
7. D7, title. Accepted: "PV dom0 can map a qube's ioreq page over its own RAM on the qubes-dev kernel [sec:low]". "can" keeps the condition and PV is back. On W12: right, both titles have one possessive; the plan's note was wrong.
8. D8, disclosure. Accepted: one closing sentence naming the models, the fallback and that no step was checked by hand. The role breakdown is the per-step table on the proof page, and its two review placeholders are filled from this council's records before the item is queued.

## Choice

D1 B as adjusted in blocking point 3, D2 one issue about the alias with the tree as a limitation of the prototype, D3 A, D4 the bold spoiler plus the two plain folds named in non-blocking point 3, D5 as narrowed in non-blocking point 4, D6 unchanged, D7 the revised title, D8 one sentence.
