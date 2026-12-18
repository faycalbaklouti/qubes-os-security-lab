# DOCS-PROOFS-11-A2, round 2: responses

Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points. 24 cuts; 23 applied as written (two of them on both pages where the same sentence stood, because the tool changes only the first match), 1 rejected. The reader's three questions led to three changes, and one sentence it would have skipped was merged.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | gntalloc: "Both kernels were built from the same sources and config" | applied |
| 2 | xen-net: delete "The unpatched kernel is torvalds/linux `c7e6e95444f8`." | applied; Kernels and guests names the commit |
| 3 | privcmd v2: "This was wrong:" | applied |
| 4 | Heads: "These tests cover the two patches..." | applied |
| 5 | Heads: "The first fold lists commands and messages for each scenario." | applied; the fold summary names the markers and exit codes |
| 6 | net-xen: first two sentences merged | applied |
| 7 | 84-mv2: delete "Over real Xen vchan, `main` against this branch." | applied |
| 8 | 84: "On both builds, QubesDB firewall rules sync," | applied |
| 9 | 241 and 242: "Each uses the next as its net qube. Log name suffixes are in parentheses:" | applied on both pages |
| 10 | 242 and dnshole 13-mv2: delete "The `main` build reproduces the committed hash." | applied on both pages; the Code lists say "(= committed hash)" |
| 11 | 243-244: evidence sentence for point 3 | applied |
| 12 | 243-244: delete "Only `qubes-firewall.sha256` conflicts. Main's file was kept, so its hash doesn't apply." | rejected: six posted comments link this section's anchor, so readers land here, and the merge detail explains the hash they see in the table; the build list repeats it further down |
| 13 | 243-244: delete the freshness line in Not covered | applied; Where it ran states it |
| 14 | 243-244: "Log name suffixes are in parentheses." | applied |
| 15 | 46: "Later records: the" | applied |
| 16 | dnshole 13: "PR #13 closes two blocklist bypasses." | applied, then changed after reader question 3 below |
| 17 | dnshole 14: "Probes in table order:" | applied |
| 18 | 20-mv2: delete "The `master` build gives the same hash as that record." | applied; the Code list says it |
| 19 | miragevpn: "With the PR head, the client received replies with SHA-256 hashes" | applied |
| 20 | rust-vmm: "[rust-vmm/rust-vmm#221](...) links these runs." | applied |
| 21 | Salt: delete "The commands and timings:" | applied |
| 22 | viewer: delete "The claim stays unproven, and `full-tcb/17` stays unsent." | applied; the lead gives both |
| 23 | xen-pt: "Only the qube's view of its device is affected." | applied |
| 24 | xen-pt: delete "A note for others:" | applied |

## Reader questions

1. 243-244, which revision "current main" means: the heading keeps its words because posted comments link `#both-prs-together-on-current-main`. The first sentences of the section now say that "current main" in the heading is main on 13 December, `80bdb884`, which has moved on since.
2. privcmd v2, the plain hypercall grouped with the `ESRCH` requests: the log has `ESRCH` for the well-formed requests and the size query, and `IOCTL_PRIVCMD_HYPERCALL(xen_version) = 262163 -> Xen 4.19` for the hypercall (`logs/patched-11331e-mismatch+11331e-rollback+regress.log`). The table now has two rows: "Well-formed requests and size query" and "Plain hypercall on an unrestricted fd | returns Xen 4.19".
3. dnshole 13, "two blocklist bypasses": the spoofed-source test shows only that `main` processed the spoofed packets (the reply found no client). Issue #12 names the two problems as missing source-IP anti-spoofing and NAT-cache hits that skip DNS filtering. The lead now says "PR #13 closes a blocklist bypass and adds the missing check on client source addresses", which keeps the claim at what the page shows.

## Skimmed sentences

- "The x86/xen one went to the x86 maintainers too.": merged into the sentence before it.
- Kept, because each holds a fact a reader of the logs needs: the raw-logs pointer on xen-net (the brief asks for where the raw logs are), the `logs/extra-*` note on privcmd v2, the provenance sentences of the three file-list pages, the "scripts are the same as" lines, "The `main` builds reproduce the hashes of the earlier #84 record.", "Log name suffixes are in parentheses.", the KSM sentence, "There are no mouse clicks in this run." (why the videos show no click markers), and the model and disclosure lines.
