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
