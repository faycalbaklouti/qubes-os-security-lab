1. The ISO builder caches template RPMs that lack a valid Qubes signature. The issue flags this as a high-priority security problem.

2. The builder caches RPMs without a valid signature. Who is affected and what happens to those RPMs afterward are not stated.

3. Not stated.

4. Not stated.

5. Can an invalid RPM reach the finished ISO, or does a later check reject it? Who controls the RPM source? Does the fix cover existing cache entries as well as new downloads?

6. None.

7. Yes. I’d want to see whether an invalid RPM is actually used to build the ISO and whether valid signed templates still work. No testing section is visible in the supplied text.
