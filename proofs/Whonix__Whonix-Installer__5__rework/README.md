# Whonix/Whonix-Installer#5: end-to-end test of the reworked branch on Windows 11

With `master`, a `VBoxManage.exe` or `cmd.exe` saved in Downloads runs with Administrator rights when the installer is
started from there. With the reworked branch, neither runs and Whonix installs and starts normally.

Tested tree: `0d03a08e0d9037908a6623dad8fa44507b79d72a`. Branch head: `728f5a24d50eacd0630aa63c937dc5a5d55ec222`.
Base: `master` at `44fea807192570900bbb8ceccac0596f7cdd807f`. The earlier test of the previous PR head is in
[../Whonix__Whonix-Installer__5/README.md](../Whonix__Whonix-Installer__5/README.md).

## Setup

- Windows 11 Enterprise Evaluation 10.0.26300 in a KVM guest with nested VT-x, admin account `user` logged on, UAC off
  (`EnableLUA=0`), so the installer runs elevated without a prompt. VBS is off. The KSM state of the host was not
  checked. No timing or memory claim depends on it.
- Both installers are built with `build.sh` from the repository, with Lazarus 3.0 and FPC 3.2.2 (`scripts/wbuild.sh`).
  They carry the payloads of the official Whonix LXQt Windows installer named in `logs/sha512.check`, whose sha512
  matched the published sum. The hashes are in `logs/sha512.check`, `logs/payload.sha256` and `logs/installers.sha256`.
- The stand-in program (`scripts/planted.c`, built with mingw) only appends who ran it, whether its token is elevated
  and its command line to a marker file in `C:\Users\Public`. Copies named `VBoxManage.exe` and `cmd.exe`
  are put next to the installer in Downloads.
- Every run starts from the same VM snapshot (no VirtualBox, no Whonix-Starter). Downloads is opened in Explorer with the
  installer selected, the row is clicked and Enter pressed, so the installer starts from Downloads as after a download.
  The wizard is then clicked through on the VM's screen (QMP input events, logged in `shots/events-*.jsonl`): accept
  the licence, Full Installation, Hyper-V setting, Execute, show details.
- The marker times in the result logs come from the guest clock, which restarts from the snapshot's time in each run;
  the `===` header line of each log has the real UTC time.

## Results

| run | result |
|---|---|
| `master`, `VBoxManage.exe` and `cmd.exe` in Downloads | the Downloads `VBoxManage.exe` runs elevated for `list vms` and `import`; VirtualBox is not installed, the wizard still says "Installation of Whonix has been completed" (`logs/result-base-both.txt`, `shots/base-both-w08.png`, `shots/base-both-w09.png`) |
| `master`, only `cmd.exe` in Downloads | the Downloads `cmd.exe` runs elevated for `vcredist.exe` and `vbox.exe`; "Error : VirtualBox could not be installed." (`logs/result-base-cmd.txt`, `shots/base-cmd-w09.png`) |
| branch, `VBoxManage.exe` and `cmd.exe` in Downloads | no stand-in runs. The log shows `"C:\WINDOWS\System32\cmd.exe"` for VC++ and VirtualBox and `C:\Program Files\Oracle\VirtualBox\VBoxManage.exe` for `list vms` and `import`; VirtualBox 7.2.6, both Whonix VMs and Whonix-Starter installed (`logs/result-pr5-both-final.txt`, `shots/pr5-both-w08.png`, `shots/pr5-both-w09.png`, `shots/pr5-both-final.png`) |
| branch, normal use after that install | `VBoxManage startvm Whonix-Gateway-LXQt --type headless` starts the gateway under VT-x (`VMState="running"`, `hwvirtex="on"`); its console shows Linux 6.12.69 loading (`logs/pr5-gateway-start.txt`, `shots/pr5-gateway-screen.png`) |
| branch, no stand-ins, Hyper-V option "Improve VirtualBox Stability" | installs VirtualBox, both VMs and Whonix-Starter, runs the Hyper-V script step and ends with "Installation of Whonix has been completed" and the reboot hint, which is shown only after that step succeeds (`logs/result-pr5-none-final.txt`, `shots/pr5-none-final.png`) |

The reverted case is `master`. Reverting both commits gives the tree of `master`.

Marker lines from the `master` runs:

```text
planted C:\Users\user\Downloads\VBoxManage.exe ran as user=user elevated=yes cmdline=C:\Users\user\Downloads\VBoxManage.exe list vms
planted C:\Users\user\Downloads\VBoxManage.exe ran as user=user elevated=yes cmdline=C:\Users\user\Downloads\VBoxManage.exe import "C:\Users\user\AppData\Local\WhonixInstaller-base\whonix.ova" --vsys 0 --eula accept --vsys 1 --eula accept
planted C:\Users\user\Downloads\cmd.exe ran as user=user elevated=yes cmdline=cmd.exe /c ""C:\Users\user\AppData\Local\WhonixInstaller-base\vcredist.exe"" /install /quiet /norestart
planted C:\Users\user\Downloads\cmd.exe ran as user=user elevated=yes cmdline=cmd.exe /c ""C:\Users\user\AppData\Local\WhonixInstaller-base\vbox.exe"" --silent --ignore-reboot
```

Branch run with both stand-ins, after the install finished:

```text
no stand-in ran: no C:\Users\Public\l7b-planted-ran.txt
7.2.6r172322
"Whonix-Gateway-LXQt" {1e2033b8-053a-4bbd-91fe-dd1f14eb8776}
"Whonix-Workstation-LXQt" {27fc7ffa-66ab-4d10-a0ad-971e1638be8c}
WhonixStarter.exe
```

Each of the two commits passes the CI steps of the repository in a `debian:stable` container with the packages the
workflow installs. A Linux build of both commits compiles with the same compiler messages as `master`.

## Not covered

- UAC on, with its consent prompt. The installer asks for Administrator rights either way.
- A stand-in `msiexec.exe`. On the branch, the `msiexec.exe` call installs Whonix-Starter.
- The Hyper-V re-enable option. It uses the same call as the disable option.
- Windows 10.

Written with AI assistance: an AI agent built both installers, ran the Windows 11 tests and wrote this page, and no person repeated the runs.

<!-- models: Whonix/Whonix-Installer#5 -->
## Models used for each step of Whonix/Whonix-Installer#5

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB: audit session 'Carbon audit Kicksecure+Whonix remaining repos' ses_d97d750e3ffeJMrD6uHXSsFVVX, inherited from issue #4) |
| verification | Claude Opus 5.5 (this lane: installers built from master and tree 0d03a08, Windows 11 runs stock/branch/Gateway/Hyper-V on the lab host, 16 Dec); earlier proof of the old head 0c6ed98 by Claude Opus 5.5 (lane L7b) |
| code | Claude Opus 5.5 (this lane RESUBMIT-V3-Whonix-Whonix-Installer, transcript /srv/lanes/RESUBMIT-V3-Whonix-Whonix-Installer/out.jsonl: 228 assistant messages, all anthropic/claude-opus-5-5, no refusal fallback); every changed line rewritten. Replaces commit 0c6ed98, 13 of whose 18 added lines came from Claude Opus 5.5 and which was committed in a Gemini 4 Neon session (attribution.json) |
| review | GPT 6.3 Astra: council round 1 plan, round 2 patch, round 3 shape (ship, tree 0d03a08e), GPT 6.3 Astra: body council round 1 (cut and reader), earlier: Claude Opus 5.5 (judge JQ20-L7b, edit of the old body, 12 Dec), GPT 6.3 Astra: hold-fix plan round 1 (item RESUBMIT-V3-Whonix-Whonix-Installer-PR-5-holdfix) and body council round 2 (cut and reader), 16 Dec |
| text | Claude Opus 5.5 in prose_writer.py's clean session (writer.log model=claude-opus-5-5); cuts by GPT 6.3 Astra (body rounds 1 and 2); fold layout, one verbatim log line, the 'usually' wording, two deletions after the cut and the disclosure sentence by Claude Opus 5.5 (this lane); earlier body texts by Gemini 4 Neon and Claude Opus 5.5 (attribution.json); hold fix (two fold lines removed, first-sentence word order after the round 2 cut) by Claude Opus 5.5 (this lane) |
| kind judgement | [bug:low] kept: SEC-KIND-XFAM cross-family check (Claude Opus 5.5, 14 Dec) said stays bug until a cross-user path exists; this lane found no new impact |
<!-- /models: Whonix/Whonix-Installer#5 -->
