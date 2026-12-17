The installer runs as Administrator, and it can run a `VBoxManage.exe` or `cmd.exe` that sits next to it, for example in Downloads, with those rights. When VirtualBox isn't installed yet, `EnsureExePath` looks for `VBoxManage.exe` with `FindDefaultExecutablePath()`, which on Windows also checks the current directory. The installer also starts `cmd.exe` and `msiexec` by bare name, so `CreateProcess` looks in the installer's own folder first.

This PR:

- uses only the fixed default VirtualBox / Whonix-Starter paths in `EnsureExePath` (no current-directory, `PATH` or `where /r C:\` lookup);
- starts `cmd.exe` and `msiexec.exe` from `%SystemRoot%\System32` and quotes the `VBoxManage.exe` path;
- re-raises write errors in `StreamSaveToFile`.

Correction to #4: the removed `where /r C:\` branch can't return a planted file today. `Execute()` writes `Execute: where ...` as the first output line, so `sl.Strings[0]` is never a path. A `VBoxManage.exe` planted in `C:\Tools` by a standard user was not run in the live test. The branch is removed because it is dead code that would become a disk-wide search if `Execute()` changed. Only a file in the folder the installer is started from is picked up, so this is not a cross-user privilege escalation on a default system.

### Tested

Tested end to end on Windows 11 (a KVM guest with nested VT-x) with installers built from `master` and from this branch with `build.sh`, using the payloads of the official <public-ip> release (VirtualBox 7.2.6). Each run started from the same snapshot without VirtualBox. The installer was started from Downloads and clicked through as a user would (Full Installation).

| Started from Downloads with | `master` | This branch |
|---|---|---|
| `VBoxManage.exe` + `cmd.exe` next to the installer | `Downloads\VBoxManage.exe` runs elevated (`list vms`, `import`); VirtualBox not installed; wizard reports success | both ignored; VirtualBox 7.2.6, Whonix-Starter and both VMs installed; Whonix-Gateway starts |
| only `cmd.exe` next to it | `Downloads\cmd.exe` runs elevated for `vcredist.exe` and `vbox.exe`; "VirtualBox could not be installed" | (covered by the run above: ignored) |

The stand-in programs only log who ran them. What they logged with `master`:

```text
planted C:\Users\user\Downloads\VBoxManage.exe ran as user=user elevated=yes cmdline=C:\Users\user\Downloads\VBoxManage.exe list vms
planted C:\Users\user\Downloads\cmd.exe ran as user=user elevated=yes cmdline=cmd.exe /c ""C:\Users\user\AppData\Local\WhonixInstaller-base\vcredist.exe"" /install /quiet /norestart
```

`master`: the installer log runs `C:\Users\user\Downloads\VBoxManage.exe`.

![master: VBoxManage.exe from Downloads is used](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/9ba29f701c28bb17036287cf097173d31aa28f1f/proofs/Whonix__Whonix-Installer__5/shots/base-both-w08.png)

This branch: `"C:\WINDOWS\System32\cmd.exe"` installs VC++ and VirtualBox.

![this branch: System32 cmd.exe and the real VirtualBox install](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/9ba29f701c28bb17036287cf097173d31aa28f1f/proofs/Whonix__Whonix-Installer__5/shots/pr5-both-w08.png)

Not covered: the UAC consent prompt (the test VM has UAC off; the installer is elevated either way), a stand-in `msiexec.exe`, a failing write for `StreamSaveToFile`, and Windows 10.

Full traces, build logs, scripts, input-event logs and all screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9ba29f701c28bb17036287cf097173d31aa28f1f/proofs/Whonix__Whonix-Installer__5/README.md

<details><summary>master: stand-ins next to the installer</summary>

Both `VBoxManage.exe` and `cmd.exe` in Downloads:

```text
=== base-both 2026-12-12T15:36:33Z
PLANTED BINARY RAN: 
2026-12-12T15:34:23Z planted C:\Users\user\Downloads\VBoxManage.exe ran as user=user elevated=yes cmdline=C:\Users\user\Downloads\VBoxManage.exe list vms
2026-12-12T15:34:35Z planted C:\Users\user\Downloads\VBoxManage.exe ran as user=user elevated=yes cmdline=C:\Users\user\Downloads\VBoxManage.exe import "C:\Users\user\AppData\Local\WhonixInstaller-base\whonix.ova" --vsys 0 --eula accept --vsys 1 --eula accept
The system cannot find the path specified.
The system cannot find the path specified.
WhonixStarter.exe
VBoxManage.exe
```

Only `cmd.exe` in Downloads:

```text
=== base-cmd 2026-12-12T16:05:53Z
PLANTED BINARY RAN: 
2026-12-12T15:30:39Z planted C:\Users\user\Downloads\cmd.exe ran as user=user elevated=yes cmdline=cmd.exe /c ""C:\Users\user\AppData\Local\WhonixInstaller-base\vcredist.exe"" /install /quiet /norestart
2026-12-12T15:30:44Z planted C:\Users\user\Downloads\cmd.exe ran as user=user elevated=yes cmdline=cmd.exe /c ""C:\Users\user\AppData\Local\WhonixInstaller-base\vbox.exe"" --silent --ignore-reboot
The system cannot find the path specified.
The system cannot find the path specified.
VBoxManage.exe
```

</details>

<details><summary>This branch: both stand-ins next to the installer, then start Whonix-Gateway</summary>

Install with both stand-ins in Downloads. The first line means no stand-in wrote the shared marker file (its wording comes from the `C:\Tools` check):

```text
=== pr5-both 2026-12-12T15:46:01Z
planted C:\Tools\VBoxManage.exe was not run: no C:\Users\Public\l7b-planted-ran.txt
7.2.6r172322
"Whonix-Gateway-LXQt" {dc67651b-2559-4c8e-b6db-686783d6740f}
"Whonix-Workstation-LXQt" {c4e06a26-3330-495c-bee7-de6b1f4bb528}
WhonixStarter.exe
VBoxManage.exe
```

Start Whonix-Gateway after the install:

```text
=== start Whonix-Gateway-LXQt headless 2026-12-12T15:46:04Z
Waiting for VM "Whonix-Gateway-LXQt" to power on...
VM "Whonix-Gateway-LXQt" has been successfully started.
hwvirtex="on"
paravirtprovider="default"
effparavirtprovider="kvm"
VMState="running"
0%...10%...20%...30%...40%...50%...60%...70%...80%...90%...100%
```

</details>

Fixes #4

Written with AI assistance.
