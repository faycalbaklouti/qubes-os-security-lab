# XEN-KITS-ioreq, answers to round 1

Author of the answers and the revised mail: Claude Opus 5.5 (the writer gate fell back from Claude Fable 5.2),
2026-12-15. Valid critiques: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. The Claude Fable 5.2 slot returned
nothing and counts as not done.

Facts rechecked at staging 217b999d4264 (ioreq.c and memory.c read in full around the cited lines): get_info maps
guest frames when `XEN_DMOP_no_gfns` is not set (ioreq.c:1365-1384). `prepare_ring_for_helper()` takes a page
reference and a writable type reference (memory.c:2118-2122). `ioreq_server_alloc_mfn()` returns -EPERM for a
mapped frame (ioreq.c:273-274). `ioreq_server_alloc_pages()` rolls back on any error (476-477).
`ioreq_server_free_mfn()` clears page and va and calls `put_page_alloc_ref()` and `put_page_and_type()` (317-323).
The tested prototype (branch xk/ioreq, a1336e8189) moves the rollback inside the bufioreq branch.

## Gemini 4 Carbon

Blocking:
1. Flag semantics: accepted. Step 2 now says flags 0, so that Xen maps the ioreq page from a guest frame. GFN
   0xfeff0 is no longer called the legacy page.
2. References and history: accepted. The function drops the allocation reference, which belongs to the guest
   here, and both references that the mapping took. The history cites 6e387461ed6d and f6b6ae78679b with their
   subjects, and fefe9682f9c3 with 12 digits.
3. Models used: accepted (Gemini 4 Carbon in verification and review; Fable 5.2 out of review; one line, S6 noted).

Non-blocking:
- Route, form and links: kept.
- Fix invariant: accepted in words. The error path must never release a page that was mapped from a guest frame,
  and the tested build is described exactly ("runs the rollback only when allocating the buffered ioreq page
  fails").
- Enable after the rollback: accepted as one sentence, marked as from the code and not run.
- Modality on reuse: accepted ("I didn't observe page reuse or access to the memory of another domain"; the
  "can be given to another domain" claims are gone).
- Heavy subjects: partly accepted (the opener now starts with "A compromised device model").
- Mechanism wording: accepted (the components are the subjects).
- Possessives: accepted ("The AGENTS.md file in xen.git", "the privileges of a device model").
- Person and archive number: accepted ("my tracker"; the RFC is named by date and subject).

## Gemini 4 Neon

Blocking:
1. Flag: accepted, as Carbon 1.
2. Reference counts and fix invariant: accepted. The mechanism names the three references and says the server
   keeps a GFN with no page or mapping. The fix paragraph says the page belongs to the guest and that
   `hvm_unmap_ioreq_gfn()` releases the references the mapping took.
3. Models used: accepted, as Carbon 3.

Non-blocking:
- Routing rationale with SUPPORT.md: accepted (both provisions are stated, and the classification is put to Xen as
  a question).
- Call-path order, line 471 and width: accepted (ordered from the entry point; 471-477; within 75 columns).
- Commit citations: accepted.
- Two staging commits: accepted (the scope paragraph says staging 217b999d4264 was compared with the tested tree
  by source).
- Person, shorthand, archive fragment and long sentence: accepted.
- Verification scope: accepted.
- ABI names and comparison step: accepted ("before step 3").
- Remaining D0 points: accepted where they still applied after the rewrite.

## GPT 6.3 Astra

Blocking:
1. Reuse claims: accepted ("I didn't observe page reuse or access to the memory of another domain.").
2. AGENTS.md scope: accepted (both the AGENTS.md and SUPPORT.md provisions, then "Do you consider this a security
   issue?").
3. "first anyway": accepted (removed).

Non-blocking:
- Opener: accepted ("A compromised device model ...").
- Two requests: accepted (one question).
- Public sentence: accepted.
- Agentive subject: accepted.
- Stable branches: accepted ("Comparing the source on 15 December, stable-4.18 to stable-4.22 have the same
  code").
- Modified build and code-reading sentences: accepted.
- "it" referent: accepted ("doesn't change it either" now follows the named path).
- Evidence labels: accepted. One link; the first run is copied unchanged into the folder.
- Models used: kept on one line.
