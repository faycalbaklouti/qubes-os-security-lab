1. This advisory covers security problems in the optional Qubes Windows Tools and bundled Windows PV drivers. It distinguishes bugs reproduced in a live Windows 11 qube from those tested only in harnesses or models, and describes workarounds and pending upstream fixes.

2. A compromised qube allowed to send URLs or files to a Windows qube can start programs there. A standard Windows user can gain `SYSTEM` privileges inside that qube. The driver findings also suggest that a compromised network or block backend could crash Windows or retain access to its memory, although neither effect was tested in a running Windows qube.

3. The proposed fixes restrict accepted URLs, change how Windows opens incoming files, and run pipe commands under the caller's privileges. The driver patches check buffer bounds and prevent memory from being released while a backend still has access. The advisory also corrects an earlier statement that no live Windows tests had been performed.

4. Restricting URLs and choosing an explicit editor prevents incoming data from selecting arbitrary programs. Impersonating the pipe client prevents callers from choosing their own privileges. The driver fixes address invalid buffer accesses and failed grant revocations. The maintainer prefers an explicit editor over an extension blocklist.

5. I'd check whether the live `OpenInVM` results apply to the repository patch or the current upstream proposal, since they use different approaches. I'd also check whether the driver evidence supports the categorical crash and memory-access claims, and whether the affected-system check tells users enough to establish their actual exposure. The status table appears to break after the second row.

6. I would have skimmed or skipped these sentences:

   > This audit reports the URL and file bugs upstream as security issues: [qubes-issues#11363][i11363] and [#11364][i11364] carry the tag `[sec:mid]`.

   > The audit covered all 5 repositories of the tools for R4.3 and all 576 files (`140,929` lines) of the `qubes-vmm-xen-windows-pvdrivers` submodules ([coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s7-windows-tools-pvdrivers-coverage.md)).

   > The findings were also reported to `security@qubes-os.org` and `security@xenproject.org` on 10 December 2026.

   > On 12 December 2026 the upstream status added [core-agent-windows#21][pr21], with omeg's request of 10 December.

   > Models used: finding and patches by models the records don't name, review by Gemini 4 Carbon, text by Claude Opus 5.5.

7. Yes. I'd want to see which fixes were tested on Windows and which conclusions rely on models. There is no collapsed “Testing and verification” section here. The visible “Fix and how it was tested” section answers most of that question, and I'd open the collapsed control-flow results to check the remaining claims.
