1. **What is this about?** Several memory operations in the Xen backend assume that guest memory is permanently mapped into the host. This PR fixes those operations for grant regions that map pages only when accessed.

2. **What goes wrong today, and for whom?** Backends using `GRANT | NO_ADVANCE_MAP` can crash when copying memory or accessing virtio queue indexes. Empty slices at page boundaries can panic, and `get_host_address()` can return an unusable pointer. Which deployed backends use this configuration is not stated.

3. **What does the change do?** It routes copies and atomic operations through `PtrGuard`, calculates mapping lengths in bytes, skips empty mappings and uses a temporary buffer for overlapping copies. APIs that cannot safely return a reference or host address now return errors for lazy memory.

4. **Why this approach?** The existing guard keeps pages mapped for the duration of an operation. Separate mappings can hide overlap between the underlying pages, and a returned reference would outlive its mapping.

5. **What would you check or ask before merging?** I’d check whether existing callers handle the new errors, whether overlapping copies work in both directions, and whether ordinary mapped regions retain their current behavior. I’d also ask whether “The same code is in rust-vmm main” refers to the bug or the fix, since that affects where this change should land.

6. **Which sentences would I have skipped?** “Written with AI assistance: AI models found the bugs, wrote the patch, the tests and this text, and ran the unit and live tests, with no step checked by hand.”

7. **Would I open “Testing and verification”?** Yes. I’d want to see which real backend exercised lazy grant mappings, whether the crashes reproduced before the fix, and whether normal virtio queue operations still worked afterward.
