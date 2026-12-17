# FACTS: Whonix/Whonix-Installer#4 (kind bug:low, kept; title kept)

- Title: "Elevated installer runs VBoxManage.exe or cmd.exe from the folder it is started in [bug:low]" (already states the symptom; keep).
- What the user sees: the Windows installer runs as Administrator. When it is started from a folder (usually Downloads) that also holds a file named VBoxManage.exe or cmd.exe, it runs that file with Administrator rights instead of the real program. With a VBoxManage.exe there and VirtualBox not installed yet, it runs that file (`list vms`, then `import`), never installs VirtualBox, and the wizard still says "Installation of Whonix has been completed".
- Who hits it and when: a user who starts the installer from Downloads when something else saved a file with one of those names there (for example a second file saved by the browser). A standard user can't write into another user's Downloads.
- Cause pointers (master 44fea807): when VirtualBox isn't installed, EnsureExePath uses Lazarus FindDefaultExecutablePath(), which on Windows also checks the current directory; cmd.exe and msiexec are started by bare name, so CreateProcess looks in the installer's own folder first. (Both stated on the proof page, "Why:" paragraph.)
- Fix: our open PR #5 (Whonix/Whonix-Installer#5) uses only the fixed VirtualBox path and %SystemRoot%\System32 for cmd.exe and msiexec.exe. The PR carries the explanation and test record; the issue should be a short pointer.
- Steps (from the proof page): on Windows 11 without VirtualBox, put a stand-in VBoxManage.exe or cmd.exe (any program that logs its command line) next to the installer in Downloads, start the installer from there and choose Full Installation.
- Expected: the stand-ins aren't run; VirtualBox is installed from the installer's payload.
- Actual (observed with master, Windows 11, installer built from source with the official <public-ip> payloads):
    planted C:\Users\user\Downloads\VBoxManage.exe ran as user=user elevated=yes cmdline=C:\Users\user\Downloads\VBoxManage.exe list vms
    planted C:\Users\user\Downloads\cmd.exe ran as user=user elevated=yes cmdline=cmd.exe /c ""C:\Users\user\AppData\Local\WhonixInstaller-base\vcredist.exe"" /install /quiet /norestart
- With only a cmd.exe stand-in: it runs elevated for vcredist.exe and vbox.exe, then "Error : VirtualBox could not be installed."
- The old body has a "Correction (12 Dec)" paragraph about the `where /r C:\` search (a VBoxManage.exe planted elsewhere under C:\ is not run). That is now history: the title is already narrowed and PR #5 and the proof page explain it. Drop it from the issue (no comment quotes it).
- Not tested: UAC on (consent prompt), Windows 10, the msiexec.exe path with a stand-in.
- Workaround: start the installer from a folder that holds nothing else, or install VirtualBox first.
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/Whonix__Whonix-Installer__5/README.md
- No comments on the issue; nothing quoted.
- Disclosure: AI found the bug, ran the Windows 11 tests and wrote this text; no person re-ran the steps by hand.

## Decided after council round 1 (these override the lines above)
- Keep the title.
- Lead: the installer can report success without installing VirtualBox, because it ran a VBoxManage.exe that sat next to it in Downloads, with Administrator rights. Separately, a cmd.exe next to it runs elevated and the install then fails with "VirtualBox could not be installed."
- Who: anything that can save a file with one of those names into the folder the installer starts from; a standard user can't write to another user's Downloads by default.
- Steps: Windows 11 without VirtualBox, stand-in next to the installer in Downloads, start it from there, Full Installation.
- One fold with the two stand-in log lines, labelled as two runs; note UAC was off.
- "Proposed fix: #5". Workaround: start the installer from an otherwise empty folder. Drop the dated correction paragraph.
- End: Written with AI assistance: the AI found the bug, ran the Windows 11 tests and wrote this text, and no person re-ran the tests by hand.
