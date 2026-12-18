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
