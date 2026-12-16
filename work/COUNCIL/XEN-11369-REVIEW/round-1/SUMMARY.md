# Council XEN-11369-REVIEW, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut xen-cpu-mitigations-review-2026-12-16.md: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 71 s |
| reader xen-cpu-mitigations-review-2026-12-16.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## xen-cpu-mitigations-review-2026-12-16.md

Cut text: `/srv/lanes/council/XEN-11369-REVIEW/round-1/cut-xen-cpu-mitigations-review-2026-12-16.md` (20 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The residual risk sits elsewhere."
- REPLACE "This page answers a question from our status room of 16 December 2026. Which past attacks concern the areas where the mitigations are off? What risk do they pose now and later? How much of what Qubes OS already does against CPU attacks works?" WITH "On 16 December 2026, our status room asked which past attacks the disabled mitigations address, what risks remain now and later, and how well Qubes OS protects against CPU attacks."
- REPLACE "The page reviews the public record and adds no new measurement, only one read-only check of a running host. Each attack appears with its references and with what it needed and showed. There are no attack mechanics." WITH "This review cites each attack's requirements and results, omits attack steps and adds no new measurements."
- DELETE "For each area this review collected the published attacks that the mitigation addresses."
- REPLACE "Each attack was then judged against the Qubes OS defaults. Those are" WITH "The review compared each attack with Qubes OS defaults:"
- REPLACE "The sources were read, not run. They were the advisories, the Xen 4.19 command-line documentation and its speculation-control code, the Xen support matrix, the Qubes packaging, the Qubes data-leaks page and the papers." WITH "The review also covered Xen 4.19 command-line documentation and speculation-control code, the Xen support matrix, Qubes packaging and the Qubes data-leaks page. No attacks were run."
- DELETE "So on the hardware where the content leak was shown, Qubes OS has switched eagerly since 2018."
- REPLACE "What the issue measured there is an activity signal: a qube learns whether the qube before it on the core used AVX registers. That was measured on an Intel Xeon with lazy switching forced. AMD hardware wasn't measured." WITH "With lazy switching forced on an Intel Xeon, the issue measured only whether the previous qube on that core used AVX registers. It didn't test AMD."
- REPLACE "No published attack targets the shared L2 of an E-core cluster, and one search found none." WITH "No published attack targets the shared L2 of an E-core cluster."
- DELETE "Cache attacks between VMs on Xen were shown in 2012."
- REPLACE "The E-core cluster L2 is a smaller and faster shared level of the same kind between four cores, not a new class." WITH "Four E-cores share a smaller, faster L2 with the same kind of risk."
- REPLACE "Keeping chosen qubes off a shared cluster today takes CPU pools or pinning in Xen, which is supported and done by hand with `xl`." WITH "To keep selected qubes on separate clusters, use Xen CPU pools or pinning manually with `xl`."
- REPLACE "The 5 bit/s channel in the issue is a cooperative covert channel between two qubes." WITH "The issue measured a 5 bit/s covert channel between two cooperating qubes."
- REPLACE "The paper's point is that code written to be constant-time can still leak this way." WITH "The paper shows that even constant-time code can leak this way."
- REPLACE "What Qubes OS already does, and how much of it works" WITH "What Qubes OS blocks and what remains"
- DELETE "Two design properties help as well."
- REPLACE "Against the public record of cross-domain CPU attacks on Xen, this set blocks every attack that was shown, on a CPU that still receives microcode. The residual risk:" WITH "The remaining risks are:"
- REPLACE "One bare-metal Qubes OS 4.3.2 host was read on 16 December 2026 at 17:12 UTC, with read-only commands only." WITH "Read-only checks ran on one bare-metal Qubes OS 4.3.2 host on 16 December 2026 at 17:12 UTC."
- REPLACE "The kernel's vulnerability files read the same in dom0 and in a running PVH qube, line for line." WITH "The kernel vulnerability files were identical in dom0 and a running PVH qube."
- REPLACE "They report a mitigation in place for" WITH "They report mitigations for"

### Reader

1. This reviews whether the four Xen settings questioned in qubes-issues#11369 would have prevented published CPU attacks between qubes. It recommends enabling eager FPU switching everywhere and explains what risks remain even with current microcode and SMT disabled.

2. Qubes sharing a CPU can still signal to each other through shared hardware. The earlier tests demonstrated two channels between cooperating qubes, but neither demonstrated theft of another qube's secrets. Users running software whose memory accesses or power consumption reveal secrets face additional risks, as do users whose CPUs no longer receive microcode updates.

3. The change adds an audit document. It recommends `spec-ctrl=eager-fpu=1` for Qubes OS 4.3 but doesn't change any Xen settings.

4. Eager switching removes the stale register state that Xen leaves across context switches. It follows upstream Xen and had no measurable cost on the tested Xeon. The review found no demonstrated attack on a comparable Qubes configuration that justified the other three changes.

5. I'd ask for three clarifications before merging:
   - What supports the claim that Qubes blocks *every* cross-domain CPU attack in the public Xen record? Does that exclude the published cache attacks and the residual risks described later?
   - Why does the options table describe constant-time software as the fix for clock and power attacks when the Hertzbleed section explicitly says constant-time code can still leak?
   - What evidence supports recommending eager switching on AMD, where the default would actually change? The only reported performance measurement was on a Xeon that already defaults to eager switching.

6. I would have skimmed these sentences because they repeat earlier conclusions, describe the review process or give more historical detail than I needed for the decision:

   > On 16 December 2026, our status room asked which past attacks the disabled mitigations address, what risks remain now and later, and how well Qubes OS protects against CPU attacks.

   > The review also covered Xen 4.19 command-line documentation and speculation-control code, the Xen support matrix, Qubes packaging and the Qubes data-leaks page.

   > No attacks were run.

   > Cross-core attacks through the last-level cache across VMs followed in 2014 and 2015: Irazoqui, Inci, Eisenbarth and Sunar, "Fine grain cross-VM attacks on Xen and VMware", then Irazoqui, Eisenbarth and Sunar (IEEE S&P 2015) and Liu, Yarom, Ge, Heiser and Lee (IEEE S&P 2015).

   > Qubes's bulletins came out within three days of the Xen advisories.

   > QSB-108 came with XSA-471 and QSB-123 with XSA-525 the same day, QSB-112 the day after XSA-488, and QSB-107 three days after XSA-469.

   > 2023 to 2026 brought Zenbleed, SRSO, GDS, DIV, RFDS, native BHI, ITS, TSA, FP divider sampling, the opcode cache bug and TSA-Fill.

   > This confirms the defaults as read from the packaging.

   > SMT is off.

7. There is no collapsed “Testing and verification” section. I would read “Live check on a bare-metal Qubes host” and “Not covered” to distinguish the defaults actually observed from conclusions drawn from source code and published research.
