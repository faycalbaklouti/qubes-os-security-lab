# Council DOCS-PROOFS-11-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 31 cuts applied, 0 not found | - | - | 74 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 56 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-11-A2/round-1/cut-docs.patch` (31 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Both patches were mailed as anonymous `[RFC PATCH]` mails" WITH "Both patches were sent as anonymous `[RFC PATCH]` submissions"
- REPLACE "A pair of throwaway PVH guests ran the drivers: one guest runs xen-netback and is the network VM of the other, which runs xen-netfront." WITH "One throwaway PVH guest ran xen-netback as the network VM for another running xen-netfront."
- DELETE "Nothing was loaded in dom0."
- REPLACE "With both patches the same calls fail cleanly and the kernel log stays clean." WITH "With both patches the same calls fail without kernel warnings or Oops."
- REPLACE "The `mmap_resource` patch on this page is a first version. Review found its page rollback wrong before it was mailed, so" WITH "The first `mmap_resource` patch had an incorrect page rollback, so"
- DELETE "The last row is the regression check."
- REPLACE "The exact commands, markers, messages and exit codes of each scenario are in the first fold below." WITH "The first fold gives each scenario's commands, markers, messages and exit codes."
- REPLACE "The earlier host-script tests behind the issue are on a separate page:" WITH "Earlier host-script tests:"
- DELETE "These were early checks."
- DELETE "`pre` is the unpatched code."
- DELETE "What each test does, and the exact results:"
- REPLACE "The exact output of each test, with its log file:" WITH "Test output and logs:"
- DELETE "Whether a bad QubesDB message should end the unikernel is unchanged and out of scope."
- DELETE "This head is no longer the PR."
- REPLACE "The behaviour for unresolved `dsthost=` rules is unchanged (same as `main`), on purpose." WITH "This branch deliberately keeps `main`'s handling of unresolved `dsthost=` rules."
- DELETE "This branch doesn't change that."
- DELETE "Evidence tier: live, on bare metal."
- REPLACE "Each build's hash was compared with the `qubes-firewall.sha256` committed at that commit." WITH "Each build's hash was checked against that commit's `qubes-firewall.sha256`."
- DELETE "The details of each row:"
- REPLACE "The probes where the builds differ:" WITH "Differences:"
- REPLACE "The other probes gave the same result on both builds:" WITH "Same results on both builds:"
- DELETE "The two bypasses follow:"
- REPLACE "Everything else gave the same result on both builds:" WITH "Same results on both builds:"
- DELETE "The probes in detail:"
- REPLACE "The length limit tested here is no longer part of it." WITH "The PR dropped the tested length limit."
- REPLACE "whose source tree is the same as that of the commit tested here, `f9fcab55`." WITH "with the same source tree as the tested `f9fcab55`."
- REPLACE "The issue names the tested base, main `e2a837d`. The logs themselves don't print a commit." WITH "The issue identifies main `e2a837d` as the tested base; the logs omit the commit."
- DELETE "It can't, for the default pair."
- REPLACE "Each run killed the viewer 10 times. The table counts the kills the qube survived and those after which a new viewer attached." WITH "Each run killed the viewer 10 times."
- REPLACE "Each cell gives what the old address, then the new address, read after each step of the list above. Step 0 is the baseline before the first write." WITH "Each cell shows the old address's value, then the new one's. Step 0 precedes the first write."
- DELETE "That's why passthrough qubes work today."

### Reader

1. This updates 26 proof READMEs covering Linux Xen drivers, Heads, Mirage unikernels and other Qubes components. The pages describe what the tests showed, which revision was tested and where to find the evidence. Several also explain why an earlier fix was superseded or never submitted.

2. The problem with the existing documentation is not stated. The individual pages describe who encounters each bug, including cases where the suspected failure could not be reproduced.

3. It puts the results near the top of each page, adds before-and-after tables, identifies the test environment and its limits, and links older results to later revisions. It also updates the upstream status and records who ran the tests and reviewed the text.

4. Not stated. The benefit I see is that I can tell whether a result applies to the current patch before reading the logs.

5. I would check three things before merging:
   - The mirage-net-xen table reports stock results for T5 and T6, but the text says the stock run stopped at T4. Where did those two results come from?
   - The firewall #244 summary says an unresolved `drop dsthost=` rule drops traffic, but the combined build lets traffic through after NXDOMAIN and NODATA answers. Does the summary mean only when the resolver fails to answer?
   - The dnshole #14 page says the PR merged on 15 December but still calls its pre-merge base “current `main`.” Which other references to `main` mean the version at test time?

6. I would have skipped these sentences, counting repeated wording once:

   - “The files are copied verbatim from the test run's working directory.”
   - “Only lab host names, addresses and instance IDs would be replaced.”
   - “Paths under `/srv/` in the logs are the lab's scratch directories.”
   - “The file is copied verbatim from the test run's working directory.”
   - “Paths under `/srv/` are the lab's scratch directories.”
   - “The scripts are the same as in the earlier #84 record, with renamed qubes.”
   - “The scripts are the same as in the earlier #13 record, with renamed qubes.”
   - “A question about it was drafted for #239 but never posted, because the maintainer's #244 now makes an unresolved `drop dsthost=` rule drop the packet.”
   - “The branch was never offered.”
   - “Nothing here depends on it.”
   - “The raw frames, about 30 MB, are not published.”
   - “The videos are built from all of them.”
   - “The PR head at the time, `7781c7e8`, was +112/-118.”
   - “The PR head at the time, `8fda120b`, was +42/-10.”
   - “The full console holds a machine id and stays out.”
   - “The full console holds a machine id, so it is kept out.”

7. There is no “Testing and verification” fold in the supplied text. The pages themselves are the verification records. I would open the individual trace folds where a result needs checking, particularly the two versions of the privcmd fix, because the first version passed its tests despite an incorrect rollback.
