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
