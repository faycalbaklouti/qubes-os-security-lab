1. This advisory covers security problems in the optional Qubes Windows Tools and their bundled PV drivers. It explains which problems were demonstrated in a live Windows qube, what users can do now, and which fixes are still pending upstream.

2. A compromised qube with permission to open URLs or files in a Windows qube can start programs there. A standard Windows user can gain `SYSTEM` privileges within that qube. Compromised network or block backends may also crash Windows or retain access to its memory, although those driver findings weren't tested in a running Windows qube.

3. The proposed fixes restrict which URLs and files Windows opens, run command processing with the caller's privileges, and add checks to the PV drivers. The advisory also corrects an earlier statement that none of the fixes had been tested in a live Windows qube.

4. The tools currently trust input from other qubes, local users and device backends beyond what those parties should control. The fixes restrict that trust. The maintainer prefers an explicit editor over a list of forbidden file extensions, but the final handler design is still pending.

5. I'd check three things before merging:
   - Why recommend `ask` as a workaround when the default confirmation already hides the URL or filename? What protection does that give users who approve the request?
   - Which version of the `OpenInVM` fix passed the live Windows tests: the repository's blocklist or the upstream editor approach?
   - What evidence supports the claim that both control-flow chains are closed? The page says the PV-driver fixes haven't run in Windows. I'd want the scope of that result stated alongside the claim.

6. I would have skimmed these sentences:

   > This audit reports the URL and file bugs upstream as security issues: [qubes-issues#11363][i11363] and [#11364][i11364] carry the tag `[sec:mid]`.

   > The audit covered all 5 repositories of the tools for R4.3 and all 576 files (`140,929` lines) of the `qubes-vmm-xen-windows-pvdrivers` submodules ([coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s7-windows-tools-pvdrivers-coverage.md)).

   > This audit answered on 16 December with test results for two ways to store it, and his choice is pending.

   > The findings were also reported to `security@qubes-os.org` and `security@xenproject.org` on 10 December 2026.

   > On 12 December 2026 the upstream status added [core-agent-windows#21][pr21], with omeg's request of 10 December.

   > Models used: finding and patches by models the records don't name, review by Gemini 4 Carbon, text by Claude Opus 5.5.

7. Yes, but there's no collapsed section titled “Testing and verification” in this rendering. The visible “Fix and how it was tested” section answers most of my questions about the test environment. I'd open “Results, proof files and reproduction command” to see what the control-flow checks actually established.
