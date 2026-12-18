REPLACE "These five diffs carry three Xen fixes in the form upstream needs: a freed host page left in the p2m by an `ioreq` page, a host crash through a straddling MMIO access to the emulated IO-APIC, and missing bounds in `bind_pt_irq`." WITH "These five diffs cover three Xen fixes in upstream form." because the three section headings name each bug in full.
REPLACE "The diffs are minimal and single-concern, made against upstream" WITH "Each minimal diff addresses one problem in upstream" because this states the scope more directly.
REPLACE "), and verified with `git apply --check` and `-Wall -Werror` hypervisor builds." WITH "). All passed `git apply --check` and `-Wall -Werror` hypervisor builds." because the verification results read more clearly in a separate sentence.
REPLACE "The state upstream below is from the advisories, on 17 December 2026." WITH "Upstream status from the advisories, 17 December 2026:" because only the source and date are needed.
REPLACE "The diffs are " WITH "Diffs: " because the linked filenames identify the patches in both sections.
REPLACE "The diff is " WITH "Diff: " because the linked filename identifies the patch.
REPLACE "The advisory is " WITH "Advisory: " because a short label introduces each advisory and its traces.
REPLACE "The RFC that went to xen-devel on 11 December was marked superseded on 12 December." WITH "The 11 December RFC on xen-devel was marked superseded on 12 December." because both dates and the verdict fit without the relative clause.
REPLACE "no reply to the private report or to the RFC on xen-devel of 11 December" WITH "no reply to the private report or the 11 December RFC on xen-devel" because the date can sit next to the RFC it identifies.
REPLACE "have the full eligibility matrix of all Xen patches in this repository" WITH "cover eligibility for every Xen patch in this repository" because the link already identifies the eligibility notes.
REPLACE "and the details of the `-Wall -Werror` builds." WITH "and `-Wall -Werror` build details." because the shorter phrase preserves the build flags.
REPLACE "These 5 reference diffs for upstream `xen.git` mirror the Qubes R4.3 patches in" WITH "These 5 diffs mirror the Qubes R4.3 patches in" because the title already identifies the upstream repository and purpose.
REPLACE "They use `.diff` extensions, so the `.patch` files aren't counted twice." WITH "The `.diff` extension avoids counting `.patch` files twice." because it states the reason directly.
