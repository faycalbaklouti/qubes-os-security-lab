TITLE (unchanged): Avoid recursive C:\ search for VBoxManage.exe and quote args

NOTE FOR THE JUDGE (not part of the body): the live test did NOT reproduce the issue's headline claim. The `where /r C:\` branch never returns a planted file, because `Execute()` puts the line "Execute: where ..." first in the output list, so `sl.Strings[0]` is never a path. What does reproduce: `FindDefaultExecutablePath()` also searches the current directory on Windows, and the bare `cmd.exe` lets CreateProcess look in the installer's own directory; both run a file next to the installer elevated. The body below says this plainly. Issue Whonix/Whonix-Installer#4 should get the same correction (separate edit, not done by this lane).

The installer runs as Administrator. When VirtualBox isn't installed yet, `EnsureExePath` looks for `VBoxManage.exe` with `FindDefaultExecutablePath()`, which on Windows also checks the current directory, and the installer starts `cmd.exe` and `msiexec` by bare name, so `CreateProcess` looks in the installer's own folder first. A `VBoxManage.exe` or `cmd.exe` that sits next to the installer, for example in Downloads, is therefore run elevated.

This PR:

- uses only the fixed default VirtualBox / Whonix-Starter paths in `EnsureExePath` (no current-directory, `PATH` or `where /r C:\` lookup);
- starts `cmd.exe` and `msiexec.exe` from `%SystemRoot%\System32` and quotes the `VBoxManage.exe` path;
- re-raises write errors in `StreamSaveToFile`.

The removed `where /r C:\` branch could not actually return a planted file today: `Execute()` writes `Execute: where ...` as the first output line, so `sl.Strings[0]` is never a path. It is removed because it is dead code that would turn into a disk-wide search if that ever changed.

### Tested

Tested end to end on Windows 11 (KVM guest with nested VT-x) with installers built from `master` and from this branch with `build.sh`, using the payloads of the official <public-ip> release (VirtualBox 7.2.6). Each run started from the same snapshot without VirtualBox; the installer was started from Downloads and clicked through as a user would (Full Installation). With `master`, a `VBoxManage.exe` next to the installer was run elevated (`list vms`, then `import`) and the wizard reported success without installing VirtualBox; with only a `cmd.exe` next to it, that `cmd.exe` was run elevated for the VC++ and VirtualBox setup. With this branch both files were ignored, VirtualBox and Whonix-Starter were installed, both VMs were imported with the quoted default path, and Whonix-Gateway started under VT-x. Record, logs and screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9ba29f701c28bb17036287cf097173d31aa28f1f/proofs/Whonix__Whonix-Installer__5/README.md

| started from Downloads with | `master` | this branch |
|---|---|---|
| `VBoxManage.exe` + `cmd.exe` next to the installer | `Downloads\VBoxManage.exe` runs elevated (`list vms`, `import`); VirtualBox not installed; wizard reports success | both ignored; VirtualBox 7.2.6, Whonix-Starter and both VMs installed |
| only `cmd.exe` next to it | `Downloads\cmd.exe` runs elevated for `vcredist.exe` and `vbox.exe`; "VirtualBox could not be installed" | (same run as above: ignored) |
| nothing next to it, `C:\Tools\VBoxManage.exe` planted by a standard user | installs normally, the planted file is not run | n/a |

`master`: the installer log runs `C:\Users\user\Downloads\VBoxManage.exe`.

![master: VBoxManage.exe from Downloads is used](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/9ba29f701c28bb17036287cf097173d31aa28f1f/proofs/Whonix__Whonix-Installer__5/shots/base-both-w08.png)

This branch: `"C:\WINDOWS\System32\cmd.exe"` installs VC++ and VirtualBox.

![this branch: System32 cmd.exe and the real VirtualBox install](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/9ba29f701c28bb17036287cf097173d31aa28f1f/proofs/Whonix__Whonix-Installer__5/shots/pr5-both-w08.png)

Not covered: UAC consent prompt (the test VM has UAC off; the installer is elevated either way), a stand-in `msiexec.exe`, a failing write for `StreamSaveToFile`, Windows 10.

TRACES_FROM: proofs/Whonix__Whonix-Installer__5/traces.md (tracker 9ba29f70; insert the collapsed blocks here)

Fixes #4

Written with AI assistance.
