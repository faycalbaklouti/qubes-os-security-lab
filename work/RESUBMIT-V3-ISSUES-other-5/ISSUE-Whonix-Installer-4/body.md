### Description

The Windows installer can report "Installation of Whonix has been completed" without installing VirtualBox. If `VBoxManage.exe` sits beside the installer in the launch folder (usually Downloads), the installer runs it as Administrator instead of installing VirtualBox from its payload. A nearby `cmd.exe` also runs as Administrator during VC++ and VirtualBox setup. Installation then fails with "Error : VirtualBox could not be installed."

Anything that can save either filename in the launch folder can trigger this, including a browser saving a second file in Downloads. A standard user can't write into another user's Downloads by default, so I don't think this is a cross-user privilege escalation on a default system.

Without VirtualBox, `EnsureExePath` falls back to a Lazarus helper that also checks the current directory on Windows. The installer also starts the command shell and the MSI installer by bare name, so Windows looks in the installer's own folder first.

### Environment

Windows 11 without VirtualBox and with UAC off. Installer built from `master` at 44fea807 with official Whonix LXQt release payloads (VirtualBox 7.2.6).

### Steps to reproduce

1. Put a stand-in `VBoxManage.exe` or `cmd.exe` (any program that logs its command line) next to the installer in Downloads.
2. Start the installer from Downloads.
3. Choose Full Installation.

### Expected

The installer ignores the stand-in and installs VirtualBox from its payload.

### Actual

The stand-in runs as Administrator. With `VBoxManage.exe` the wizard still reports success. With only `cmd.exe` the install fails.

<details><summary>Stand-in logs (two runs, UAC off)</summary>

Run 1, `VBoxManage.exe` and `cmd.exe` next to the installer:

```text
planted C:\Users\user\Downloads\VBoxManage.exe ran as user=user elevated=yes cmdline=C:\Users\user\Downloads\VBoxManage.exe list vms
```

Run 2, only `cmd.exe` next to the installer:

```text
planted C:\Users\user\Downloads\cmd.exe ran as user=user elevated=yes cmdline=cmd.exe /c ""C:\Users\user\AppData\Local\WhonixInstaller-base\vcredist.exe"" /install /quiet /norestart
```

</details>

### Additional information

Proposed fix: #5 uses only fixed install paths and includes the explanation and before/after tests.

Workaround: start the installer from an otherwise empty folder.

Not tested: UAC on, Windows 10, and the `msiexec.exe` path with a stand-in.

Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b3fd7c9d4596cf400178c0a625cd2f7da5a9e2b4/proofs/Whonix__Whonix-Installer__5/README.md

Written with AI assistance: the AI found the bug, tested it on Windows 11 and wrote this text, with no manual rerun.
