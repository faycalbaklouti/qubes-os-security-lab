# Round 2 responses, DOCS-PATCHES-2-A2-2 (v3, qwt, qemu-upstream-master, xen-upstream-staging)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (cut and reader). Result: clean, 0 open reader points.

Round 2 read the pages after the round-1 responses. To keep every sentence reviewed, each cut was either taken exactly as the critic wrote it or left out; no new wording was written after this round, apart from removing one leading space that an accepted deletion left in userspace-c.

15 of 37 cuts were taken as written. The other 22 were left out, each for the reason in the table.

| Page | Cut left out | Reason |
|---|---|---|
| expansion__v3-windows-gui | When the resolution increases, it sends too few grants. | changes the meaning or drops a detail the page needs |
| expansion__v3-windows-gui | Qubes Windows Tools are opt-in, and this sits outside the Qubes security bulletin bar, in | restored in round 1 for a stated reason |
| expansion__v3-windows-gui | The evidence is a sanitizer test bound to the real source. | restored in round 1 for a stated reason |
| expansion__v3-windows-gui |  for `800x600` | deletes a fact or label |
| expansion__v3-windows-gui | It reads past the end of `context->GrantRefs` | changes the meaning or drops a detail the page needs |
| expansion__v3-windows-gui |  and announces the stale dimensions to `qubes-guid` | deletes a fact or label |
| expansion__v3-windows-gui | The same `CAPTURE_CONTEXT` allocated `context->GrantRefs`. | deletes a fact or label |
| expansion__v3-windows-gui | when the requested mode matches `g_ScreenWidth` / `g_ScreenHeight` | changes the meaning or drops a detail the page needs |
| expansion__v3-windows-gui | The single-threaded test changes the globals mid-call to simulate another thread's update. | changes the meaning or drops a detail the page needs |
| qemu-upstream-master | These three diffs fix bugs in the Xen backends of upstream QEMU. They bound the USB address and port in `xe... | restored in round 1 for a stated reason |
| qemu-upstream-master | ## Where they were sent | heading kept: same headings and anchors on every page |
| qemu-upstream-master | ## How they were tested | heading kept: same headings and anchors on every page |
| qwt-win64-upstream | These diffs fix the opt-in Qubes Windows Tools and two Windows PV drivers. | changes the meaning or drops a detail the page needs |
| qwt-win64-upstream | Diffs `01` to `06` are single-concern upstream pull requests. | changes the meaning or drops a detail the page needs |
| qwt-win64-upstream | Diffs `08` and `09` are unsigned `CC0-1.0` reference diffs for the Xen Project's Windows PV drivers. | changes the meaning or reads worse |
| qwt-win64-upstream | State on 18 December 2026, from advisory 40 and | changes the meaning or drops a detail the page needs |
| qwt-win64-upstream | On 14 December he proposed storing a list of approved file handlers. | changes the meaning or drops a detail the page needs |
| qwt-win64-upstream | Local users can no longer choose which account runs the service handler. | changes the meaning or drops a detail the page needs |
| qwt-win64-upstream | Only Admin and SYSTEM can reach this interface. This is a hardening diff (source review only, not built wit... | changes the meaning or drops a detail the page needs |
| xen-upstream-staging | These five diffs carry three Xen fixes in upstream form. They fix | changes the meaning or drops a detail the page needs |
| xen-upstream-staging | Each section below gives the upstream state from the advisories on 17 December 2026. | restored in round 1 for a stated reason |
| xen-upstream-staging | cover eligibility for every Xen patch in this repository | changes the meaning or drops a detail the page needs |

The reasons, in more words: "drops ..." means the new text loses a code name, number or link that the old one has; "restored in round 1" means the round-1 responses already gave the reason for keeping the sentence; "heading kept" keeps the section names that every page shares and that links point to; "deletes a fact or label" means the deleted text holds a fact, a limit of a claim or a label a list needs; "changes the meaning or reads worse" covers cuts that shift what a sentence claims (for example "a rejected notification from dom0" for a notification that dom0 rejects), drop a word that carries a fact (for example "PGP-signed" or "all clean"), or turn a sentence into a fragment.

Reader answers: no blocking point on any page.
