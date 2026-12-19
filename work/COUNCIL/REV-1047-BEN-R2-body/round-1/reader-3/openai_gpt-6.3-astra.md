1. The PR gives AdminVM a read-only `virt_mode` property that reports whether dom0 runs in PV or PVH mode. This revision caches the first successful read so qubesd doesn’t reopen the kernel file on every request.

2. Each request for dom0’s `virt_mode` makes qubesd reopen the same file. No user-visible consequence is stated.

3. AdminVM caches the lowercased mode after a successful read. A failed read returns an empty string and leaves the cache unset so the next request tries again.

4. Dom0’s mode can change only on reboot, which also restarts qubesd. AdminVM already caches `start_time` the same way.

5. I’d check that a failed first read followed by a successful one returns the correct mode, that PVH works as well as PV, and that attempts to set the property still fail.

6. I would have skipped these editorial instructions:
   - “The description as posted is in body.live.md.”
   - “Everything else stays byte for byte.”
   - “Keep the first sentence ("AdminVM gets a read-only `virt_mode`, as Ben asked.") as it is.”
   - “Replace only the second one.”
   - “Write one or two short sentences in the style of the other list items.”
   - “Don't retell the review history.”
   - “Past tense, plain, one sentence.”

7. Yes. The supplied text is a drafting brief rather than the rendered PR body. The seven opens dropping to one supports the caching change, but I’d open the testing section to see whether it also covers recovery after a failed read and PVH dom0.
