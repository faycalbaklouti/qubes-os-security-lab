1. **What is this about?**

This rewrites 26 Qubes OS audit proof pages so readers can see what failed, what was tested and which fixes the results apply to. It also distinguishes earlier experiments from current pull requests and merged fixes.

2. **What goes wrong today, and for whom?**

Several existing pages give maintainers little more than a list of log files. Readers can mistake a container test for a live reproduction or assume that an earlier test covers the current fix. In the Gentoo firewall case, the original harness even reported the opposite of what the live test showed.

3. **What does the change do?**

It adds descriptions of the affected behavior, before-and-after tables, selected log excerpts, test environments, limitations and links to later results. It records which fixes were revised, merged or closed. The patch changes documentation only.

4. **Why this approach?**

The tables let readers compare results without opening several logs. Keeping the original evidence and linking later runs makes it possible to check historical claims without attributing them to a different revision.

5. **What would you check or ask before merging?**

- Check that the quoted results match the logs, that the relative links resolve and that the dated PR statuses and tested revisions are correct.
- For #11413, does the proposed installer change create a valid LVM devices file? The page says an empty file made with `touch` is insufficient.
- For #11395, why does the environment table say nothing depends on timing when the test explicitly waits for a rule to expire? Also clarify whether the screenshots were inspected by an AI agent: “checked by eye” and “nothing checked by hand” read inconsistently.
- For the sys-gui-gpu record, distinguish the targets returned by policy evaluation from an observed prompt in the opening sentence. The last section says no prompt was shown.
- For #11380 and #11381, confirm what the remaining failing test covers rather than inferring it from its name.

6. **Which sentences did I skim or would I skip?**

I skimmed these recurring sentences after their first occurrence:

> The files retain the test run's original contents and scratch paths.

> The file retains the test run's original contents and scratch paths.

> The files are unchanged copies from the test run.

> Only lab host names, addresses and instance IDs would have been replaced.

> KSM was on in the host, and nothing here depends on timing or memory.

> KSM is off in this dom0, and nothing here depends on timing or memory.

> Written with AI assistance: AI agents ran these tests, Claude Opus 5.5 rewrote this page on 18 December 2026 and GPT 6.3 Astra reviewed the rewrite, with nothing checked by hand.

I would also skip these on a first pass:

> The logs have seven sections, from the build to pylint.

> In the run, `N` was 6.

> The full-screen captures show the same states as the unused run 1 window crops.

> Two leftover qrexec "Operation execution" prompts were closed before run 2.

> They were `qubes.Filecopy` requests from a qube that no longer existed.

> The screensaver and DPMS were left as found.

> At the end DPMS was enabled again.

> This run didn't do that, something else on the machine did.

7. **Would you open “Testing and verification”? Why or why not?**

There is no collapsed section with that title in the supplied text. The proof pages already show the results and limitations directly. I'd open the linked logs where a result contradicts an earlier claim or where the tested revision differs from the current fix.
