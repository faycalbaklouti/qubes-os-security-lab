The Windows installer runs VBoxManage.exe or cmd.exe from its launch folder, such as Downloads, as Administrator instead of the real program while VirtualBox is not installed yet. With VBoxManage.exe there, the wizard skips installing VirtualBox but still reports "Installation of Whonix has been completed". With only cmd.exe there, the installer stops with "VirtualBox could not be installed."

If VirtualBox is missing from its default path, `EnsureExePath()` also searches the current directory on Windows. For bare cmd.exe and msiexec names, Windows searches the installer's directory first.

`EnsureExePath()` no longer searches on Windows. Elsewhere it searches only PATH. All four cmd.exe and msiexec calls now use `%SystemRoot%\System32`.

On Windows, the installer installs its own copy of VirtualBox or Whonix-Starter if the existing copy is outside its default folder.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Windows 11 Enterprise Evaluation in a KVM guest with UAC off. I built master and this branch with build.sh and the official Whonix LXQt release payloads. Each run used the same snapshot without VirtualBox and stand-ins in Downloads that logged their invocation. I ran the wizard from Downloads in Explorer. On master, the stand-ins ran elevated. On this branch, no stand-in ran: VirtualBox, both Whonix VMs and Whonix-Starter were installed, Whonix-Gateway started, and the Hyper-V option also completed. I didn't test UAC prompts, a stand-in msiexec.exe or Windows 10. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3fe7441b1b79f0bb3729bd89f9a6155ba9bc03bc/proofs/Whonix__Whonix-Installer__5__rework/README.md

</details>

<details><summary>master, VBoxManage.exe and cmd.exe stand-ins</summary>

```
planted C:\Users\user\Downloads\VBoxManage.exe ran as user=user elevated=yes cmdline=C:\Users\user\Downloads\VBoxManage.exe list vms
```

VirtualBox was not installed, but the wizard said "Installation of Whonix has been completed".
</details>

<details><summary>master, cmd.exe stand-in only</summary>

```
planted C:\Users\user\Downloads\cmd.exe ran as user=user elevated=yes cmdline=cmd.exe /c ""C:\Users\user\AppData\Local\WhonixInstaller-base\vcredist.exe"" /install /quiet /norestart
Error : VirtualBox could not be installed.
```
</details>

<details><summary>this branch, both stand-ins</summary>

```
Execute: "C:\WINDOWS\System32\cmd.exe" /c ""C:\Users\user\AppData\Local\WhonixInstaller-pr5\vcredist.exe"" /install /quiet /norestart
Execute: C:\Program Files\Oracle\VirtualBox\VBoxManage.exe list vms
```

Whonix-Gateway-LXQt, Whonix-Workstation-LXQt and WhonixStarter.exe were installed.
</details>

<details><summary>normal use</summary>

```
VBoxManage startvm Whonix-Gateway-LXQt --type headless
VM "Whonix-Gateway-LXQt" has been successfully started.
VMState="running"
hwvirtex="on"
```
</details>

<details><summary>CI</summary>

test.sh, build-dummy.sh and ShellCheck pass on each commit in debian:stable, and a Linux build compiles.
</details>

Fixes #4

Written with AI assistance: AI agents found the bug, wrote both commits and this text, and ran the Windows 11 tests above, which no person repeated.
