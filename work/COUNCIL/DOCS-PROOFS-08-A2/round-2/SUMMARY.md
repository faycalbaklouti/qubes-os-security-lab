# Council DOCS-PROOFS-08-A2, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 35 cuts applied, 2 not found | - | - | 89 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 55 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-08-A2/round-2/cut-docs.patch` (35 cuts applied, 2 not found in the text).

### Cuts

- REPLACE "With each patch, the repository's full `./run-tests` passed, the new tests included:" WITH "The full `./run-tests` suite passed, including the new tests:"
- REPLACE "The bad name only reaches the script when a policy rule allows such an argument, and the shipped policy allows only specific ones." WITH "The name reaches the script only if policy allows that argument. The shipped policy allows only specific arguments."
- REPLACE "As of 18 December 2026 the issue is closed. It was closed as completed on 16 December 2026, after" WITH "Status on 18 December 2026: closed as completed on 16 December 2026, after"
- REPLACE "The first lines of the log:" WITH "The log starts:"
- REPLACE "Both patch versions change two more checks." WITH "Both versions change two more checks."
- REPLACE "The bare-metal run of the PR (hand-ported to 4.3.36) is part 6 of the run report in" WITH "The bare-metal run of the PR (hand-ported to 4.3.36) is in part 6 of"
- REPLACE "The base run shows only that the check is missing. The run of the issue's steps shows how the base handles such a backup." WITH "The base run shows only that the check is missing. Running the issue's steps showed how the base handles such a backup."
- REPLACE "The bare-metal dom0 run with full-screen screenshots is part 1 of the run report in" WITH "The bare-metal dom0 run with full-screen screenshots is in part 1 of"
- REPLACE "The repository file of the official template:" WITH "The official template's repository file:"
- REPLACE "A PR template that happens to have conntrack-tools, but not python-daemon, fails open." WITH "A PR template with conntrack-tools but without python-daemon fails open."
- REPLACE "The build folder is not in this proof folder." WITH "The build folder is stored separately."
- DELETE "Rerunning the sign stage signs the file again."
- REPLACE "Rejected means that the target fails with make exit code 2, which stops the build." WITH "Rejected means the target fails with make exit code 2 and stops the build."
- REPLACE "With the fix, the failed signature check makes the target fail and stops the build. The downloaded RPM is still listed in the cache directory:" WITH "With the fix, the target rejects the RPM on signature failure but still lists it in the cache directory:"
- REPLACE "Installed means that the mocked copy step of dom0 wrote the script into the harness." WITH "Installed means the mock dom0 copy step wrote the script into the harness."
- REPLACE "The policy case ran with both policy layouts, the current one and the R4.0 file, with the same results." WITH "The policy case gave the same results with the current layout and the R4.0 file."
- REPLACE "The qube name is shortened from the lab name, from `e2e-…` to `test-…`. The script is the one that ran, with that name changed." WITH "The qube name was shortened from `e2e-…` to `test-…` here and in the script that ran."
- REPLACE "The upgrade tool already handles the same situation: on a system without volume groups, stage 5 of `qubes-dist-upgrade` runs" WITH "On a system without volume groups, stage 5 of `qubes-dist-upgrade` runs"
- REPLACE "whose tree is `04cb1399`, the tree tested here." WITH "with tree `04cb1399`."
- DELETE "Both runs gave the same result."
- REPLACE "Run 2 (11:06 to 11:10 UTC) has the full-screen captures and the video, and the numbers below are from it." WITH "Run 2 (11:06 to 11:10 UTC) supplied the full-screen captures, video and figures below."
- REPLACE "After each step the script ran `qvm-firewall work-test list`. After OK it also ran `qvm-firewall --raw work-test list`. In the net qube it ran `nft list table ip qubes-firewall`." WITH "After OK the script also ran `qvm-firewall --raw work-test list`."
- REPLACE "The cropped window screenshots of run 1 are not used, because the full-screen captures show the same states." WITH "The full-screen captures show the same states as the unused run 1 window crops."
- REPLACE "For a qube with a dot in its name, the Clone qube dialog suggests a name its own validator rejects. So any edit that keeps the dot is refused." WITH "For a qube with a dot in its name, the Clone qube dialog rejects its own suggestion and any edit that keeps the dot."
- REPLACE "This folder is the end-to-end record for the fix in commit" WITH "This folder records the end-to-end test of commit"
- REPLACE "The window can enable the option but can't disable it." WITH "The window can only enable it."
- REPLACE "The official package was run again after the test builds, with the same results as the first time" WITH "The official package gave the same results before and after the test builds"
- REPLACE "With the patched package, `state.sls` of a state file with both states also changed nothing in test mode." WITH "With the patched package, `state.sls` also left both states unchanged in test mode."
- REPLACE "On 16 December it was revised (tree `56868d63`). The revision quotes the hash and keeps the upstream result for an empty field." WITH "The 16 December revision (tree `56868d63`) quotes the hash and keeps the upstream result for an empty field."
- REPLACE "It was found by reading the code, and no user has reported it, so it stays in this tracker as `[bug:low]` and was not sent upstream." WITH "Code inspection found it. No user has reported it, so it stays in this tracker as `[bug:low]` and was not sent upstream."
- REPLACE "It affects only systems with zero or several users in the `qubes` group, and no security impact is claimed." WITH "No security impact is claimed."
- REPLACE "This policy consistency change was not sent upstream, and it stays in the tracker for three reasons:" WITH "This policy change stays in the tracker and was not sent upstream for three reasons:"
- REPLACE "That is what this change does, as a policy choice rather than a fix." WITH "This change narrows the policy by choice, not as a fix."
- DELETE "The change also has a cost."
- REPLACE "A physical GPU was not passed through to `sys-gui-gpu`, which requires bare-metal GPU passthrough. So no prompt was shown, and no input event was sent." WITH "`sys-gui-gpu` requires bare-metal GPU passthrough. Without it, no prompt was shown and no input event was sent."

### Reader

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
