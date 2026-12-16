1. The QubesDB daemon copies a value into newly allocated memory. This change checks whether the allocation succeeded before copying.

2. Not stated. The title implies a failed allocation could lead to an invalid memory access, but doesn't say who is affected.

3. It checks that the allocation succeeded before copying the value.

4. Not stated.

5. I'd check how the daemon handles allocation failure, whether it frees any partially allocated data, and whether the previous database value survives a failed update.

6. None.

7. Yes. I'd want to see how allocation failure was triggered and whether the daemon continued serving requests afterward. No testing section is visible in the supplied text.
