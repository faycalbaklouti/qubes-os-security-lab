BLOCKING: none

NON-BLOCKING:
- Page 05, line 28 (W2, S4): “as already happens after a `kill -9` of the service” generalizes a specific observation. The crash trial in `EVIDENCE-round-8A.md` supports the comparison. | Optional: “In the `kill -9` test, the rules stayed in place.” This follows [DOCS.md §7](inputs/prose/DOCS.md#7-accuracy-and-tone).
- Page 05, line 136: The workaround blocks all forwarded traffic, including established connections. The tested patch blocks new connections. The restart caveat remains visible, and the commands stay linked rather than duplicated. | Keep the distinction and the link. [SECURITY-WRITING.md §4](inputs/prose/SECURITY-WRITING.md#4-impact-scaled-to-severity) calls for precise limits.
- Page 08, line 88: Making the series the subject shortens the subject without changing which upstream fix is absent. The separate boot test remains distinct from the series tests. | Keep the revision and the existing evidence placement. [DOCS.md §2](inputs/prose/DOCS.md#2-page-structure) favors stating the essential fact before linking to details.
- Pages 01–11, `Models used:` (S6): The checker flags the longer disclosure on both supplied pages. All four named text reviewers returned substantive reviews, including Opus in rounds 2 and 3. The eleven additions preserve the original credits. | Keep the single disclosure line. The role labels distinguish authorship from review, as requested in [desktop-linux-manager#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338). The remaining W11 warnings concern unchanged technical passages.
- Both complete advisories passed the mechanical check with zero failures. These are tracker pages, so the PR-specific testing spoiler rule does not apply. | Keep verification accessible on the pages and superseded material folded.

CHOICE: Keep the three firewall options neutral. Retaining existing rules preserves connectivity, blocking new connections changes service-stop behavior, and clarifying the documentation preserves current behavior. The [upstream discussion](https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7734980171) establishes no maintainer preference among them.

VERDICT: ready
