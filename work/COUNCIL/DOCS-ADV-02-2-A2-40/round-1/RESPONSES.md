# Page 40, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted: REPLACE "In a Windows qube with the optional Qubes Windows Tools, a qube that may open URLs or files there can make it start programs instead.".
1. Accepted with a change: REPLACE "Any standard Windows user in that qube can also get commands run as `SYSTEM`.", applied as "Any standard Windows user there can also get commands run as `SYSTEM`.". "Windows user" and "get commands run" stay, for the reason under cut 12.
2. Accepted: REPLACE "The Windows PV drivers that come with the tools have bugs that a compromised net qube or block backend can trigger.".
3. Accepted: DELETE "This needs the optional Qubes Windows Tools.".
4. Accepted: REPLACE "The default policy asks the user first, and the prompt shows neither the URL nor the file name. Calls to a disposable Windows qube need n...".
5. Accepted: REPLACE "The page is in this folder because the tools are opt-in, and because the PV-driver bugs were not tested in a running Windows qube.".
6. Rejected: DELETE "All of them are still worth fixing: a user who installs the tools to work with Windows doesn't expect a URL or a file from another qube t...". The brief asks each page to say why it is still worth fixing.
7. Rejected: DELETE "| Threat model | The URL and file bugs and two PV-driver bugs cross into the Windows qube, but the tools are opt-in. The `SYSTEM` escalat...". Every page of this folder has a Threat model row, so readers can compare pages at a glance.
8. Rejected: DELETE "| Workaround | `deny` or `ask` for `qubes.OpenURL` and `qubes.OpenInVM` to Windows qubes |". Every page of this folder ends its status table with a Workaround row.
9. Accepted: DELETE "Windows then starts a program inside the Windows qube.".
10. Rejected: REPLACE "This was shown live on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0-1 in Windows 11.". The cut leaves a label instead of a sentence.
11. Accepted: REPLACE "The pull request for `OpenInVM` drops that blocklist and uses an explicit editor instead, as the maintainer asked ([Upstream](#upstream)).".
12. Rejected: REPLACE "Any Windows user can get commands run as SYSTEM through the `qrexec-client-vm` pipe (`F1`)". "get commands run" is exact: the user asks the agent for a handler that runs as `SYSTEM`.
13. Accepted: REPLACE "Qubes Windows Tools (`qubes-windows-tools`) is an **opt-in** package for Windows HVM qubes and is not installed by default.".
14. Accepted: REPLACE "Until patched packages of the tools are installed inside Windows qubes, treat every Windows qube as a single trust level: don't rely on t...".
15. Accepted: REPLACE "They include regression checks for Microsoft Account domains of more than 15 characters and for extensionless `README` files, from a host...".
16. Accepted: REPLACE "Wine runs as a single user and stubs `AssocIsDangerous()`, and those tests ran no live Windows HVM and no WDK build of the PV drivers.".
17. Accepted: DELETE "The single-step cases gave `PC_CONTROLLED = 0` in isolation.".
18. Accepted: REPLACE "What the check found, the proof files and the command to re-run it".
19. Accepted: DELETE "Several of them are memory-safety fixes: the NUL termination of `F4`/`F7`, the keycode bounds of `F5`, the message-size checks of `F6`, t...".
20. Accepted: DELETE "The two chains are modeled separately.".
21. Rejected: REPLACE "To re-run it from a clone of this repository:". Pages 28, 30 and 34 to 39 use "To re-run it from a clone of this repository:" before this kind of command.
22. Rejected: REPLACE "On 18 December 2026 the page was corrected: it said that no live Windows qube was tested, but the submitted fixes were later run live on ...". The cut turns the correction into a dated label; the full sentences read more easily.

## Reader

The reader restated the lead. Answer 5: (a) The `ask` workaround: the default policy already asks for named Windows qubes, and the prompt hides the URL and file name. The Workaround section now recommends `deny`, and says that `ask` helps only if the user refuses every request they didn't start. (b) Which fix passed the live tests: the pull requests' fixes, per their bodies (snapshot of 17 December 2026). For `OpenInVM` that is the explicit-editor version, with which `vm-file-editor.exe` opened the batch file in Notepad; for `OpenURL`, the build rejected local paths and `file:///` URLs and still opened `https` URLs. The section now says so. (c) The chains: they are closed in the check's models, not in a running Windows qube; the control-flow summary now says so.

## Other changes after this round

The three changes under answer 5. Round 2 reviews the result.
