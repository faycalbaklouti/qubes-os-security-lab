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
