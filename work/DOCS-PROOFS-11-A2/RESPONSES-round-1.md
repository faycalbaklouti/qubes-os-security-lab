# DOCS-PROOFS-11-A2, round 1: responses

Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points. 31 cuts; 25 applied as written, 4 applied with a change, 2 rejected. The reader's three questions led to three corrections, and five of the sentences it would have skipped were merged or rewritten.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | "mailed as anonymous `[RFC PATCH]` mails" -> "sent as anonymous `[RFC PATCH]` submissions" | applied |
| 2 | xen-net: two-guest sentence shortened | applied |
| 3 | xen-net: delete "Nothing was loaded in dom0." | applied; "only in the throwaway guests" says it |
| 4 | privcmd e2e: "fail cleanly and the kernel log stays clean" -> "fail without kernel warnings or Oops" | applied |
| 5 | privcmd e2e: first-version sentence shortened | applied; the title still says "(first version)" |
| 6 | Heads: delete "The last row is the regression check." | applied |
| 7 | Heads: fold pointer shortened | applied |
| 8 | Heads: "Earlier host-script tests:" | applied |
| 9 | harness: delete "These were early checks." | applied |
| 10 | harness: delete "`pre` is the unpatched code." | applied; the lead defines `pre` |
| 11 | net-xen: delete the list lead-in | applied |
| 12 | both mirage-qubes pages: "Test output and logs:" | applied |
| 13 | 84-mv2: delete the out-of-scope sentence | applied; "still stops" says the behaviour is unchanged |
| 14 | delete "This head is no longer the PR." | rejected: on the two first-head pages this is the status a reader who arrives from an old permalink needs first; the dates that follow say when, not that the page is out of date |
| 15 | 242: "deliberately keeps `main`'s handling" | applied with a change: "keeps the handling of unresolved `dsthost=` rules as on `main`", because the checker flags a possessive on an identifier |
| 16 | 242: delete "This branch doesn't change that." | applied; the next sentence became "The maintainer's #244 changes this: there, an unresolved `drop dsthost=` rule drops the packet." (the reader also skipped the drafted-question sentence, which told the queue's history instead of the current state) |
| 17 | 243-244: delete "Evidence tier: live, on bare metal." | applied; the lead says "In live tests on bare metal" |
| 18 | 243-244: "checked against that commit's `qubes-firewall.sha256`" | applied with a change: "checked against the `qubes-firewall.sha256` of its commit" (one possessive per sentence) |
| 19 | screenshooter: delete "The details of each row:" | applied |
| 20 | dnshole 13-mv2: "Differences:" | applied |
| 21 | dnshole 13-mv2: "Same results on both builds:" | applied |
| 22 | dnshole 13: delete "The two bypasses follow:" | applied |
| 23 | dnshole 13: "Same results on both builds:" | applied |
| 24 | dnshole 14: delete "The probes in detail:" | applied |
| 25 | ssh-agent 20-mv2: "The PR dropped the tested length limit." | applied |
| 26 | miragevpn 25: tree clause shortened | applied |
| 27 | rust-vmm: "identifies main `e2a837d` as the tested base; the logs omit the commit" | applied with a change: ", and the logs don't name a commit" instead of the semicolon |
| 28 | Salt: delete "It can't, for the default pair." | applied; the lead gives the answer |
| 29 | viewer: delete the table explanation | applied |
| 30 | xen-pt: "the old address's value, then the new one's" | applied with a change: "what the old address and then the new address read" (no possessives on the addresses) |
| 31 | xen-pt: delete "That's why passthrough qubes work today." | rejected: it is the user-visible consequence behind the low-impact rating (normal guests never hit the stale mapping), part of the Impact section of the original record, and the cut rule keeps every claim |

## Reader questions

1. mirage-net-xen, where the stock T5 and T6 results come from: they don't. Run A (stock) stopped during T4, and the log has only T1 to T3 for it (`netif-harness.log` lines 6-12). The T5 and T6 values were run B's (stock mirage-net-xen with shared-memory-ring#46, lines 14-25). The original table showed them under stock too. Fixed: the stock column says "not reached" for T5 and T6, a sentence gives run B's results, and the list says "With #46" or "In runs A and B" instead of "Stock and with #46".
2. firewall #244, "unresolved" against NXDOMAIN/NODATA: the drop applies when DNS doesn't answer; NXDOMAIN and NODATA count as no match (the #244 description and #239). Fixed in the table row ("when DNS doesn't answer, a `drop dsthost=` rule drops...") and in the combined-build row ("both rules ignored as no match").
3. "Current main": both repositories moved after the tests (mirage/qubes-mirage-firewall main is `6188bf46` of 16 Dec; palainp/qubes-mirage-dnshole main is the #14 merge `0f72c419` of 15 Dec, per the GitHub API on 18 Dec). Fixed: the 243-244 page says "main at the time (`80bdb884`, 13 Dec)" and "main has moved on since"; the dnshole 14 page says "`2ea93b74` was `main` at the time of the test". The heading "Both PRs together on current main" keeps its text, because posted comments link its anchor.

## Skimmed sentences

- The three provenance sentences on the file-list pages: merged into two ("copied unchanged ..., except that lab host names ... would be replaced. Paths under `/srv/` in them are the lab's scratch directories."). They stay because the logs contain those paths.
- The drafted-#239 sentence: replaced, see cut 16.
- "The branch was never offered.": merged with the reason that follows it.
- "The raw frames, about 30 MB, are not published." and "The videos are built from all of them.": merged into one sentence.
- Kept: "The scripts are the same as in the earlier ... record, with renamed qubes." (tells the reader where the scripts come from), "Nothing here depends on it." (why the KSM state is given), the two "PR head at the time" diff sizes (they show what "smaller" means), and "The full console holds a machine id ..." (why only the extracted lines are published).
