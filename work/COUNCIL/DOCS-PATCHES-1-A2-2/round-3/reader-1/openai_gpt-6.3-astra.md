1. This rewrites eight pages documenting the first round of tests for Qubes OS hardening patches. It distinguishes the versions originally tested from patches later repaired, withdrawn, replaced or submitted upstream.

2. Readers could mistake passing tests for evidence that the patches currently in the repository work. Some original patches introduced regressions themselves, including a DNS leak and a clipboard failure after about 24.9 days. Several tests used stubs rather than a running Qubes system.

3. Each page now identifies the patch status near the top, links to later evidence where available, and separates the original findings, test results and limitations. The change is documentation only.

4. Keeping the original results alongside the later review decisions lets readers see what was actually tested and why some patches changed.

5. I would check that the commit IDs, test counts and upstream status claims match their sources. In particular:
   - The qrexec page reports five existing failures but shows four failure names in the supplied extract.
   - The QubesDB status paragraph has an unclosed parenthesis around the second-pass evidence link.
   - Several pages say the raw logs are unavailable in the repository. Can readers independently verify the summarized results from the published material?

6. I would have skipped these sentences on a first read:
   - “All working trees were clean after the commit.”
   - “The patch has 71271 bytes and was made with `git format-patch -1`.”
   - “The secret regex scan found no matches.”
   - “The hunk header is updated to `+20241,20`, with the later hunk offsets and the diffstat to match.”
   - “The context line of 0011 changes from `}` to `g_clear_pointer(&tmp, g_free);`, and its header from `-20291` to `-20294`.”
   - “The hunk headers and the diffstat are updated (+3 lines).”
   - “Nothing was pushed.”
   - “Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version.”
   - “Review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no section titled “Testing and verification” in the supplied text. I would open the individual before-and-after results for the withdrawn patches and follow their second-pass links, since those are the cases where a passing first-round test could be most misleading.
