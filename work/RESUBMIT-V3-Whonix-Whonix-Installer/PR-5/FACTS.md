# FACTS for Whonix/Whonix-Installer#5 (rewritten branch, head 728f5a2, tree 0d03a08)

Kind: bug:low (not a security item; the cross-family kind check kept it bug: the file
has to be in the folder the installer is started from, which the same user controls).

## Symptom (who, when)
- The Windows installer runs as Administrator. When it is started from a folder that
  also holds a program called VBoxManage.exe or cmd.exe, typically Downloads, it runs
  that program with Administrator rights instead of the real one.
- VBoxManage.exe: only when VirtualBox is not installed yet at its default path.
  Then that program is used for `list vms` and `import`; VirtualBox is never
  installed, yet the wizard ends with "Installation of Whonix has been completed".
- cmd.exe: when VirtualBox is not installed yet, the installer runs that cmd.exe for
  the VC++ and VirtualBox installers; it then fails with "VirtualBox could not be
  installed."

## Cause
- EnsureExePath() falls back to FindDefaultExecutablePath() when the program is not at
  its default path; on Windows that search also looks in the current directory.
- The installer starts cmd.exe and msiexec by bare name; for a bare name CreateProcess
  looks in the calling program's own directory first.
- The 'where /r C:\' / 'which' fallback in EnsureExePath() never found anything (it
  reads the "Execute: ..." line that Execute() adds as first output line), but on
  Windows it scanned the whole drive.

## The change (two commits)
1. EnsureExePath(): no search on Windows; the search stays on other systems, where it
   only uses PATH. The dead where/which fallback is removed.
2. New System32Exe() next to Execute(): the four bare cmd.exe / msiexec calls start
   "%SystemRoot%\System32\<name>" instead.

## Limit (visible)
- On Windows, a VirtualBox or Whonix-Starter installed outside its default folder is no
  longer found; the installer then installs its own copy.

## Why this design
- The lookup is owned by EnsureExePath(), so the fix is there; one helper builds the
  System32 path for four fixed callers instead of parsing command lines in Execute().

## Verification (fold only)
- Windows 11 Enterprise Evaluation 10.0.26300 in a KVM guest with nested VT-x, UAC off
  (the installer is elevated either way). Installers built from master 44fea80 and
  from this branch with the repository's build.sh, with the payloads of the official
  Whonix LXQt Windows installer (sha512 checked; write the release number only as
  "the official Whonix LXQt release", the style checker reads its version as an IP address). Each run starts from the same
  snapshot without VirtualBox; the installer is started from Downloads in Explorer and
  the wizard is clicked through (Full Installation, keep the Hyper-V setting).
- master, VBoxManage.exe and cmd.exe stand-ins in Downloads: the Downloads VBoxManage.exe ran elevated for `list vms` and `import`; VirtualBox was not installed, and the wizard still said "Installation of Whonix has been completed". Decisive line: `planted C:\Users\user\Downloads\VBoxManage.exe ran as user=user elevated=yes cmdline=C:\Users\user\Downloads\VBoxManage.exe list vms`
- master, only cmd.exe stand-in: the Downloads cmd.exe ran elevated for vcredist.exe and vbox.exe; "Error : VirtualBox could not be installed." Decisive line: `planted C:\Users\user\Downloads\cmd.exe ran as user=user elevated=yes cmdline=cmd.exe /c ""C:\Users\user\AppData\Local\WhonixInstaller-base\vcredist.exe"" /install /quiet /norestart`
- this branch, both stand-ins: no stand-in ran; installer log shows `Execute: "C:\WINDOWS\System32\cmd.exe" /c ...vcredist.exe...` and `Execute: C:\Program Files\Oracle\VirtualBox\VBoxManage.exe list vms`; VirtualBox 7.2.6r172322, Whonix-Gateway-LXQt, Whonix-Workstation-LXQt and WhonixStarter.exe installed. Decisive lines: `no stand-in ran: no C:\Users\Public\l7b-planted-ran.txt`, `7.2.6r172322`, the two VM lines, `WhonixStarter.exe`
- normal use after the branch install: `VBoxManage startvm Whonix-Gateway-LXQt --type headless`: `VM "Whonix-Gateway-LXQt" has been successfully started.`, `VMState="running"`, `hwvirtex="on"`; console shows Linux 6.12.69 loading
- this branch, Hyper-V option "Improve VirtualBox Stability": completed with "Installation of Whonix has been completed" and the reboot hint (shown only after the Hyper-V script step succeeds); both VMs and Whonix-Starter installed, no stand-in present
- CI steps of the repository (test.sh, build-dummy.sh, ShellCheck) pass on each commit
  in debian:stable; a Linux build compiles.
- Not covered: UAC prompt on; a stand-in msiexec.exe (the msiexec call still installs
  Whonix-Starter); the Hyper-V re-enable script (same call as the disable one); Windows 10.
- Proof: PROOF_URL

## References
- Fixes #4 (the issue text is being corrected in a separate edit).

## Notes for the writer
- Visible text: what breaks (sentence 1 without code names), cause, the change, the one limit. No security
  grounds (bug item). No "This PR", no list of tests in visible text.
- Testing spoiler: three to five plain sentences, then plain folds with the decisive lines only:
  master (both stand-ins; cmd.exe only), this branch (both stand-ins), normal use (Gateway start), CI.
- Don't add Whonix's pull request template checklist (its "Legal agreements accepted" box is the account
  owner's statement, flagged separately).
- End with `Fixes #4`. The disclosure sentence is added after the prose round, not by the writer.
