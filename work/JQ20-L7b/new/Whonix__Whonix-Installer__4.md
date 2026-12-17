The Windows installer runs as Administrator and can run a `VBoxManage.exe` or `cmd.exe` that sits in the folder it is started from, usually Downloads, with those rights. Anything that can save a file with one of those names into Downloads (for example a second file saved by the browser) gets it run elevated when the user installs Whonix. A standard user can't write into another user's Downloads, so this is not a cross-user privilege escalation on a default system.

Correction (12 Dec): an earlier version of this issue said the recursive `where /r C:\` search runs a `VBoxManage.exe` planted anywhere under `C:\`, so any local user could get code run as Administrator. A live test on Windows 11 showed that this does not happen. `Execute()` writes the line `Execute: where /r C:\ VBoxManage.exe` into the output list before the command's output, so `sl.Strings[0]` is never a file path and that branch always falls through. With VirtualBox missing and a standard user's `C:\Tools\VBoxManage.exe` present, the installer did not run it and installed VirtualBox normally. The title and text are narrowed to what reproduces.

What does reproduce:

- `EnsureExePath` (`src/whonixutils.pas`) calls Lazarus `FindDefaultExecutablePath()` when VirtualBox isn't installed yet, and on Windows that also looks in the current directory. Started from Downloads, the installer runs `Downloads\VBoxManage.exe` (`list vms`, then `import`) instead of installing VirtualBox, and the wizard still reports success.
- The installer starts `cmd.exe` and `msiexec` by bare name, so `CreateProcess` looks in the installer's own folder first. A `cmd.exe` next to the installer runs elevated for the VC++ and VirtualBox setup steps.

Steps to reproduce on Windows 11 without VirtualBox: put a stand-in `VBoxManage.exe` or `cmd.exe` (any program that logs its command line) next to the installer in Downloads, start the installer from there and choose Full Installation. What the stand-ins logged with `master`:

```text
planted C:\Users\user\Downloads\VBoxManage.exe ran as user=user elevated=yes cmdline=C:\Users\user\Downloads\VBoxManage.exe list vms
planted C:\Users\user\Downloads\cmd.exe ran as user=user elevated=yes cmdline=cmd.exe /c ""C:\Users\user\AppData\Local\WhonixInstaller-base\vcredist.exe"" /install /quiet /norestart
```

The installer also passes space-containing paths unquoted to the deprecated `TProcess.CommandLine` and swallows write failures in `StreamSaveToFile`. #5 fixes all of this: fixed VirtualBox and System32 paths, quoted arguments, and write errors raised. The full before/after test with screenshots is in #5.

Test record (Windows 11 KVM guest with nested VT-x, installers built from source with the official <public-ip> payloads, UAC off): https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9ba29f701c28bb17036287cf097173d31aa28f1f/proofs/Whonix__Whonix-Installer__5/README.md

<details><summary>Live check of the old claim: a standard user's C:\Tools\VBoxManage.exe is not run</summary>

Planting `C:\Tools\VBoxManage.exe` as the standard user `e2eu`:



```text
win-build\e2eu
Everyone                               Well-known group S-1-1-0      Mandatory group, Enabled by default, Enabled group
BUILTIN\Users                          Alias            S-1-5-32-545 Mandatory group, Enabled by default, Enabled group
NT AUTHORITY\INTERACTIVE               Well-known group S-1-5-4      Mandatory group, Enabled by default, Enabled group
CONSOLE LOGON                          Well-known group S-1-2-1      Mandatory group, Enabled by default, Enabled group
NT AUTHORITY\Authenticated Users       Well-known group S-1-5-11     Mandatory group, Enabled by default, Enabled group
NT AUTHORITY\This Organization         Well-known group S-1-5-15     Mandatory group, Enabled by default, Enabled group
NT AUTHORITY\Local account             Well-known group S-1-5-113    Mandatory group, Enabled by default, Enabled group
LOCAL                                  Well-known group S-1-2-0      Mandatory group, Enabled by default, Enabled group
NT AUTHORITY\NTLM Authentication       Well-known group S-1-5-64-10  Mandatory group, Enabled by default, Enabled group
Mandatory Label\Medium Mandatory Level Label            S-1-16-8192                                                    
        1 file(s) copied.
C:\Tools BUILTIN\Administrators:(I)(OI)(CI)(F)
         NT AUTHORITY\SYSTEM:(I)(OI)(CI)(F)
         BUILTIN\Users:(I)(OI)(CI)(RX)
         NT AUTHORITY\Authenticated Users:(I)(M)
         NT AUTHORITY\Authenticated Users:(I)(OI)(CI)(IO)(M)

Successfully processed 1 files; Failed processing 0 files
 Volume in drive C is Windows
 Volume Serial Number is 402C-5412

 Directory of C:\Tools

12/12/2026  03:03 PM    <DIR>          .
12/12/2026  02:59 PM           254,265 VBoxManage.exe
               1 File(s)        254,265 bytes
               1 Dir(s)  77,080,662,016 bytes free
```

`master` installer, nothing next to it, started afterwards:



```text
=== base-fresh 2026-12-12T15:25:31Z
planted C:\Tools\VBoxManage.exe was not run: no C:\Users\Public\l7b-planted-ran.txt
7.2.6r172322
"Whonix-Gateway-LXQt" {2baedbaf-4bb1-46bd-b851-947d1f6972b8}
"Whonix-Workstation-LXQt" {d60d5225-3e2e-4eaa-ae15-313dbabdf32e}
WhonixStarter.exe
VBoxManage.exe
```

</details>

Written with AI assistance.
