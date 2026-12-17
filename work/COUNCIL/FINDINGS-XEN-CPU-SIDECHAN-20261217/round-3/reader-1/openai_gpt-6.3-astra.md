1. This reviews which Xen CPU mitigations Qubes OS 4.3 should enable by default. It recommends eager FPU switching because it removes a measurable signal between qubes, and explains why the evidence doesn't justify changing the other defaults.

2. On systems where Xen switches FPU state lazily, a qube can tell whether the previous qube on the same core used AVX. The tests showed activity, not register contents. The AMD default was reproduced using a spoofed CPU identity on Intel hardware, not by running Xen on AMD hardware.

3. It updates the advisory and workarounds, adds a comparison of existing protections and remaining risks, and publishes the Xen 4.19.6-9 test results and source checks. It also corrects earlier recommendations for two ineffective boot options. It doesn't change the shipped Xen configuration.

4. Eager switching eliminated the observed signal, had no measurable cost on the tested Xeon, and follows the direction Linux and Xen have already taken. Its cost on AMD remains unknown. The other proposed changes lack comparable evidence of benefit.

5. Before merging, I'd ask:

   - What supports the claim that Qubes blocks *every* cross-domain CPU attack covered by a Xen advisory? The verification shown is narrower than that conclusion.
   - Why does the options table still describe `ibpb-entry` and `bhb-entry` for dom0 as documented opt-ins when the verification table rejects the previously recommended syntax? Which forms actually work?
   - Does the evidence establish that Xen performs the additional predictor flush at runtime, or only that it reports the setting? The workaround states the former more confidently than the proof supports.
   - What is the “second, wider analysis” that the verdicts supersede? I couldn't identify it from the text.
   - Can the AMD limitation stay prominent wherever the recommendation appears? The distinction between selecting AMD defaults and measuring AMD hardware matters here.

6. I would have skimmed these sentences:

   - “The first record agrees, including its nested Intel Family 15 boot (KSM on at the outer host).”
   - “And two to four new hardware bugs arrive each year.”
   - “Verification of 17 December 2026 covers every claim, the lazy FPU retest on the current R4.3 build and the hardening boot tests.”
   - “These verdicts supersede conflicting claims in the second, wider analysis.”
   - “The other topics in row 13 received no further checks.”
   - “The issue asks about four defaults and carries `[feat:mid]`.”
   - “The finding in row 1 carries the `sec:low` of advisory 77, in line with the `security` label the maintainers gave the issue.”
   - “Merged memory pages don't change what one process reads from its own registers.”
   - “The ISO has no `openssh-server`, so the lab reached dom0 through a small root command runner on a virtio-serial port (lab-agent.py).”
   - “The runner was installed offline, with the Qubes first-run screen masked (offline-fix3.sh).”
   - “The first two boots ran the Xen 4.19.5 of the ISO.”

   I'd also skim the repeated model attribution paragraphs after the first one.

7. Yes, although there's no collapsed “Testing and verification” section in the supplied text. I'd follow the linked test records to check the comparison between lazy and eager switching, the limitations of the spoofed AMD identity, and which conclusions come from boot messages rather than runtime measurements.
