# Whonix-Installer#5, first head: the installer runs a `VBoxManage.exe` or `cmd.exe` saved next to it, tested on Windows 11

The Whonix installer for Windows runs with Administrator rights, and when it is started from Downloads, it also runs programs saved there under the names of the tools it uses. With `master`, a stand-in `VBoxManage.exe` saved in Downloads ran with Administrator rights, and VirtualBox was never installed. The wizard still ended with "Installation of Whonix has been completed". With the first head of the PR, both stand-ins were ignored, Whonix installed, and its gateway started. The test ran on 12 December 2026 in a Windows 11 guest, and the logs are in [logs/](logs/), with screenshots in [shots/](shots/).

The pull request is [Whonix/Whonix-Installer#5](https://github.com/Whonix/Whonix-Installer/pull/5), for [Whonix/Whonix-Installer#4](https://github.com/Whonix/Whonix-Installer/issues/4). This record tested its head `0c6ed98ba6d4843985590d9adb4cc488d253dadc`, on `master` at `44fea807192570900bbb8ceccac0596f7cdd807f`. On 16 December the PR was reworked into two commits, with the head `08b2aff8` and the tree `0d03a08e`. [The record of the rework](../Whonix__Whonix-Installer__5__rework/README.md) tests that tree. On 18 December the PR and the issue were open.

## Results

### `VBoxManage.exe` and `cmd.exe` stand-ins in Downloads

With `master`, the stand-in `VBoxManage.exe` ran with Administrator rights, for `list vms` and then for `import whonix.ova`.

With the PR, VirtualBox 7.2.6 and Whonix-Starter were installed, and `Whonix-Gateway-LXQt` and `Whonix-Workstation-LXQt` were imported with `"C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"`.

### Only a `cmd.exe` stand-in in Downloads

With `master`, the stand-in `cmd.exe` ran with Administrator rights twice, for `vcredist.exe` and for `vbox.exe`, and the installer stopped with "Error : VirtualBox could not be installed."

The PR run above also included the `cmd.exe` stand-in. It never ran. The log shows `"C:\WINDOWS\System32\cmd.exe"`.

### No stand-ins, and a `VBoxManage.exe` that another user planted

The standard user `e2eu` planted `C:\Tools\VBoxManage.exe` (see the correction below). With `master`, the installer installed normally and didn't run `C:\Tools\VBoxManage.exe`. The PR removes that code path, so it wasn't run with the PR.

### Normal use after the PR install

`VBoxManage startvm Whonix-Gateway-LXQt --type headless` starts the gateway under VT-x (`VMState="running"`, `hwvirtex="on"`). Its console shows GRUB loading Linux 6.12.69 ([shots/pr5-gateway-screen.png](shots/pr5-gateway-screen.png)).

### The marker lines of the `master` runs

```text
planted C:\Users\user\Downloads\VBoxManage.exe ran as user=user elevated=yes cmdline=C:\Users\user\Downloads\VBoxManage.exe list vms
planted C:\Users\user\Downloads\VBoxManage.exe ran as user=user elevated=yes cmdline=C:\Users\user\Downloads\VBoxManage.exe import "C:\Users\user\AppData\Local\WhonixInstaller-base\whonix.ova" --vsys 0 --eula accept --vsys 1 --eula accept
planted C:\Users\user\Downloads\cmd.exe ran as user=user elevated=yes cmdline=cmd.exe /c ""C:\Users\user\AppData\Local\WhonixInstaller-base\vcredist.exe"" /install /quiet /norestart
planted C:\Users\user\Downloads\cmd.exe ran as user=user elevated=yes cmdline=cmd.exe /c ""C:\Users\user\AppData\Local\WhonixInstaller-base\vbox.exe"" --silent --ignore-reboot
```

## Why it happens

`EnsureExePath()` calls the Lazarus `FindDefaultExecutablePath()`, which on Windows also looks in the current directory: `sffFindProgramInPath` sets `sffDontSearchInBasePath` only on Unix. Also, `TProcess` with a bare `cmd.exe` command line lets `CreateProcess` look in the installer's own directory first. The PR uses the fixed VirtualBox path and `%SystemRoot%\System32\cmd.exe` and `msiexec.exe`.

## Correction to the issue text (Whonix/Whonix-Installer#4)

The recursive `where /r C:\ VBoxManage.exe` branch doesn't pick up a planted binary in practice. `Execute()` writes the line `Execute: where /r C:\ VBoxManage.exe` into the output list before the output of the command. So `sl.Strings[0]` is never a file path, and the branch always falls through.

The live check: VirtualBox was missing, and a standard user had put `C:\Tools\VBoxManage.exe` in place. The user `e2eu` created it through `runas` on the VM desktop ([logs/plant-e2eu.txt](logs/plant-e2eu.txt), `shots/plant-*.png`). The base installer didn't run it and installed VirtualBox normally ([logs/result-base-fresh.txt](logs/result-base-fresh.txt)). The planting paths that do work are the working directory of the installer and its own directory, as shown above. Removing the `where` code is still right: it is dead code that would become exploitable if `Execute()` changed. But the issue should not claim that the `C:\` search runs a planted file.

The issue dropped that claim on 16 December 2026.

## Who can plant

Anything that can write a file into the folder the installer is started from, typically the user's Downloads folder, for example a second file saved by the browser. A standard user can't write into another user's Downloads, so this is not a cross-user privilege escalation on a default system.

## Environment

- Windows 11 Enterprise Evaluation 10.0.26300 (ISO sha256 `bc3f2408...0e38`, the hash Microsoft publishes), in a KVM guest with nested VT-x (`-cpu host,+vmx`, 8 vCPU, 16 GiB) on an otherwise idle cloud host.
- Unattended install with the Windows answer file of qubes-builderv2: the administrator account `user` is logged on, and UAC is off (`EnableLUA=0`), so the programs of the administrator run with Administrator rights without a prompt. With UAC on, the `requireAdministrator` manifest of the installer gives the same elevated token after one consent click. A second account, `e2eu`, is a standard user.
- VBS is off, and VirtualBox uses VT-x (`hwvirtex="on"`).
- Both installers were built from source with the `build.sh` of the repository: a Lazarus 3.0 and FPC 3.2.2 cross build for win64 ([scripts/wbuild.sh](scripts/wbuild.sh)). The payloads come from the official signed release `Whonix-LXQt-18.1.4.2.exe`, whose sha512 was verified against [logs/Whonix-LXQt-18.1.4.2.exe.sha512sums](logs/Whonix-LXQt-18.1.4.2.exe.sha512sums): VirtualBox 7.2.6r172322, the VC++ redistributable, the Whonix-Starter MSI and the Whonix LXQt OVA. Their hashes are in [logs/payload.sha256](logs/payload.sha256).

The sha256 of the programs:

- the base installer `WhonixInstaller-base.exe`: `884719da3da0bb8e90fa21c29bf113b9a81b62c2415712652be51ab126830796`
- the PR installer `WhonixInstaller-pr5.exe`: `8934b52c76036417b53a2055962540efb5b421339e4f7eab8774c4477bbdcf49`
- the stand-in `VBoxManage.exe` and `cmd.exe` ([scripts/planted.c](scripts/planted.c)): `3b86cc9c0500eeaba05acde825d2db2c5b38317732db50038d895436182c5872`

The stand-in program only appends who ran it, whether its token is elevated, and its command line to `C:\Users\Public\l7b-planted-ran.txt`.

## How each run was done

Every run starts from the same VM snapshot, without VirtualBox and without Whonix-Starter. The installer is copied to `C:\Users\user\Downloads`, and the stand-ins, if any, go next to it. Downloads is opened in Explorer, and the installer is started from there (select, Enter), so its working directory is Downloads, as after a normal download.

The wizard is then clicked through with real mouse and keyboard input on the screen of the VM: accept the licence, Full Installation, keep the current Hyper-V setting, Execute, show details. [scripts/wizard.sh](scripts/wizard.sh) sends the input as QMP events, and the event logs are `shots/events-*.jsonl`. Full-framebuffer screenshots after each step are in [shots/](shots/).

## Not covered

- UAC on, with its consent prompt: not run. The elevation comes from `requireAdministrator`, so the hijack would happen after consent either way. That is reasoning from the manifest, not a test.
- The `msiexec.exe` change: not exercised with a stand-in, because in the base runs the `VBoxManage.exe` stand-in or the failed VirtualBox step came first. The PR run installed Whonix-Starter successfully (`C:\Program Files\WhonixStarter\WhonixStarter.exe` present).
- The change that passes on the error of `StreamSaveToFile` was not triggered live with a write failure.
- Windows 10.

<!-- models: Whonix/Whonix-Installer#4 -->
## Models used for each step of Whonix/Whonix-Installer#4

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (audit of the Whonix and Kicksecure repositories, 12 Dec) |
| verification | Claude Opus 5.5 (12 Dec); the session that made the Windows 11 runs kept no model record |
| review | GPT 6.3 Astra (critique of the plan, then cut and reader checks of this text, 16 Dec); no review before the first posting is recorded |
| text | Claude Fable 5.1 wrote this text (16 Dec) and GPT 6.3 Astra's cuts were taken unchanged; Claude Opus 5.5 wrote the fact sheet and plan and answered the critiques; earlier versions by Claude Opus 5.5 and Gemini 4 Neon |
| kind judgement | Claude Opus 5.5 (cross-family kind check, 14 Dec: stays [bug:low] until a run with UAC on exists) |
<!-- /models: Whonix/Whonix-Installer#4 -->

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
