# Council DOCS-ADV-02-2-A2-40, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md: openai/gpt-6.3-astra | 17 cuts applied, 0 not found | - | - | 40 s |
| reader 40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-40/round-2/cut-40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md` (17 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Any standard Windows user there can also get commands run as `SYSTEM`." WITH "Any standard Windows user there can run commands as `SYSTEM`."
- REPLACE "The attacker is a compromised qube that qrexec policy allows to call `qubes.OpenURL` or `qubes.OpenInVM` on a Windows qube, and it crosses into that Windows qube." WITH "A compromised qube can cross into a Windows qube if qrexec policy allows it to call `qubes.OpenURL` or `qubes.OpenInVM` there."
- REPLACE "The default policy asks for confirmation without showing the URL or file name, except for disposable Windows qubes, where no confirmation is required" WITH "By default, disposable Windows qubes require no confirmation. For other Windows qubes, the prompt shows neither the URL nor the file name"
- DELETE "All of them are still worth fixing: a user who installs the tools to work with Windows doesn't expect a URL or a file from another qube to start a program."
- DELETE "| Threat model | The URL and file bugs and two PV-driver bugs cross into the Windows qube, but the tools are opt-in. The `SYSTEM` escalation stays inside one qube. |"
- DELETE "| Workaround | `deny` or `ask` for `qubes.OpenURL` and `qubes.OpenInVM` to Windows qubes |"
- REPLACE "This was shown live on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0-1 in Windows 11." WITH "The live test used stock Qubes Windows Tools 4.3.0-1 on Windows 11 and Qubes OS 4.3.2."
- REPLACE "Any Windows user can get commands run as SYSTEM through the `qrexec-client-vm` pipe (`F1`)" WITH "Any Windows user can run commands as SYSTEM through the `qrexec-client-vm` pipe (`F1`)"
- REPLACE "The Windows PV drivers trust their backends too far" WITH "Windows PV drivers trust backend input"
- REPLACE "A hostile review verified these in `qubes-vmm-xen-windows-pvdrivers` `e81f45fda982`, together with the `xenvbd` part of `PV-F2`." WITH "The review verified these and the `xenvbd` part of `PV-F2` in `qubes-vmm-xen-windows-pvdrivers` `e81f45fda982`."
- REPLACE "The submitted fixes were later run live on Qubes OS 4.3.2 in a Windows 11 qube with Qubes Windows Tools 4.3.0, as each pull request reports:" WITH "The pull requests report live tests on Qubes OS 4.3.2 in a Windows 11 qube with Qubes Windows Tools 4.3.0:"
- REPLACE "A separate check asked whether these bugs give control of an instruction pointer across a qube boundary. Two multi-step chains did before the fixes (Class D):" WITH "Before the fixes, two modeled chains gave control of an instruction pointer across a qube boundary (Class D):"
- DELETE "No live Windows qube was run for this check."
- DELETE ", with no Windows VM booted"
- DELETE ", which on Windows starts a new process inside that opt-in Windows qube"
- REPLACE "To re-run it from a clone of this repository:" WITH "From a repository clone:"
- REPLACE "On 18 December 2026 the page was corrected: it said that no live Windows qube was tested, but the submitted fixes were later run live on Qubes OS 4.3.2 in Windows 11, as their pull requests report. The PV-driver fixes still were not." WITH "Correction, 18 December 2026: This page previously said no live Windows qube was tested. The pull requests report subsequent Windows 11 tests on Qubes OS 4.3.2, excluding the PV-driver fixes."

### Reader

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
