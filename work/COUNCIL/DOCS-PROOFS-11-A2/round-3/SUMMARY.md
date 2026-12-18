# Council DOCS-PROOFS-11-A2, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 25 cuts applied, 0 not found | - | - | 89 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 67 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOFS-11-A2/round-3/cut-docs.patch` (25 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Each fix has its own record with the setup, the commands and the raw logs:" WITH "Setup, commands and raw logs:"
- REPLACE "latent today, because no in-tree caller can trigger it. Two racing callers" WITH "Two racing callers"
- REPLACE "A normal-use regression run gave the same results on both kernels." WITH "Normal use was the same on both kernels."
- REPLACE "With the patches, the runs ended with 0 warnings/Oops in the kernel log." WITH "Patched runs logged 0 warnings or Oops."
- REPLACE "The kernel traces are in [Traces](#traces), the raw logs in `logs/`." WITH "[Kernel traces](#traces) and raw logs (`logs/`)."
- REPLACE "The ROM built with the two patches in [`patches/`](patches/) blocked all of these and still booted a normal signed ISO." WITH "The two patches in [`patches/`](patches/) blocked all these cases and still allowed a normal signed ISO to boot."
- REPLACE "The later firmware runs, with stock and patched Heads ROMs booted in QEMU, are on" WITH "Later QEMU boots of the stock and patched Heads ROMs:"
- REPLACE "The second version of the fixes (`v2`) passed every test except one clipboard check." WITH "The `v2` fixes passed all but one clipboard check."
- REPLACE "The live tests of the current pull requests on bare-metal Qubes OS are on" WITH "Live tests of the current PRs on bare-metal Qubes OS:"
- REPLACE "The Xen layer (grant tables, event channels, xenstore) is mocked for the netif harness, so the test writes ring contents exactly as a peer would write them in shared memory." WITH "The netif harness mocks Xen (grant tables, event channels, xenstore) and writes the ring as a peer would in shared memory."
- REPLACE "The change is that the error is a clear `Failure` raised at the length check rather than an `Invalid_argument` from `String.sub`." WITH "The length check now raises `Failure` instead of `Invalid_argument` from `String.sub`."
- REPLACE "The `badport` and `exit0` cases of the earlier record test code that is no longer changed here, so they were not run." WITH "The earlier `badport` and `exit0` tests were omitted because this branch no longer changes that code."
- REPLACE "The stock hash equals the upstream `qubes-firewall.sha256`, and the hash of this head equals the `qubes-firewall.sha256` in the commit." WITH "Both hashes match `qubes-firewall.sha256` in their respective commits."
- REPLACE "The previous PR head `e76dc9a2` was +24/-9, including the unresolved-drop change, which this version left out." WITH "The previous head `e76dc9a2` was +24/-9, including the omitted unresolved-drop change."
- REPLACE "The netvm (or the gateway qube) runs `responder.py`. It serves:" WITH "The netvm or gateway qube runs `responder.py` to serve:"
- REPLACE "Throwaway qubes, removed afterwards. Their names in the logs end in the suffix given:" WITH "Throwaway qubes, removed afterwards. Log name suffixes:"
- REPLACE "All PNGs in `out/` were opened and checked: `*-received.png` is the file the qube got, and `*-desktop.png` is the screen right after." WITH "All PNGs in `out/` were opened and checked: `*-received.png` shows the received file and `*-desktop.png` the screen immediately afterwards."
- REPLACE "Each one uses the next as its netvm, and their names in the logs end in the suffix given:" WITH "Each uses the next as its netvm. Log name suffixes are in parentheses:"
- REPLACE "On `main` the spoofed packets were processed: the unikernel logged `10.137.0.250 does not exist as a client` when the replies came back." WITH "On `main`, the unikernel logged `10.137.0.250 does not exist as a client` when the replies came back."
- REPLACE "A message at the 256 KiB limit is accepted and one byte more is rejected, and a 40 MiB length header no longer runs the agent out of memory." WITH "The agent accepts 256 KiB, rejects one byte more and no longer runs out of memory on a 40 MiB length header."
- REPLACE "All three qubes were throwaway and were removed after the run." WITH "All three throwaway qubes were removed after the run."
- REPLACE "The device disposable still has the device attached read-write, and the header disposable still holds the header and the key file." WITH "The device disposable retains read-write access to the device, and the header disposable keeps the header and key file."
- DELETE "No run mixed up a state."
- DELETE "Each run killed the viewer 10 times."
- REPLACE "Each cell shows what the old address and then the new address read. Step 0 precedes the first write." WITH "Each cell lists the old address's reading first, then the new one's. Step 0 is before the first write."

### Reader

1. This rewrites 26 proof READMEs covering Linux Xen, Heads, Mirage and other Qubes components. It puts the observed results first and distinguishes earlier patch versions, current upstream fixes and findings that didn't reproduce.

2. The individual records explain what breaks and who is affected. What goes wrong with the existing documentation, and for whom, is not stated.

3. The change reorganizes the test results into before-and-after tables, adds links to later revisions, updates upstream submission status and spells out what each test didn't cover. It also adds attribution for the tests and documentation.

4. Not stated. The apparent reason is to let reviewers find the result quickly without mistaking an older test for evidence about the current patch.

5. I'd check that the revision links point to the right test records and that the new summaries agree with the logs. Three points stood out:
   - The x86/xen table says the patched kernel used the right order in 16 of 30 boots. What happened in the other 14?
   - The `qubesctl` page says serial execution resolves the same-class collision, but the serial result shown is for the Whonix-like pair. Is there a separate run for the same-class pair?
   - The first SSH agent record says “both prefixes are rejected” in the oversized-frame test. Was it the frame length that was rejected with either prefix? The normal-use results say the new prefix works.

6. I would have skimmed these repeated or administrative sentences:

   - “The first fold lists commands and messages for each scenario.”
   - “The logs are copied unchanged from the working directory of the test run, except that lab host names, addresses and instance IDs would be replaced.”
   - “Paths under `/srv/` in them are the lab's scratch directories.”
   - “The scripts are the same as in the earlier #84 record, with renamed qubes.”
   - “The scripts are the same as in the earlier #13 record, with renamed qubes.”
   - “All three qubes were throwaway and were removed afterwards.”
   - “Log name suffixes are in parentheses.”
   - “Nothing here depends on it.”
   - “Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.”
   - “Written with AI assistance.”

7. There is no fold titled “Testing and verification” in the supplied text. These pages are themselves the verification records. I'd open the individual trace folds where a result needs checking, particularly the privcmd cases where the first patch and v2 behave differently.
