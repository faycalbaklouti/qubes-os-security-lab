# Whonix/Whonix-Installer#5: end-to-end test on Windows 11 with VirtualBox

PR head tested: `0c6ed98ba6d4843985590d9adb4cc488d253dadc`; base: `master` at `44fea807192570900bbb8ceccac0596f7cdd807f`.

## Environment
- Windows 11 Enterprise Evaluation 10.0.26300 (ISO sha256 `bc3f2408...0e38`, Microsoft's published hash) in a KVM guest with nested VT-x (`-cpu host,+vmx`, 8 vCPU, 16 GiB) on an otherwise idle AWS host. Unattended install with the qubes-builderv2 Windows answer file: admin account `user` logged on, UAC off (`EnableLUA=0`, so the admin's programs run elevated without a prompt; with UAC on the installer's `requireAdministrator` manifest gives the same elevated token after one consent click). A second account `e2eu` is a standard user. VBS is off; VirtualBox uses VT-x (`hwvirtex="on"`).
- Both installers were built from source with the repo's `build.sh` (Lazarus 3.0 / FPC 3.2.2 cross build for win64, `wbuild.sh`), with the payloads taken from the official signed release `Whonix-LXQt-18.1.4.2.exe` (sha512 verified against `Whonix-LXQt-18.1.4.2.exe.sha512sums`): VirtualBox 7.2.6r172322, VC++ redistributable, Whonix-Starter MSI and the Whonix LXQt OVA (hashes in `payload.sha256`).

| installer | sha256 |
|---|---|
| base `WhonixInstaller-base.exe` | `884719da3da0bb8e90fa21c29bf113b9a81b62c2415712652be51ab126830796` |
| PR `WhonixInstaller-pr5.exe` | `8934b52c76036417b53a2055962540efb5b421339e4f7eab8774c4477bbdcf49` |
| stand-in `VBoxManage.exe` / `cmd.exe` (`planted.c`) | `3b86cc9c0500eeaba05acde825d2db2c5b38317732db50038d895436182c5872` |

The stand-in program only appends who ran it, whether its token is elevated, and its command line to `C:\Users\Public\l7b-planted-ran.txt`.

## How each run was done
Every run starts from the same VM snapshot (no VirtualBox, no Whonix-Starter). The installer is copied to `C:\Users\user\Downloads`, the stand-ins (if any) are put next to it, Downloads is opened in Explorer and the installer is started from there (select, Enter), so its working directory is Downloads, as after a normal download. The wizard is then clicked through with real mouse and keyboard input on the VM's screen (QMP input events; `wizard.sh`, event logs `shots/events-*.jsonl`): accept licence, Full Installation, keep the current Hyper-V setting, Execute, show details. Full-framebuffer screenshots after each step are in `shots/`.

## Results
| run | base `master` | this PR |
|---|---|---|
| `VBoxManage.exe` and `cmd.exe` stand-ins in Downloads | **stand-in `VBoxManage.exe` runs elevated** (`list vms`, then `import whonix.ova`); VirtualBox is never installed, yet the wizard ends with "Installation of Whonix has been completed" | stand-ins ignored; VirtualBox 7.2.6 and Whonix-Starter installed, `Whonix-Gateway-LXQt` and `Whonix-Workstation-LXQt` imported with `"C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"` |
| only a `cmd.exe` stand-in in Downloads | **stand-in `cmd.exe` runs elevated** twice (for `vcredist.exe` and `vbox.exe`); "Error : VirtualBox could not be installed." | covered by the run above (the `cmd.exe` stand-in was present too and never ran; the log shows `"C:\WINDOWS\System32\cmd.exe"`) |
| no stand-ins (`C:\Tools\VBoxManage.exe` planted by the standard user `e2eu`, see below) | installs normally; `C:\Tools\VBoxManage.exe` not run | n/a (same code path removed) |
| regression after the PR install | | `VBoxManage startvm Whonix-Gateway-LXQt --type headless` starts the gateway under VT-x (`VMState="running"`, `hwvirtex="on"`), its console shows GRUB loading Linux 6.12.69 (`shots/pr5-gateway-screen.png`) |

Marker lines from the base runs (verbatim):

```text
planted C:\Users\user\Downloads\VBoxManage.exe ran as user=user elevated=yes cmdline=C:\Users\user\Downloads\VBoxManage.exe list vms
planted C:\Users\user\Downloads\VBoxManage.exe ran as user=user elevated=yes cmdline=C:\Users\user\Downloads\VBoxManage.exe import "C:\Users\user\AppData\Local\WhonixInstaller-base\whonix.ova" --vsys 0 --eula accept --vsys 1 --eula accept
planted C:\Users\user\Downloads\cmd.exe ran as user=user elevated=yes cmdline=cmd.exe /c ""C:\Users\user\AppData\Local\WhonixInstaller-base\vcredist.exe"" /install /quiet /norestart
planted C:\Users\user\Downloads\cmd.exe ran as user=user elevated=yes cmdline=cmd.exe /c ""C:\Users\user\AppData\Local\WhonixInstaller-base\vbox.exe"" --silent --ignore-reboot
```

Why: `EnsureExePath()` calls Lazarus `FindDefaultExecutablePath()`, which on Windows also looks in the current directory (`sffFindProgramInPath` sets `sffDontSearchInBasePath` only on Unix), and `TProcess` with a bare `cmd.exe` command line lets `CreateProcess` look in the installer's own directory first. The PR uses the fixed VirtualBox path and `%SystemRoot%\System32\cmd.exe` / `msiexec.exe`.

## Correction to the issue text (Whonix/Whonix-Installer#4)
The recursive `where /r C:\ VBoxManage.exe` branch does not pick up a planted binary in practice. `Execute()` writes the line `Execute: where /r C:\ VBoxManage.exe` into the output list before the command's output, so `sl.Strings[0]` is never a file path and the branch always falls through. Live check: with VirtualBox missing and a standard user's `C:\Tools\VBoxManage.exe` present (`logs/plant-e2eu.txt`, `shots/plant-*.png`: created by `e2eu` through `runas` on the VM desktop), the base installer did not run it and installed VirtualBox normally (`logs/result-base-fresh.txt`). The planting paths that do work are the installer's working directory and its own directory (table above). Removing the `where` code is still right (it is dead code that would become exploitable if `Execute()` changed), but the issue should not claim the `C:\` search runs a planted file.

Who can plant: anything that can write a file into the folder the installer is started from, typically the user's Downloads folder (for example a second file saved by the browser). A standard user cannot write into another user's Downloads, so this is not a cross-user privilege escalation on a default system.

## Not covered
- UAC on (consent prompt): not run; the elevation is from `requireAdministrator`, the hijack happens after consent either way.
- The `msiexec.exe` change: not exercised with a stand-in (in the base runs the `VBoxManage.exe` stand-in or the failed VirtualBox step came first); the PR run installed Whonix-Starter successfully (`C:\Program Files\WhonixStarter\WhonixStarter.exe` present).
- The `StreamSaveToFile` error-propagation change (write failure) was not triggered live.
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
