# Council DOCS-ADV-02-2-A2-40, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md: openai/gpt-6.3-astra | 19 cuts applied, 0 not found | - | - | 49 s |
| reader 40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-40/round-3/cut-40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md` (19 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Any standard Windows user there can also get commands run as `SYSTEM`." WITH "Any standard Windows user there can run commands as `SYSTEM`."
- REPLACE "On Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11, requests naming `calc.exe` and `cmd.exe` started Calculator and a command prompt, and a `payload.bat` sent with `qvm-open-in-vm` started Calculator." WITH "Live Windows 11 tests confirmed that both services could start programs."
- DELETE "All of them are still worth fixing: a user who installs the tools to work with Windows doesn't expect a URL or a file from another qube to start a program."
- DELETE "| Threat model | The URL and file bugs and two PV-driver bugs cross into the Windows qube, but the tools are opt-in. The `SYSTEM` escalation stays inside one qube. |"
- REPLACE "Issues and pull requests open, three of them approved by the maintainer. The PV-driver issue closed while the fixes go upstream." WITH "Issues and pull requests open; three pull requests approved. PV-driver issue closed pending upstream fixes."
- REPLACE "The live test used stock Qubes Windows Tools 4.3.0-1 on Windows 11 and Qubes OS 4.3.2." WITH "Live test: stock Qubes Windows Tools 4.3.0-1, Windows 11, Qubes OS 4.3.2."
- REPLACE "With the pull request's build of `open-url.exe`, local paths and `file:///` URLs were rejected, and `https` URLs still opened Edge" WITH "The patched `open-url.exe` rejected local paths and `file:///` URLs but still opened `https` URLs in Edge"
- REPLACE "With the pull request's fix, `vm-file-editor.exe` opened it in Notepad" WITH "The patched `vm-file-editor.exe` opened it in Notepad"
- REPLACE "The fix impersonates the named-pipe client (`ImpersonateLoggedOnUser` with `GetUserNameW`, and `LookupAccountSidW` with `MAX_PATH`, which supports Microsoft Accounts, compared with the case-insensitive `_wcsicmp`). It runs post-processing under the caller's own token." WITH "The fix impersonates the pipe client and runs post-processing under the caller's token. It supports Microsoft Accounts and compares usernames without regard to case."
- REPLACE "**However, `pvdrivers-xenbus.patch` alone does NOT finish `PV-F2`: Qubes's pinned `xenvbd` (`db1af4de`) must also pull upstream commits `4c4192bc` and `21196dd5`**" WITH "**`PV-F2` also requires upstream commits `4c4192bc` and `21196dd5` in Qubes's pinned `xenvbd` (`db1af4de`)**"
- REPLACE "The first command checks its package in dom0, which provides the installer, not whether the tools are installed inside a Windows qube." WITH "The first command checks for the installer package in dom0, not the tools inside Windows."
- REPLACE "The second evaluates `qubes.OpenURL` for a qube named `windows-vm`, so repeat it with the name of your Windows qube and with `qubes.OpenInVM`." WITH "Replace `windows-vm` with your Windows qube's name and repeat the `qubes.OpenURL` check for `qubes.OpenInVM`."
- REPLACE "Until you install the patched tools in each Windows qube, don't rely on separation between standard users and Administrator within that qube." WITH "Until you install the patched tools, don't rely on separation between standard users and Administrator in the same Windows qube."
- REPLACE "They include regression checks for Microsoft Account domains longer than 15 characters and extensionless `README` files." WITH "These cover Microsoft Account domains over 15 characters and extensionless `README` files."
- DELETE ", and it is not merged yet"
- REPLACE "In the check's models, both are closed after the fixes (`PC_CONTROLLED = 0`), but no Windows qube ran them." WITH "Both models returned `PC_CONTROLLED = 0` after the fixes. Neither ran in a Windows qube."
- REPLACE "The cases with `PC_CONTROLLED = 0` in single-step isolation are" WITH "Single-step tests returned `PC_CONTROLLED = 0` for"
- REPLACE "To re-run it from a clone of this repository:" WITH "To rerun from a repository clone:"
- REPLACE "Correction, 18 December 2026: This page previously said no live Windows qube was tested." WITH "18 December 2026: This page previously said no live Windows qube was tested."

### Reader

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
