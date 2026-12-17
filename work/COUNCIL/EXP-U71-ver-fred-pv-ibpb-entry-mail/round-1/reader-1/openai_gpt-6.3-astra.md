1. Xen's FRED paths skip the speculation mitigations that Xen selects for PV guests. With `spec-ctrl=ibpb-entry`, Xen also disables IBPB on context switches, leaving neither barrier in place. The report demonstrates missing MSR writes in an emulator, not a data leak.

2. An unprivileged PV guest could attempt branch target injection against the next domain running on the same CPU, including dom0. The main concern is AMD hosts running Xen 4.22 with FRED enabled and `spec-ctrl=ibpb-entry` explicitly selected. Intel's experimental FRED support also skips other PV mitigations. The report says default Qubes installations are unaffected.

3. There is no patch. The report proposes running the existing PV speculation mitigations on FRED entry and exit. As an interim measure, Xen could retain IBPB on context switches and stop advertising mitigations it doesn't execute.

4. The existing mitigation selection assumes that PV entry performs the requested actions. Reusing those actions on the FRED paths would make that assumption true again.

5. I'd ask whether the affected AMD hardware actually selects the reported combination of mitigations, and whether a context switch between two domains confirms the missing barrier. Before merging a fix, I'd want evidence that both entry and exit protections run as intended, including the actions the MSR counters cannot measure.

6. I skimmed these sentences:

   > I've published the finding, its proof and the rest of my audit publicly on GitHub.

   > Qubes OS R4.3 ships Xen 4.19.6, which has no FRED code.

   > The entry path came with 0e9cc04453fc ("x86/traps: Introduce FRED entrypoints").

   > The exit path came with 87cfcbe9f0b5 ("x86/pv: Guest exception handling in FRED mode").

   > Written with AI assistance: Gemini 4 Neon found this, Claude Opus 5.5 verified it and wrote this report, and no person checked the results by hand.

7. There is no collapsed “Testing and verification” section. I'd open the linked proof page because the security claim concerns supported AMD configurations, while the measurements come from an emulated Intel CPU. The inline table already makes the missing MSR writes clear.
