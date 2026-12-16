The Windows installer runs as Administrator. Before VirtualBox is installed, the installer runs a VBoxManage.exe or cmd.exe in its launch folder, such as Downloads, as Administrator instead of the real program. With VBoxManage.exe there, the wizard skips installing VirtualBox but still reports "Installation of Whonix has been completed". With only cmd.exe there, the installer stops with "VirtualBox could not be installed."

 When VirtualBox is missing from its default path, `EnsureExePath()` calls `FindDefaultExecutablePath()`, which also searches the current directory on Windows. The installer starts cmd.exe and msiexec by bare name, so Windows searches the installer's own directory first.

`EnsureExePath()` no longer searches on Windows. Elsewhere it searches only PATH. The `where /r C:\` / `which` fallback is gone. It never found anything because it read the initial "Execute: ..." line from `Execute()`. On Windows it still scanned the whole drive. All four cmd.exe and msiexec calls now use `System32Exe()` to start the copies in `%SystemRoot%\System32`.

On Windows, the installer no longer finds VirtualBox or Whonix-Starter outside its default folder and installs its own copy instead.

<details><summary><strong>Testing and verification</strong></summary>

I tested on Windows 11 Enterprise Evaluation in a KVM guest with UAC off. I built both installers from master and this branch using build.sh and the official Whonix LXQt release payloads. Each run used the same snapshot without VirtualBox and stand-ins in Downloads that logged their invocation. I started the installer from Downloads in Explorer and clicked through the wizard. On master, the stand-ins ran elevated. On this branch, no stand-in ran: VirtualBox, both Whonix VMs and Whonix-Starter were installed, Whonix-Gateway started, and the Hyper-V option also completed. I didn't test UAC prompts, a stand-in msiexec.exe or Windows 10. Full logs: PROOF_URL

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
no stand-in ran: no C:\Users\Public\l7b-planted-ran.txt
7.2.6r172322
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
