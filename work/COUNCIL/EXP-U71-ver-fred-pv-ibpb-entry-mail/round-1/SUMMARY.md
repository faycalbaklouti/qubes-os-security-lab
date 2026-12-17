# Council EXP-U71-ver-fred-pv-ibpb-entry-mail, round 1 (mail, xen-project/xen), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut xen-fred-ibpb-entry-mail.txt: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 70 s |
| reader xen-fred-ibpb-entry-mail.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## xen-fred-ibpb-entry-mail.txt

Cut text: `/srv/lanes/council/EXP-U71-ver-fred-pv-ibpb-entry-mail/round-1/cut-xen-fred-ibpb-entry-mail.txt` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "It skips the IBPB on entry from a PV guest, and" WITH "It skips IBPB on PV entry, and"
- REPLACE "that option also turns off the IBPB on context switch." WITH "the option disables IBPB on context switch."
- REPLACE "rest of my audit in a public GitHub repository." WITH "rest of my audit publicly on GitHub."
- DELETE "The cause is broader than IBPB. "
- REPLACE "On the way out, restore_all_guest jumps to the ERETU" WITH "restore_all_guest jumps to the ERETU"
- REPLACE "So I think this is a security issue under the Xen security policy for" WITH "I consider this a security issue under Xen's policy for"
- REPLACE "Qubes OS R4.4, still in development," WITH "Qubes OS R4.4 (in development)"
- REPLACE "Until this is fixed, booting with fred=0 avoids it." WITH "Booting with fred=0 avoids the bug."
- REPLACE "built with a small instrumentation that counts WRMSR by MSR" WITH "instrumented to count WRMSR by MSR"
- REPLACE "covers dom0 too, so the test domain counts." WITH "covers dom0 too."
- REPLACE "so for those I have only the source and the disassembly." WITH "so only source and disassembly show those skips."

### Reader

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
