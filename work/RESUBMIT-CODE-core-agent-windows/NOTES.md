# Lane notes: RESUBMIT-CODE-core-agent-windows

host: the brief says aws2, but this session runs on aws4 (hostname <lab-host>; `ssh aws4` is 127.0.0.1 with the same boot_id; aws2 is qubes-lab-aws2, boot_id e8ad5338). Checked 2026-12-14T21:57:48Z. Lane host for this lane = aws4 (32 vCPU, /dev/kvm), boot_id f5499e3c-8777-430a-b19c-e05bdad32330, model claude-fable-5-2 (PI_MODEL)

skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, qubes-submission-council c4bf7894, clear-human-communication ce0062ea 2026-12-14T21:40:50Z
guide read: qubes-core-agent-windows (references/repos/qubes-core-agent-windows.md, families/windows.md) 2026-12-14T21:40:50Z
rules read: PROOF-RULES, REVIEW-RULES, JUDGE-QUEUE/README.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md 2026-12-14T21:40:50Z
lab host: aws (<lab-host>, boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725); perf3bm dom0 boot_id 3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d

## Session 3 (resumed 2026-12-15T09:33:18Z, long-lived session)

state found: attempts 1 and 2 only read (no qube, build, lock or queue item was started; attempt 1 ended on provider errors after reading the installer sources, attempt 2 on 21 provider errors). Lab-host lane dir held two empty folders.
host: this session runs on aws4 again (hostname <lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330); perf3bm was rebooted by another lane since (boot_id now 7824a2b8-eb42-41a8-83e8-a7c58072aefd), all its qubes halted, /root/e2e/LOCK free at 2026-12-15T09:33:18Z.
skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, qubes-submission-council c4bf7894, clear-human-communication ce0062ea 2026-12-15T09:33:18Z
guide read: qubes-core-agent-windows (references/repos/qubes-core-agent-windows.md, families/windows.md) 2026-12-15T09:33:18Z

### State of the two PRs (read from the lab-host snapshot taken 2026-12-15T07:54:12Z; files identical to the 14 Dec 21:41 copy)

- PR 20 (open-url): head 5c563688, one commit on main 02d51a1, +72 -10 in open-url.c. omeg: CHANGES_REQUESTED 10 Dec 17:53 (one suggestion, `DWORD err = win_perror("ShellExecute failed");`), applied, APPROVED 10 Dec 18:49. Nobody asked for anything since. Commit message carries `Co-authored-by: sisyphus-dev-ai`. Attribution record (RESUBMIT-ATTRIB): patch and text by Gemini 4 Carbon, verification by Claude Opus 5.5.
- PR 21 (vm-file-editor): head c37142d9, two commits on main 02d51a1 (3705af1 temp path separator, with the Co-authored-by trailer; c37142d explicit editor), +110 -26. omeg 10 Dec 18:30: no extension blocklist, no ShellExecute, explicit editor (Notepad default, configurable). omeg 14 Dec 17:14: new design, six points (approved handler associations in the Qubes registry config; list initialised at QWT setup or on the first run from the OS handlers, dangerous ones blocked there; immutable until a QWT update or the user changes it; no approved handler means the default text editor; CreateProcess only; handle a handler that spawns children and exits). No reply from us to that comment yet; the earlier judge noted the revision is owed.
- main is still 02d51a15 (fetched 2026-12-15T09:4xZ); windows-utils 4bc6beb; installer 90dcb22.

### Duplicate check (2026-12-15T09:40Z)

- JUDGE-QUEUE: only SEC-KIND-SWEEP (held, superseded) and SEC-KIND-XFAM (done: title and grounds paragraph, 14 Dec 21:05) items name PRs 20/21; EXP-U12-ver-11364-correction is done (issue body). No item of this lane, no revision queued by anyone.
- /srv/lanes/*/prompt.md: this lane is the only one whose brief names these PRs or vm-file-editor/open-url.
- tracker docs/submissions.md rows 42, 43 (the two PRs) and 39, 40 (issues 11363, 11364): nothing else.
- So: no duplicate; this lane owns both revisions.

### Facts found in the code (for the plans)

- Qubes registry config = HKLM\Software\Invisible Things Lab\Qubes Tools (+ \<module>), read by Cfg* in qubes-windows-utils (config.c). HKLM only. Helpers: CfgReadString, CfgReadMultiString (added by omeg 2024-12-18 for the agent's Autostart list, REG_MULTI_SZ), CfgReadDword, CfgWriteDword, CfgEnsureKeyExists ("will fail for non-administrators"). No string or multi-string write helper.
- The installer writes its registry values with WiX RegistryValue elements (CoreComponents.wxs) and runs three deferred custom actions as SYSTEM (install-helper, prepare-private-img.ps1, autologon.exe).
- qubes.OpenInVM = vm-file-editor.exe, started by qrexec-agent with the logged-on user's token (exec.c GetLoggedOnUserToken). qvm-create-windows-qube sets EnableLUA=false in every answer file, so there the user's token can write HKLM; with UAC on it can't.
- No job objects anywhere in the QWT sources today.
- First version of PR 21 (the blocklist omeg mentions): lab host /srv/qubes-lab/patches/qwt-win64-upstream/02-...-vm-file-editor-no-programs.diff: an extension list, non-alphanumeric extension characters, AssocIsDangerous(), shlwapi.lib added to the project.
- Linux side: qubes.OpenURL reads one line and opens only http://, https://, ftp://; qvm-open-in-vm sends the URL line and closes its side, so EOF arrives right after the line.

### Build and test recipe to reuse

- EWDK build VM image: lab host EXP-U33-F01-FABLE/buildvm/build-c.qcow2 (Windows 11 26300, OpenSSH, key win-build.key, EWDK ISO L7-e2e-windows/builddeps/ewdk.iso, qubes-builderv2 local build script). I use a qcow2 overlay in my own lane dir, never the image itself.
- Test qubes: perf3bm, clone of e2e-u33f-win-snap (Windows 11 + stock QWT 4.3.0-1) as e2e-rcaw-win, caller e2e-rcaw-mgmt from fedora-44-xfce, policy file 30-e2e-rcaw.policy, all under flock /root/e2e/LOCK; commands in Windows with qvm-run -u SYSTEM -p.

## Session 4 (resumed 2026-12-15T10:17:09Z, long-lived session)

model: claude-opus-5-5 (PI_MODEL; writer gate fell back from fable-5-2 at 2026-12-15T10:12:41Z, family.note). Per AGENTS.md (15 Dec amendment) Opus 5.5 writes patches and prose while Fable 5.2 is constrained; I name Opus 5.5 as author in council.py --author and in every Models used line.
host: aws4 again (<lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330)
state found: build VM e2e-rcaw-winbuild running on the lab host (aws, boot_id 4dbd51d9), started 09:55:20Z, ssh 127.0.0.1:22449 answers (win-build, 10.0.26300); perf3bm (boot_id 7824a2b8) qubes e2e-rcaw-win (StandaloneVM, 4 GB) and e2e-rcaw-mgmt (fedora-44-xfce) running, policy 30-e2e-rcaw.policy in place, /root/e2e/LOCK free. PR folders on aws empty.
skills loaded: qubes-code-quality 6ac69916, qubes-description-quality ae0075f4, qubes-submission-council b4ea7ae2, clear-human-communication dcd589f9 2026-12-15T10:17:09Z
guide read: qubes-core-agent-windows (references/repos/qubes-core-agent-windows.md, families/windows.md) 2026-12-15T10:17:09Z

### Council round 1 (plan), 15 Dec
- PR 20: blocking (Carbon 4, Neon 2, GPT 5; Fable failed). Answered in /srv/lanes/council/RESUBMIT-CODE-core-agent-windows-20/round-1/RESPONSES.md. Code reworked to keep the approved refusals; +20 -1 -> +32 -6.
- PR 21: blocking (GPT 6, Neon 6, Fable slot ran as Opus 2). Answered in .../RESUBMIT-CODE-core-agent-windows-21/round-1/RESPONSES.md. Rewritten into three commits; program blocklist, Handlers.new + rename, program+args with %1, bounded job wait.
- duplication counts (C3.7): PR 20 "_strnicmp" 0 on base, 3 on head (one condition); PR 21 "_wcsicmp(" 0 on base, 2 on head (two lists, two loops); "BuildCommandLine(" used for both the approved handler and the text editor (one builder).

## Session 5 (resumed 2026-12-15T12:06:24Z, long-lived session)

model: claude-opus-5-5 (PI_MODEL; writer gate: Fable 5.2 constrained, Fable 5.1 answered 503 for the last 20 turns of attempt 4, family.note 12:01:30Z). All code in work/rw20 and work/rw21 was written by Claude Opus 5.5 (attempt 4 transcript: every edit and write call on those trees came from claude-opus-5-5).
host: aws4 again (<lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330)
state found: build VM e2e-rcaw-winbuild still running on the lab host (pid 1293015, up 2h08m); perf3bm qubes e2e-rcaw-win and e2e-rcaw-mgmt running, /root/e2e/LOCK free; PR 20 stock arm complete (19 requests), patched arm stopped after request 13 when attempt 4 died; PR 21 arms not run yet; lab-host PR folders still empty.
skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, qubes-submission-council c4bf7894, clear-human-communication ce0062ea 2026-12-15T12:06:24Z
guide read: qubes-core-agent-windows (references/repos/qubes-core-agent-windows.md, families/windows.md) 2026-12-15T12:06:24Z

### Round 2 answered, final trees, shape check (2026-12-15T14:27:41Z)
- PR 20: commit `ff064ef2`, tree `8e31a0db`, +33 -6 (round 2 was +32 -6; one more comment line). PR 21: commits `ecc1f18`, `510fc4d`, `176d2e2`, tree `ce0bf489`, +283 -23 (round 2 was +235 -24; the growth is the round-2 fixes in their owners, listed in round-2/RESPONSES.md).
- style-check --kind shape: PR 20 0 failures, 1 WARN size (39 changed lines): the fix needs the first-line extraction, the two length refusals, the scheme allow-list and the character check in the one function that reads the request; omeg approved all of these refusals on the posted head (82 changed lines), and this is the smallest version that keeps them. PR 21 0 failures, 1 WARN size (302 changed lines): omeg asked for a new design with six points (approved handler list in the registry config built from the OS associations, dangerous handlers blocked when it is built, immutable list, text editor fallback, CreateProcess, waiting for children); every point needs code, and nothing in this repository or qubes-windows-utils does any part of it beyond the registry readers it uses.
- Duplication counts (C3.7), base -> head: PR 20 `_strnicmp(` 0 -> 2; PR 20 `QioReadUntilEof(` 1 -> 1; PR 21 `_wcsicmp(` 0 -> 2; PR 21 `_wcsnicmp(` 0 -> 1; PR 21 `AssocQueryString(` 0 -> 2; PR 21 `BuildCommandLine(` 0 -> 3; PR 21 `CreateProcess(` 0 -> 2; PR 21 `RegDeleteTree(` 0 -> 2. PR 20: the three `_strnicmp` calls are one condition (three schemes). PR 21: one `_wcsicmp` in `IsInList()` (the single loop for both lists) and one for the `.exe` check; one `_wcsnicmp` (the prefix match); two `AssocQueryString` (command and executable of the same verb); one `BuildCommandLine()` used for the handler and the text editor; two `RegDeleteTree` of the same staging key (stale before building, failed after), both in `ApproveSystemHandlers()`.
- Display lock on perf3bm: held from 13:38:20 by an xfce4-screensaver that another lane restarted under the lock (inherited fd 8); restarted it without the fd at 13:48 (SWAP.log note). My own gui-fix at 14:11 repeated the mistake (qubes-guid started under flock inherited the lock); restarted qubes-guid outside the lock at 14:14, lock free since. Lesson: never start a background process from a command run under flock.
- Windows qube GUI: after the forced restart at 13:26 the gui-agent's CaptureInitialize failed on every connection (no window in dom0), so PR 20's captures show dom0's empty desktop and the first PR 21 stock arm (13:56-14:10) is void; a clean restart at 14:20 fixed it (window at 14:21:52). PR 21 arms restarted at 14:23.
