# Council XEN-11369-REVIEW-comment, round 2 (reply, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut comment.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 52 s |
| reader comment.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 57 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## comment.md

Cut text: `/srv/lanes/council/XEN-11369-REVIEW-comment/round-2/cut-comment.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "an attack that researchers have shown between VMs" WITH "a demonstrated cross-VM attack"
- REPLACE "Eager FPU switching is the one default change still worth making, though its cost on AMD, where the default would change, is unmeasured." WITH "Only eager FPU switching is worth adopting by default. Its cost on AMD, where the default would change, is unmeasured."
- REPLACE "the microcode shipped through dom0 updates" WITH "microcode from dom0 updates"
- REPLACE "already blocks every cross-domain CPU attack that has a Xen advisory" WITH "blocks every cross-domain CPU attack covered by a Xen advisory"
- REPLACE "yes, as Linux did in 2016 and Xen 4.22 did; no cost on the Xeon" WITH "yes, as in Linux since 2016 and Xen 4.22; no cost on the Xeon"
- REPLACE "Sources and the options with their cost are in" WITH "For sources, options and costs, see"

### Reader

1. The comment reviews four Xen CPU defaults and whether Qubes OS should change them to improve isolation between qubes. It recommends enabling eager FPU switching by default and leaving the other three settings alone.

2. No cross-VM attack involving these four defaults has been demonstrated on the described Qubes OS configuration. Users with CPUs that no longer receive microcode updates fall outside the stated protection.

3. The comment recommends switching the FPU eagerly on AMD CPUs. It doesn't present a patch.

4. Linux and Xen 4.22 already use eager switching. The Xeon test showed no performance cost, but the cost on AMD remains unknown. The other three changes lack a demonstrated benefit for Qubes OS.

5. I'd ask for AMD benchmarks before changing the default. I'd also check the evidence behind the broader claim that Qubes OS blocks every cross-domain CPU attack covered by a Xen advisory. What does `COUNCIL_CRITIC` refer to in the disclosure?

6. “What's left is CPUs past microcode support, shared caches and clocks that no vendor mitigates, and two to four new hardware bugs a year.”

   “Written with AI assistance (review of the public record by Claude Fable 5.1, this shorter text by Claude Opus 5.5, cut review by COUNCIL_CRITIC).”

7. There is no “Testing and verification” section. I'd open the linked review to check the Xeon measurements and the advisory coverage claim.
