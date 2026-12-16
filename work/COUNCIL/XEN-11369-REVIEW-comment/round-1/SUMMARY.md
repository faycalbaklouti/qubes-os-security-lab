# Council XEN-11369-REVIEW-comment, round 1 (reply, QubesOS/qubes-issues), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut comment.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 39 s |
| reader comment.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## comment.md

Cut text: `/srv/lanes/council/XEN-11369-REVIEW-comment/round-1/cut-comment.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I reviewed the public record of CPU side-channel attacks for the four areas in this issue. None of them matches an attack that was shown to work between qubes on a setup like Qubes OS's, with SMT off and current microcode." WITH "None of the four areas in this issue matches a published CPU side-channel attack shown to work between qubes with SMT off and current microcode."
- REPLACE "Turning the three remaining mitigations on by default would not stop any attack that was demonstrated." WITH "Enabling the other three mitigations by default would stop no demonstrated attack."
- REPLACE "Eager FPU switching stays the one default change I'd make:" WITH "I'd change only the FPU default to eager switching:"
- REPLACE "Lazy FPU switching was the path for LazyFP in 2018, which read the previous vCPU's FPU registers on Intel Core CPUs." WITH "In 2018, LazyFP exploited lazy switching to read the previous vCPU's FPU registers on Intel Core CPUs."
- REPLACE "On AMD, where it still switches lazily, AMD and the Xen advisory say the CPUs aren't affected." WITH "Xen still switches lazily on AMD. AMD and the Xen advisory say those CPUs aren't affected."
- REPLACE "Cache attacks between Xen VMs were shown in 2012 to 2015, first through a core's L1 cache and then through the last-level cache, which every CPU shares between cores, against crypto code that wasn't constant-time; the libraries fixed that." WITH "From 2012 to 2015, attacks between Xen VMs used first L1, then the last-level cache shared across cores on every CPU. The libraries fixed the affected crypto code, which wasn't constant-time."
- REPLACE "The cluster L2 is a smaller shared level of the same kind, which the data-leaks page already counts as a leak Qubes can't prevent." WITH "The cluster L2 is a smaller shared cache of the kind the data-leaks page says Qubes can't protect against."
- REPLACE "The clock channel I measured is a cooperative covert channel." WITH "The measured clock channel is cooperative and covert."
- REPLACE "and the vendors answered it with guidance for crypto developers, not microcode." WITH "and vendors issued guidance for crypto developers, not microcode."
- DELETE "What Qubes already does works."
- REPLACE "and the Qubes bulletins for the 2025 and 2026 CPU bugs came out within three days of Xen's." WITH "and Qubes published its 2025 and 2026 CPU bulletins within three days of Xen's."
- REPLACE "The real residual risk is CPUs past their vendor's microcode servicing date, shared caches and frequency effects that no vendor mitigates, and new hardware bugs at two to four a year." WITH "Risks remain: CPUs past microcode support, shared caches and frequency effects no vendor mitigates, and two to four new hardware bugs a year."
- REPLACE "Sources, the per-attack details, and the options with a cost" WITH "Sources, attack details and options with a cost"

### Reader

1. The comment reviews four possible Xen CPU mitigations for Qubes R4.3. It recommends enabling eager FPU switching by default and leaving the other three optional because none addresses a demonstrated attack between qubes under the stated conditions.

2. Xen still uses lazy FPU switching on AMD processors, but the comment identifies no known attack against those processors. No current cross-qube compromise is demonstrated for users with SMT disabled and current microcode.

3. The proposal would make eager FPU switching the default in R4.3 and document the other three mitigations as opt-in options.

4. Linux and newer Xen versions have dropped lazy switching, and the author measured no performance cost on the tested Xeon. The other mitigations impose costs without addressing a demonstrated attack in the stated configuration.

5. I'd ask whether eager switching was benchmarked on AMD, where the default would actually change. Was the Xeon already using eager switching during the baseline measurement? I'd also check the evidence behind the claim that the current defaults block every cross-domain CPU attack in Xen's advisories.

6. I would have skimmed these sentences:

   > From 2012 to 2015, attacks between Xen VMs used first L1, then the last-level cache shared across cores on every CPU.

   > The libraries fixed the affected crypto code, which wasn't constant-time.

   > Its non-cooperative form, Hertzbleed, is a slow timing attack on code whose power draw depends on its secrets, and vendors issued guidance for crypto developers, not microcode.

   > "Not affected" lists also change: AMD corrected its statement on Zen 5 and TSA last month.

7. There is no “Testing and verification” section in the rendered comment. I'd open the linked review to check the benchmark setup and whether the performance result applies to AMD.
