# Council DOCS-ADV-02-2-A2-40, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md: openai/gpt-6.3-astra | 23 cuts applied, 0 not found | - | - | 50 s |
| reader 40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-40/round-1/cut-40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md` (23 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "In a Windows qube with the optional Qubes Windows Tools, a qube that may open URLs or files there can make it start programs instead." WITH "With the optional Qubes Windows Tools, a qube allowed to open URLs or files in a Windows qube can start programs there instead."
- REPLACE "Any standard Windows user in that qube can also get commands run as `SYSTEM`." WITH "Any standard user there can also run commands as `SYSTEM`."
- REPLACE "The Windows PV drivers that come with the tools have bugs that a compromised net qube or block backend can trigger." WITH "A compromised net qube or block backend can trigger bugs in the bundled Windows PV drivers."
- DELETE "This needs the optional Qubes Windows Tools."
- REPLACE "The default policy asks the user first, and the prompt shows neither the URL nor the file name. Calls to a disposable Windows qube need no confirmation under the default policy (`90-default.policy` lines 48 and 52)." WITH "The default policy asks for confirmation without showing the URL or file name, except for disposable Windows qubes, where no confirmation is required (`90-default.policy` lines 48 and 52)."
- REPLACE "The page is in this folder because the tools are opt-in, and because the PV-driver bugs were not tested in a running Windows qube." WITH "These findings fall outside the QSB bar because the tools are opt-in and the PV-driver bugs weren't tested in a running Windows qube."
- DELETE "All of them are still worth fixing: a user who installs the tools to work with Windows doesn't expect a URL or a file from another qube to start a program."
- DELETE "| Threat model | The URL and file bugs and two PV-driver bugs cross into the Windows qube, but the tools are opt-in. The `SYSTEM` escalation stays inside one qube. |"
- DELETE "| Workaround | `deny` or `ask` for `qubes.OpenURL` and `qubes.OpenInVM` to Windows qubes |"
- DELETE "Windows then starts a program inside the Windows qube."
- REPLACE "This was shown live on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0-1 in Windows 11." WITH "Live test: Qubes OS 4.3.2, Windows 11, stock Qubes Windows Tools 4.3.0-1."
- REPLACE "The pull request for `OpenInVM` drops that blocklist and uses an explicit editor instead, as the maintainer asked ([Upstream](#upstream))." WITH "At the maintainer's request, the `OpenInVM` pull request replaces the blocklist with an explicit editor ([Upstream](#upstream))."
- REPLACE "Any Windows user can get commands run as SYSTEM through the `qrexec-client-vm` pipe (`F1`)" WITH "Any Windows user can run commands as SYSTEM through the `qrexec-client-vm` pipe (`F1`)"
- REPLACE "Qubes Windows Tools (`qubes-windows-tools`) is an **opt-in** package for Windows HVM qubes and is not installed by default." WITH "Qubes Windows Tools (`qubes-windows-tools`) is an **opt-in** package for Windows HVM qubes."
- REPLACE "Until patched packages of the tools are installed inside Windows qubes, treat every Windows qube as a single trust level: don't rely on the separation between Windows standard users and Administrator inside the same qube." WITH "Until you install the patched tools in each Windows qube, don't rely on separation between standard users and Administrator within that qube."
- REPLACE "They include regression checks for Microsoft Account domains of more than 15 characters and for extensionless `README` files, from a hostile review." WITH "They include regression checks for Microsoft Account domains longer than 15 characters and extensionless `README` files."
- REPLACE "Wine runs as a single user and stubs `AssocIsDangerous()`, and those tests ran no live Windows HVM and no WDK build of the PV drivers." WITH "Wine runs as one user and stubs `AssocIsDangerous()`. These tests used neither a live Windows HVM nor a WDK build of the PV drivers."
- DELETE "The single-step cases gave `PC_CONTROLLED = 0` in isolation."
- REPLACE "What the check found, the proof files and the command to re-run it" WITH "Results, proof files and reproduction command"
- DELETE "Several of them are memory-safety fixes: the NUL termination of `F4`/`F7`, the keycode bounds of `F5`, the message-size checks of `F6`, the full-buffer pipe reads of `F9`, the unpulled upstream out-of-bounds write, Ring-0 use-after-free and overrun fixes of `PV-F7`, and the `xenvif` bounds of `PV-F8`."
- DELETE "The two chains are modeled separately."
- REPLACE "To re-run it from a clone of this repository:" WITH "From a clone of this repository:"
- REPLACE "On 18 December 2026 the page was corrected: it said that no live Windows qube was tested, but the submitted fixes were later run live on Qubes OS 4.3.2 in Windows 11, as their pull requests report. The PV-driver fixes still were not." WITH "18 December 2026: This page incorrectly said no live Windows qube was tested. The pull requests report live tests on Qubes OS 4.3.2 with Windows 11, excluding the PV-driver fixes."

### Reader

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
