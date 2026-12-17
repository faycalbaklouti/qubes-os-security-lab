1. A change to the unreleased Qubes development kernel can cause a guest’s MMIO requests to appear in dom0 RAM. The report describes a prototype that fixes the incorrect mapping but leaves a separate bookkeeping problem unresolved.

2. Affected systems need a PV dom0 running the development kernel and serving a VirtIO device for a qube. Under certain memory allocations, a dom0 process can receive an uncleared page, and the guest can remain stuck during destruction. No released Qubes kernel is affected. Neither test demonstrated control of dom0 or disclosure of dom0 data to the guest.

3. The prototype gives the request page a dedicated mapping and removes it when the server is freed. It also moves a VMA read inside the lock. It leaves the interval tree inconsistency unresolved.

4. A dedicated mapping avoids replacing an existing dom0 RAM mapping. The report doesn't explain why the prototype retains the problematic use of `vm_pgoff`.

5. Is the prototype intended for submission, or will the proposed fix also address the interval tree inconsistency? I'd want to see that normal VirtIO operation and teardown still work, and that the remaining bookkeeping problem is resolved or tracked separately.

6. I would have skimmed these sentences:

   > Only the second run checked the tree.

   > It found an ordering error in one extra unmodified boot and a stale end offset in all three compared boots, including the prototype.

   > The [version sent upstream in July](https://lore.kernel.org/all/20260708082934.16038-1-val@invisiblethingslab.com/) maps the page the same way.

   > Written with AI assistance: Claude Opus 5.5 found the bug and wrote the prototype and this text, Gemini 4 Neon and Carbon retested the bug and the prototype, GPT 6.3 Astra reviewed the text, and no step was checked by hand.

7. Yes. The outcome depends on a particular memory allocation, so I'd want to understand how the two independent runs established the result and what normal operation they checked with the prototype.
