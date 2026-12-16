# Council RESUBMIT-V3-rust-vmm-PR-1-body, round 1 (prose, QubesOS/rust-vmm), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 28 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 22 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 27 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-rust-vmm-PR-1-body/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "`PtrGuard` maps the real grant pages for each access." WITH "`PtrGuard` maps the grant pages on each access."
- REPLACE "Several ordinary operations skip the guard or give it the wrong length, so a backend crashes with SIGSEGV the first time it uses one." WITH "Operations that skip the guard or pass the wrong length crash the backend with SIGSEGV on first use."
- REPLACE "atomic loads and stores (which virtio queue indexes go through)" WITH "atomic loads and stores (used for virtio queue indexes)"
- REPLACE "This version sends each of these accesses through the existing guard. The earlier version added a second mapping path instead. Copies and atomic `load`/`store` now map their pages first." WITH "Copies and atomic loads and stores now map their pages through the existing guard."
- REPLACE "Two overlapping parts of the same lazy region get separate mappings, so a copy between them goes through a temporary buffer." WITH "Overlapping copies within one lazy region use a temporary buffer because the two mappings are separate."
- DELETE "Ordinary mappings behave as before."
- DELETE "See individual commit messages for details."
- REPLACE "Each of the six new unit tests fails on the base and passes here, and every commit passes `cargo test -p vm-memory --all-features` on its own." WITH "All six new unit tests fail on the base and pass here. Each commit passes `cargo test -p vm-memory --all-features`."
- REPLACE "I didn't test a real vhost-user device backend, because Qubes OS 4.3.2 has no vhost-user Xen-grant frontend, so the PR stays a draft; full logs are at PROOF_URL." WITH "Qubes OS 4.3.2 has no vhost-user Xen-grant frontend, so I couldn't test a real vhost-user device backend. The PR stays a draft. Full logs: PROOF_URL."

### Reader

1. **What is this about?** Several memory operations in the Xen backend assume that guest memory is permanently mapped into the host. This PR fixes those operations for grant regions that map pages only when accessed.

2. **What goes wrong today, and for whom?** Backends using `GRANT | NO_ADVANCE_MAP` can crash when copying memory or accessing virtio queue indexes. Empty slices at page boundaries can panic, and `get_host_address()` can return an unusable pointer. Which deployed backends use this configuration is not stated.

3. **What does the change do?** It routes copies and atomic operations through `PtrGuard`, calculates mapping lengths in bytes, skips empty mappings and uses a temporary buffer for overlapping copies. APIs that cannot safely return a reference or host address now return errors for lazy memory.

4. **Why this approach?** The existing guard keeps pages mapped for the duration of an operation. Separate mappings can hide overlap between the underlying pages, and a returned reference would outlive its mapping.

5. **What would you check or ask before merging?** I’d check whether existing callers handle the new errors, whether overlapping copies work in both directions, and whether ordinary mapped regions retain their current behavior. I’d also ask whether “The same code is in rust-vmm main” refers to the bug or the fix, since that affects where this change should land.

6. **Which sentences would I have skipped?** “Written with AI assistance: AI models found the bugs, wrote the patch, the tests and this text, and ran the unit and live tests, with no step checked by hand.”

7. **Would I open “Testing and verification”?** Yes. I’d want to see which real backend exercised lazy grant mappings, whether the crashes reproduced before the fix, and whether normal virtio queue operations still worked afterward.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-rust-vmm-PR-1-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This fixes crashes in `vm-memory` when accessing Xen grant memory lazily. The title doesn't explain what causes the crashes.

2. Accessing Xen grant memory lazily can cause a crash. Who is affected is not stated.

3. It fixes those crashes. How it does so is not stated.

4. Not stated.

5. What triggers the crash? Does the fix preserve lazy mapping and leave eager mapping unaffected?

6. None. I read the entire title.

7. Yes. I'd want to see the crash reproduced before the fix and the same memory access succeed afterward. No testing section is visible in the supplied text.
