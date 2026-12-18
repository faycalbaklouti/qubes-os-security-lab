1. This advisory describes security problems in the optional Qubes Windows Tools and their bundled Windows PV drivers. It explains which problems were demonstrated in a Windows qube, what users can do now, and which fixes are still awaiting upstream approval or integration.

2. A compromised qube allowed to send URLs or files to a Windows qube can start programs there. A standard Windows user can also run commands as `SYSTEM`. Two driver bugs could let a compromised network or block backend crash the Windows qube or retain access to its memory. The driver bugs weren't tested in a running Windows qube.

3. The proposed fixes restrict URL schemes, open received files in an explicit editor, run post-processing under the caller's Windows identity, and add driver checks for invalid input and failed memory grant revocation. The repository's file-handling patch still uses an extension blocklist, unlike the upstream proposal.

4. An explicit editor avoids letting Windows choose an executable handler for an untrusted file. Using the caller's identity prevents a client from choosing its own privileges. The driver fixes check backend input and prevent memory from being released while a backend still has access.

5. I'd check whether the dom0 commands actually establish that the tools are installed in the target Windows qube and whether both RPC services are allowed. I'd also ask which file-handling implementation users should install, whether the two additional `xenvbd` commits are included, and whether the wording about the combined `SYSTEM` escalation makes clear that the full chain was only modeled.

6. I would have skimmed these sentences:

   > The fix impersonates the named-pipe client (`ImpersonateLoggedOnUser` with `GetUserNameW`, and `LookupAccountSidW` with `MAX_PATH`, which supports Microsoft Accounts, compared with the case-insensitive `_wcsicmp`).

   > `PV-F2` is HIGH for users of the tools, in the class of XSA-396 and XSA-424.

   > The audit covered all 5 repositories of the tools for R4.3 and all 576 files (`140,929` lines) of the `qubes-vmm-xen-windows-pvdrivers` submodules ([coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s7-windows-tools-pvdrivers-coverage.md)).

   > On 12 December 2026 the upstream status added [core-agent-windows#21][pr21], with omeg's request of 10 December.

7. Yes, although the rendered page has an expanded “Fix and how it was tested” section rather than a “Testing and verification” fold. I'd read it to distinguish the live Windows results from the Wine tests, sanitizer harnesses and modeled chains. That distinction matters for deciding how confidently to describe each finding.
