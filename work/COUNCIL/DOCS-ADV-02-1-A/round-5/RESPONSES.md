# Round 5 (arbiter round) answers, part A (pages 01 to 11), DOCS-ADV-02-1, written 15 Dec 2026 by Claude Opus 5.5

Round 5 was the arbiter round that the council rule allows after four rounds; its rulings are followed below. Keys: G = GPT 6.3 Astra, N = Gemini 4 Neon, C = Gemini 4 Carbon; B = blocking, NB = non-blocking.

## Blocking points

- G-B1 (07, "or crash it"): fixed. The title now ends "or crash the process that serves its request"; the old title anchor is kept as an inline anchor.
- G-B2 (07, the first version refuses `classic` and `pgp` in one place and lets them change the trust model in another): fixed from the tracker history. Version `1c1abb1` (tracker commit `455898b1`, 29 Nov) allows only `always`, `direct` and `auto`, so the first-version table is right. The second review (`verification/02`, line 247) read the earlier draft `6707eea` (tracker commit `8a803117`), whose list still held `"always", "pgp", "classic", "direct", "auto"`. The review record now says "in the draft it read, `6707eea`, which still allowed them. The first version described above, `1c1abb1`, refuses them", with a correction row.
- G-B3 (08, "upstream Xen fixed this in 4.20"): fixed with the upstream sources. In `xen/arch/x86/mm.c` at tag RELEASE-4.20.0, `subpage_mmio_write_emulate()` writes to the mapped page without the offset; RELEASE-4.20.1, 4.20.2, 4.20.3 and `stable-4.20` add `addr += offset`. `8f36bde2b2a1` ("x86/hvm: fix handling of accesses to partial r/o MMIO pages", 29 April 2025) is in RELEASE-4.21.0 and not in 4.20.0 (GitHub compare). The page now says: "Upstream Xen added the missing offset in 4.20.1, and 4.20.0 still lacks it. Xen 4.21 reworked this code with commit `8f36bde2b2a1`." The boot-test sentence names the fix ("backports `8f36bde2b2a1` and adds the offset"), and a correction row records the change.
- N-B1 (07, status table still read like an upstream tag): fixed: "This audit tags its report of the trust change `[sec:low]`, and on 15 December 2026 the issue had no `security` label."
- N-B2 (04, the harness table adds up to 14 cases, not 15): fixed. The only assignment that matches the stated totals (10 of 15 on `main`, 8 of 13 on `v4.3.20`) is two passing cases in the "empty or oversized" row; the second-pass harness log lists "empty stale reply" and "oversized stale reply" as separate tests. The row now reads "Two stale text replies, empty and oversized | pass, pass | pass, pass", with a correction row. The per-case log of the 11 December re-run is not in the tracker; this is said in the summary.

## Non-blocking points, following the arbiter's rulings

- Credits and `patch by` (all three): kept as the arbiter ruled.
- Identifiers (C, G, N): the arbiter kept identifiers in Fix and Technical details and asked for at most two per sentence in narrative prose. Visible narrative sentences on 03, 04, 06, 07, 08 and the shared kernel check intro were split. Kept with three or more: the list of three CPU model numbers on 08 (a list of IDs), and patch-to-commit mappings in Fix sections.
- 01 lead (G, C): main clause first, short subject: "A disposable that dom0 preloaded keeps its old firewall and tags when you later tighten them on its disposable template."
- 02 (G, N, C): "The client removes restore-only tags from restored qubes"; `#543` "applied to that client" (the 4.3.36 client, proof); `#1032` "built on the 4.3 branch" (4.3.55, proof).
- 03 (G, N, C): the pair explanation gives the reason first; "when they run in parallel"; "Qube Manager"; and the shared-check note now says "`qubes-manager` and the `qubesctl` Salt code", because the fold lists `qubes-manager` (C was right: the round-4 note "the Salt code only" was wrong).
- 04 (G): "The pasted text is whatever the attacker chose, for example a command in a terminal of a qube you trust, or a different payment address."
- 05 (G, N): "In the bare-metal run on Qubes OS 4.3.2, the tables stayed in place after a `kill -9` of the service" and "A `kill -9` of the service did not delete the tables in the bare-metal run"; "Qubes OS documentation"; the shared fold says "no tested case gave `PC` control" instead of "structurally".
- 06 (G): "dom0 accepts any string of digits, and its parser has no length check of its own"; "Commit `1dd5be1` fixes the memory manager. It is the first of the 4 commits in ...".
- 07 (N, G): first person removed; "Qubes OS" where the OS is meant.
- 08 (G, N, C): "A later write to a protected register crashed the domain, and that register kept its value" (proof table, Intel VMX row: crashed on the R/O write, `DBC_ERSTSZ` unchanged); "under QEMU" in the correction row; "Qubes OS ships", "Qubes OS replaces", "which Qubes OS does not set up".
- 09 (C, N, G): the repeated `v4.3.21` sentence is gone from "Am I affected?", and "Who is affected" credits the second review pass; "you don't need to check anything" replaces the existential; the heading stays (anchor, and it answers who).
- 10 (C, N, G): the summary names the PCI write bug; "The bug affects", "The kernel patch has no full verified successor", "hold the patch until the rewrite has been booted", "The second commit of the helper-domain patch".
- 11 (G): kept "Two test templates were updated together"; the same paragraph says that the test did not run a real package update.
- S2 subjects (C): fixed in the 01 lead; the others are kept where the subject is a quoted count or a named test.
- W3 `has` (C): kept; "has unit tests" is the plain verb here.

## Checks after the revision

All 22 pages: fact check OK (page 18 keeps its corrected anchor), no old anchor lost, render check 0 errors, style check 0 FAIL.
