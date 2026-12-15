Target: https://github.com/Whonix/Whonix-Installer/issues/4 (no comments; checked 14 Dec 2026)
Current visible words: 400, including a "Correction (12 Dec)" paragraph. Proposed: see the count in GAP-REPORT.md.
What changes: the correction paragraph shrinks to one sentence. The claim bar wants refuted claims retracted visibly, and D3.8 wants no editing diary, so the retraction stays as one short line. The two extra problems (unquoted paths, swallowed write errors) are left to #5, which fixes them. The live log lines stay, because they are the proof.

--- TITLE ---
Elevated installer runs VBoxManage.exe or cmd.exe from the folder it is started in [bug:low]

--- BODY ---
The Windows installer runs as Administrator and can run a `VBoxManage.exe` or `cmd.exe` that sits in the folder it is started from, usually Downloads, with those rights. Anything that can save a file with one of those names into Downloads, for example a second file saved by the browser, gets it run elevated when the user installs Whonix. A standard user can't write into another user's Downloads, so this isn't a cross-user privilege escalation on a default system.

Two code paths do it. `EnsureExePath` (`src/whonixutils.pas`) calls Lazarus `FindDefaultExecutablePath()` when VirtualBox isn't installed yet, and on Windows that also looks in the current directory. Started from Downloads, the installer runs `Downloads\VBoxManage.exe` instead of installing VirtualBox, and the wizard still reports success. The installer also starts `cmd.exe` and `msiexec` by bare name, so `CreateProcess` looks in the installer's own folder first.

To reproduce on Windows 11 without VirtualBox: put a stand-in `VBoxManage.exe` or `cmd.exe` (any program that logs its command line) next to the installer in Downloads, start the installer from there and choose Full Installation. With `master` the stand-ins logged:

```text
planted C:\Users\user\Downloads\VBoxManage.exe ran as user=user elevated=yes cmdline=C:\Users\user\Downloads\VBoxManage.exe list vms
planted C:\Users\user\Downloads\cmd.exe ran as user=user elevated=yes cmdline=cmd.exe /c ""C:\Users\user\AppData\Local\WhonixInstaller-base\vcredist.exe"" /install /quiet /norestart
```

An earlier version of this issue said a `VBoxManage.exe` anywhere under `C:\` would run. A live test showed it doesn't, so only the current-folder case remains. #5 fixes this with fixed VirtualBox and System32 paths. Test record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9ba29f701c28bb17036287cf097173d31aa28f1f/proofs/Whonix__Whonix-Installer__5/README.md

Written with AI assistance.
