None of the four defaults in this issue matches a demonstrated cross-VM attack on a setup like Qubes OS's, with SMT off and current microcode. Only eager FPU switching is worth adopting by default. Its cost on AMD, where the default would change, is unmeasured. With `smt=off`, Xen's per-hardware defaults and microcode from dom0 updates, Qubes OS blocks every cross-domain CPU attack covered by a Xen advisory, on CPUs that still receive microcode.

| Default | Closest published attack | Change it? |
|---|---|---|
| Lazy FPU switching | LazyFP (2018), Intel Core only; Xen has switched eagerly there since | yes, as in Linux since 2016 and Xen 4.22; no cost on the Xeon |
| Shared L2 of E-core clusters | none; past cross-VM cache attacks used L1 or the last-level cache | no; CPU pools or pinning can keep chosen qubes apart |
| Lock hardening | GhostRace, shown only against Linux; Xen has no known vulnerable code | no |
| CPU clock | Hertzbleed, a slow timing attack on code whose power draw depends on its secrets | no; a fixed clock costs turbo |

The residual risk is CPUs past microcode support, shared caches and clocks that no vendor mitigates, and two to four new hardware bugs a year. For sources, options and costs, see [the review](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/docs/audits/xen-cpu-mitigations-review-2026-12-16.md).

Written with AI assistance (review of the public record by Claude Fable 5.1, this shorter text by Claude Opus 5.5, cut review by GPT 6.3 Astra).
