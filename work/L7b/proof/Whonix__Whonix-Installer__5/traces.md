<details><summary>master, VBoxManage.exe and cmd.exe next to the installer</summary>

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

</details>

<details><summary>master, only cmd.exe next to the installer</summary>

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

<details><summary>This PR, both files next to the installer</summary>

```text
=== pr5-both 2026-12-12T15:46:01Z
planted C:\Tools\VBoxManage.exe was not run: no C:\Users\Public\l7b-planted-ran.txt
7.2.6r172322
"Whonix-Gateway-LXQt" {dc67651b-2559-4c8e-b6db-686783d6740f}
"Whonix-Workstation-LXQt" {c4e06a26-3330-495c-bee7-de6b1f4bb528}
WhonixStarter.exe
VBoxManage.exe
```

</details>

<details><summary>Regression: start Whonix-Gateway after the PR install</summary>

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

<details><summary>master, no files next to the installer, C:\Tools\VBoxManage.exe planted by a standard user</summary>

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

<details><summary>Planting C:\Tools\VBoxManage.exe as the standard user e2eu</summary>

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

</details>
