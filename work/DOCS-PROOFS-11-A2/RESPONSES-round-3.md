# DOCS-PROOFS-11-A2, round 3: responses

Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points. 25 cuts; 24 applied as written, 1 rejected. No author wording was added after this round: the pages differ from the round's cut text only where a cut was rejected and where the tool's first-match replacement fell on a removed line of the patch (see below).

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | gntalloc: "Setup, commands and raw logs:" | applied |
| 2 | gntalloc: "latent today, ..." removed from the x86/xen paragraph | applied; the lead says the bug is latent |
| 3 | xen-net: "Normal use was the same on both kernels." | applied |
| 4 | privcmd e2e: "Patched runs logged 0 warnings or Oops." | applied |
| 5 | privcmd e2e: "[Kernel traces](#traces) and raw logs (`logs/`)." | applied |
| 6 | Heads: "The two patches in [`patches/`](patches/) blocked all these cases ..." | applied |
| 7 | Heads issue-2280: "Later QEMU boots of the stock and patched Heads ROMs:" | applied |
| 8 | harness: "The `v2` fixes passed all but one clipboard check." | applied |
| 9 | harness: "Live tests of the current PRs on bare-metal Qubes OS:" | applied |
| 10 | net-xen: mocked-Xen sentence shortened | applied |
| 11 | 84-mv2: "The length check now raises `Failure` ..." | applied |
| 12 | 84-mv2: `badport`/`exit0` sentence shortened | applied |
| 13 | 241: "Both hashes match `qubes-firewall.sha256` in their respective commits." | applied |
| 14 | 242: "The previous head `e76dc9a2` was +24/-9, including the omitted unresolved-drop change." | applied |
| 15 | 243-244: "The netvm or gateway qube runs `responder.py` to serve:" | applied |
| 16 | 46: "Log name suffixes:" | applied |
| 17 | screenshooter: file-name sentence | applied |
| 18 | dnshole 13-mv2: "Each uses the next as its netvm. Log name suffixes are in parentheses:" | applied |
| 19 | dnshole 13: "On `main`, the unikernel logged ..." | applied |
| 20 | ssh-agent 20-mv2: "The agent accepts 256 KiB, rejects one byte more ..." | applied |
| 21 | miragevpn: "All three throwaway qubes were removed after the run." | applied to the page text; the tool had matched the removed `-` line of the patch first |
| 22 | split-dm-crypt: disposables sentence | applied |
| 23 | Salt: delete "No run mixed up a state." | applied; the lead says it |
| 24 | viewer: delete "Each run killed the viewer 10 times." | applied; the lead and the "10 of 10" cells give the count |
| 25 | xen-pt: "Each cell lists the old address's reading first, then the new one's." | rejected: it brings back the possessives on the addresses that round 1 removed, and the current sentence ("Each cell shows what the old address and then the new address read.") was reviewed in rounds 2 and 3 without a cut |

## Reader questions

None of the three questions blocks, and each concerns wording that was already on `main`; changing it now would be author wording after the last round, so each is recorded as a follow-up in SUMMARY.md:

1. x86/xen, "right order in 16 of 30 boots": the x86 record says the race happened in 16 of 30 patched boots, each time with the right order; in the other boots the race was not hit. The parent page keeps its original wording.
2. Salt, serial run of the same-class pair: `salt-run2.log` has only the three parallel runs of the same-class pair (rc 1); the `--max-concurrency 1` run in `salt-run.log` is the Whonix-like pair's. "Re-running with `--max-concurrency 1` works" is therefore not shown for the same-class pair.
3. ssh-agent 20, "both prefixes are rejected": the log lines show the oversized frame rejected with each prefix; the sentence means "with both prefixes, the frame is rejected".

## Skimmed sentences

Kept, as in rounds 1 and 2: the fold pointer on Heads, the provenance sentences of the file-list pages, the "scripts are the same as" lines, the suffix lines, the KSM sentence, and the model and disclosure lines.
