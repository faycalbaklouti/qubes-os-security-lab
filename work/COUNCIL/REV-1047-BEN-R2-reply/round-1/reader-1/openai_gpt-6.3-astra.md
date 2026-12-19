1. This is about caching dom0's mode in AdminVM for the lifetime of qubesd. A failed read doesn't populate the cache.

2. Not stated.

3. AdminVM caches the first successful read and retries failed reads on the next access.

4. dom0's mode can change only on reboot, which also restarts qubesd and clears the cache.

5. I'd check that a failed first read followed by a successful read populates the cache, and that subsequent accesses don't read the mode again.

6. “Written with AI assistance (cache and tests written by Claude Opus 5.5 and reviewed by GPT 6.3 Astra; reply written by Claude Opus 5.5 and cut by GPT 6.3 Astra).”

7. There's no “Testing and verification” section in this reply. I'd open it on the PR to check the failed-read recovery test.
