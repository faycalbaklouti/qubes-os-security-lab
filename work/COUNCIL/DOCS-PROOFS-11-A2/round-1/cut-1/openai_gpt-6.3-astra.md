REPLACE "Both patches were mailed as anonymous `[RFC PATCH]` mails" WITH "Both patches were sent as anonymous `[RFC PATCH]` submissions" because “mailed” and “mails” repeat the same point.
REPLACE "A pair of throwaway PVH guests ran the drivers: one guest runs xen-netback and is the network VM of the other, which runs xen-netfront." WITH "One throwaway PVH guest ran xen-netback as the network VM for another running xen-netfront." because the shorter sentence gives both guests' roles.
DELETE "Nothing was loaded in dom0." because the preceding sentence already says the modules were loaded only in the throwaway guests.
REPLACE "With both patches the same calls fail cleanly and the kernel log stays clean." WITH "With both patches the same calls fail without kernel warnings or Oops." because the results specify what a clean log means.
REPLACE "The `mmap_resource` patch on this page is a first version. Review found its page rollback wrong before it was mailed, so" WITH "The first `mmap_resource` patch had an incorrect page rollback, so" because the mailing history that follows explains which version went out.
DELETE "The last row is the regression check." because the normal signed ISO row and the numbered scenario below already identify the regression test.
REPLACE "The exact commands, markers, messages and exit codes of each scenario are in the first fold below." WITH "The first fold gives each scenario's commands, markers, messages and exit codes." because the fold immediately follows.
REPLACE "The earlier host-script tests behind the issue are on a separate page:" WITH "Earlier host-script tests:" because the link identifies the separate record.
DELETE "These were early checks." because the following sentence distinguishes the current live tests from the harness results.
DELETE "`pre` is the unpatched code." because the opening paragraph already defines `pre`.
DELETE "What each test does, and the exact results:" because the numbered list immediately gives both.
REPLACE "The exact output of each test, with its log file:" WITH "Test output and logs:" because both mirage-qubes records introduce the same kind of numbered list.
DELETE "Whether a bad QubesDB message should end the unikernel is unchanged and out of scope." because the preceding two sentences already explain that the unikernel still stops and only the error changes.
DELETE "This head is no longer the PR." because both first-head records immediately give the dates and scope of the revisions that replaced it.
REPLACE "The behaviour for unresolved `dsthost=` rules is unchanged (same as `main`), on purpose." WITH "This branch deliberately keeps `main`'s handling of unresolved `dsthost=` rules." because “unchanged” and “same as `main`” say the same thing.
DELETE "This branch doesn't change that." because the preceding sentence reports identical results for both kernels and the lead explains the deliberate omission.
DELETE "Evidence tier: live, on bare metal." because the lead already states where the tests ran and the next sentence separately identifies the harness-only result.
REPLACE "Each build's hash was compared with the `qubes-firewall.sha256` committed at that commit." WITH "Each build's hash was checked against that commit's `qubes-firewall.sha256`." because the original repeats “commit”.
DELETE "The details of each row:" because the numbered list immediately below the table follows its row order.
REPLACE "The probes where the builds differ:" WITH "Differences:" because the two bullets identify the probes and compare the builds.
REPLACE "The other probes gave the same result on both builds:" WITH "Same results on both builds:" because the table lists the remaining probes.
DELETE "The two bypasses follow:" because the lead already identifies both bypasses and the next two bullets show them.
REPLACE "Everything else gave the same result on both builds:" WITH "Same results on both builds:" because the table identifies the tests.
DELETE "The probes in detail:" because the numbered list immediately describes the probes.
REPLACE "The length limit tested here is no longer part of it." WITH "The PR dropped the tested length limit." because this keeps the distinction between the tested branch and the current PR explicit.
REPLACE "whose source tree is the same as that of the commit tested here, `f9fcab55`." WITH "with the same source tree as the tested `f9fcab55`." because the tree comparison matters more than the repeated reference to the commit.
REPLACE "The issue names the tested base, main `e2a837d`. The logs themselves don't print a commit." WITH "The issue identifies main `e2a837d` as the tested base; the logs omit the commit." because this preserves the source and its limitation.
DELETE "It can't, for the default pair." because the lead already answers the question and the next sentence explains why.
REPLACE "Each run killed the viewer 10 times. The table counts the kills the qube survived and those after which a new viewer attached." WITH "Each run killed the viewer 10 times." because the table headings already distinguish survival from reattachment.
REPLACE "Each cell gives what the old address, then the new address, read after each step of the list above. Step 0 is the baseline before the first write." WITH "Each cell shows the old address's value, then the new one's. Step 0 precedes the first write." because the table already labels the steps.
DELETE "That's why passthrough qubes work today." because the preceding sentence explains why normal guests avoid the stale mapping and the results show normal use working.
