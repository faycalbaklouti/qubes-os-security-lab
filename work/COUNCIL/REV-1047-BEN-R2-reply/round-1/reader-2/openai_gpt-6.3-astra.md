1. Ben asked for dom0's `virt_mode` property to cache its result. The revision caches the first successful read and retries after a failure.

2. `qubesd` opens `/sys/hypervisor/guest_type` on every property access. User-visible impact is not stated.

3. `AdminVM` caches the first successful read for the lifetime of `qubesd`. Failed reads return an empty string without populating the cache.

4. Dom0's mode can change only on reboot, which also restarts `qubesd`.

5. I'd check that a failed first read followed by a successful read populates the cache, and that subsequent accesses don't reopen the file.

6. “The file is read once per qubesd process.”

   “Length: one or two sentences, then the disclosure line exactly in this form:”

   “Written with AI assistance (cache and tests written by Claude Opus 5.5 and reviewed by GPT 6.3 Astra; reply written by Claude Opus 5.5 and cut by GPT 6.3 Astra).”

7. No. There's no “Testing and verification” section in this text. The reported open counts already answer the caching question.
