# Council FINDINGS-EXP-U57, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 60 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 44 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U57/round-1/cut-docs.patch` (14 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The signal also shows activity, not data."
- DELETE "R4.4 isn't affected, because its Xen 4.22 has no lazy mode."
- REPLACE "The runs, probes and source lines are in the [re-check record][re], and the [audit notes][notes] list every result of the re-check." WITH "The [re-check record][re] lists runs, probes and source lines. The [audit notes][notes] cover all results."
- REPLACE "When Xen switches a CPU core from one vCPU to another, it can restore the full FPU and vector register state of the next vCPU right away. That is eager switching." WITH "With eager switching, Xen immediately restores the next vCPU's full FPU and vector register state."
- DELETE "The probes read no register contents."
- DELETE "The cost on a CPU that switches lazily by default wasn't measured."
- DELETE "This audit checked those results."
- REPLACE "The cross-qube tests ran between two throwaway PVH qubes that took part on purpose." WITH "Two throwaway PVH qubes cooperated in the cross-qube tests."
- REPLACE "Pooled over the boots that ran each receiver, without the turbo-off runs, they got this many of the 64 bits right:" WITH "Correct bits out of 64, pooled across boots for each receiver, excluding turbo-off runs:"
- DELETE "So the receiver a test uses decides whether `performance` looks like a fix."
- REPLACE "The re-check had no Intel hybrid CPU, so it measured nothing for this item." WITH "Without an Intel hybrid CPU, we made no topology measurements."
- REPLACE "That confirms the point of the item, but the evidence we gave for it doesn't show it." WITH "The source confirms the claim, but the nested tests don't."
- DELETE "Below it, this page keeps its own numbers as measured."
- REPLACE "The source answers the question instead: `detect_extended_topology()` reads only leaf 0xB." WITH "In the source, `detect_extended_topology()` reads only leaf 0xB."

### Reader

1. The audit revisits four Xen settings proposed for Qubes OS in issue #11369. It confirms that lazy FPU switching exposes AVX activity between qubes on R4.3, but overturns several earlier conclusions about clock isolation, performance costs and CPU topology.

2. On R4.3 systems with lazy FPU switching, an ordinary process can tell whether the previous qube on the same core left AVX state in use. It cannot read the register contents. AMD systems use lazy switching by default according to the source, but the hardware tests used an Intel CPU with lazy switching forced on. Separately, two cooperating qubes on different cores can still exchange data through clock changes under the `performance` preset, contrary to the earlier report.

3. The change adds an advisory with an affected-system check, a workaround and verification instructions. It also publishes the audit findings and adds corrections to the original measurement record. It changes no Xen code or Qubes defaults.

4. Eager FPU switching removed the observed signal without a measurable performance cost on the tested Xeon. R4.4 already uses eager switching exclusively. The other findings warrant corrections because the original conclusions depended on one receiver design, differences between boots or observations that didn't establish the claimed CPU topology.

5. I'd check four things before merging:

   - Does the advisory distinguish a missing Xen boot log from a log that actually shows lazy switching? The current instructions could give a false positive when both lines have expired.
   - Does the quoted issue text actually exclude guests with PKRU enabled? Saying a guest with `CR4.PKE=0` can observe the signal doesn't establish that *only* those guests can.
   - Does the evidence justify saying `desired:35` closes the channel, rather than saying neither tested receiver reliably decoded the payload at that setting?
   - Can we replace the remaining `REVIEWERS` placeholders and confirm that the linked proof record is available?

6. I would have skimmed these sentences because they repeat findings already established elsewhere or describe the audit process rather than its results:

   - “The boundary is the isolation between qubes.”
   - “The [re-check record][re] lists runs, probes and source lines.”
   - “The [audit notes][notes] cover all results.”
   - “That day we corrected [our comment][c] there in place, after the re-check.”
   - “That matters here, because the tests measure timing and register state.”
   - “Nothing was fuzzed.”
   - “The [re-check record][re] has the logs, probes and commands.”
   - “Where it disagrees with this page, its result stands.”
   - “In the table, "bare metal" means runs on machine B, and "source" means reading the Xen code.”
   - “The frequency result depends on how the receiver samples its clock.”
   - “For lock hardening, the re-check compared the fastest of seven runs per boot.”
   - “The source shows it.”

7. There is no collapsed “Testing and verification” section in the supplied text. I'd open the linked re-check record because the reversal of the `performance` result is significant, and I'd want to see the comparison between receivers and the stock-boot controls before accepting the corrections.
