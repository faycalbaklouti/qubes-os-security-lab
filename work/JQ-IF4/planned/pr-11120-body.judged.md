When a qube has several USB devices set to auto-attach, some of them sometimes stay unattached after the qube starts. qubesd then logs `usb-import: line 78: printf: write error: Device or resource busy`, the same error as in the issue.

dom0 starts one `qubes.USBAttach` call per device at the same time. In the qube, each `usb-import` reads `vhci_hcd/status` to find a free port and then writes that port to `vhci_hcd/attach`. Two of them can pick the same free port, and the kernel accepts the first write and rejects the second with `EBUSY`.

`usb-import` now holds an exclusive `flock` on `/var/run/qubes/usb-import.lock` while it looks up the port and writes the attach request. The port lookup moved after the `SIGUSR1` request to qrexec so the lock covers only these two steps. The lock is released before waiting for the device to appear, so an attached device doesn't hold up the next attach. `flock` comes from util-linux, which Fedora and Debian templates always have (`qubes-core-agent` requires it on Fedora, and it is essential on Debian).

| 4 USB devices from `sys-usb`, all set to auto-attach | 4.3.6 | With this change |
|---|---|---|
| Start the qube 4 times, dom0 under CPU load | 3 of 4 starts left 1 or 2 devices unattached | all 4 attached on every start |
| Attach all 4 at once with `qvm-usb attach`, 8 rounds, CPU load in the qube | 2 of 8 rounds left 1 device unattached | all 4 attached in every round |
| Attach and detach one device | works | works, and the lock is free while the device stays attached |

Key lines from the runs:

```text
# qubes-usb-proxy-4.3.6-1.fc44 (stock)
BOOT_RESULT cycle=3 attached=2/4 vm_lsusb=2/4
qubesusbproxy.core3ext.QubesUSBException: Device attach failed:  /usr/lib/qubes/usb-import: line 78: printf: write error: Device or resource busy_
SUMMARY_CONC_BEFORE: failed=2/8
SUMMARY_BOOT_BEFORE: failed=3/4

# qubes-usb-proxy-4.3.8-1.fc44, built from main with this change
SUMMARY_CONC_AFTER: failed=0/8
LOCK_RELEASED_WHILE_ATTACHED_OK
SUMMARY_BOOT_AFTER: failed=0/4
```

Tested on Qubes OS 4.3.2 (Xen 4.19.6, kernel 6.18.64, `qubes-core-dom0-4.3.53`, `qubes-usb-proxy-dom0-4.3.6`), installed in a nested VM with KSM on in the outer host. The qube used the `fedora-44-xfce` template with the patched package built from `main`. `usb-import` and `qubes.USBAttach` are the same in 4.3.6 and `main`, so on the attach path the two runs differ only by this change. The four devices were `dummy_hcd` gadgets on high-speed ports. SuperSpeed devices go through the same `status` and `attach` files but were not tested. `sh -n src/usb-import` passes, and no unit test covers `usb-import`. The commit cherry-picks cleanly onto `release4.3`.

Raw logs: [proof record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f2f55291b284aacf3805eb8ee6db022c2ce42d7/proofs/QubesOS__qubes-app-linux-usb-proxy__usb-import-port-lock-11120/README.md)

<details><summary>Before: stock qubes-usb-proxy-4.3.6 (8 parallel attach rounds, then 4 qube starts)</summary>

```text
Warning: Permanently added 'dom0' (ED25519) to the list of known hosts.
=== HOST / DOM0 IDENTITY & VERSIONS ===
2026-12-13T00:15:50Z
45920d8d-511d-479c-9b85-4eda3c136e40
dom0
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch
=== EXPOSED USB DEVICES (4 DEVICES) ===
sys-usb:2-1  Keyboard: Generic pid.codes Test PID  
sys-usb:3-1  Keyboard: Generic pid.codes Test PID  
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  
=== PART A: 8 CONCURRENT 4-DEVICE ATTACH ROUNDS ON RUNNING VM ===
qubes-usb-proxy-4.3.6-1.fc44.noarch
6.18.64-1.qubes.fc41.x86_64
Running 'for _ in 1 2 3 4; do nice -n 10 sha256sum /dev/zero >/dev/null 2>&1 & done' on e2e-if4-usb
--- CONCURRENT ROUND 1 (since 2026-12-13 00:16:27) ---
CONC_RESULT round=1 cmd_fails=0 attached=4/4 vm_lsusb=4/4
--- CONCURRENT ROUND 2 (since 2026-12-13 00:16:47) ---
CONC_RESULT round=2 cmd_fails=0 attached=4/4 vm_lsusb=4/4
--- CONCURRENT ROUND 3 (since 2026-12-13 00:17:09) ---
CONC_RESULT round=3 cmd_fails=0 attached=4/4 vm_lsusb=4/4
--- CONCURRENT ROUND 4 (since 2026-12-13 00:17:28) ---
Error: Device attach failed:  /usr/lib/qubes/usb-import: line 78: printf: write error: Device or resource busy_
CONC_RESULT round=4 cmd_fails=1 attached=3/4 vm_lsusb=3/4
--- CONCURRENT ROUND 5 (since 2026-12-13 00:17:42) ---
CONC_RESULT round=5 cmd_fails=0 attached=4/4 vm_lsusb=4/4
--- CONCURRENT ROUND 6 (since 2026-12-13 00:18:00) ---
CONC_RESULT round=6 cmd_fails=0 attached=4/4 vm_lsusb=4/4
--- CONCURRENT ROUND 7 (since 2026-12-13 00:18:17) ---
Error: Device attach failed:  /usr/lib/qubes/usb-import: line 78: printf: write error: Device or resource busy_
CONC_RESULT round=7 cmd_fails=1 attached=3/4 vm_lsusb=3/4
--- CONCURRENT ROUND 8 (since 2026-12-13 00:18:32) ---
CONC_RESULT round=8 cmd_fails=0 attached=4/4 vm_lsusb=4/4
SUMMARY_CONC_BEFORE: failed=2/8
=== PART B: 4 AUTO-ATTACH BOOT CYCLES WITH 2 NICE DOM0 LOAD WORKERS ===
--- BOOT CYCLE 1 (since 2026-12-13 00:18:59) ---
sys-usb:2-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:3-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
BOOT_RESULT cycle=1 attached=4/4 vm_lsusb=4/4
--- BOOT CYCLE 2 (since 2026-12-13 00:20:10) ---
sys-usb:2-1  Keyboard: Generic pid.codes Test PID  
sys-usb:3-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
BOOT_RESULT cycle=2 attached=3/4 vm_lsusb=3/4
Dec 13 00:20:58 dom0 qubesd[143738]: future: <Task finished name='Task-10763' coro=<USBDeviceExtension.attach_and_notify() done, defined at /usr/lib/python3.13/site-packages/qubesusbproxy/core3ext.py:578> exception=QubesUSBException('Device attach failed:  /usr/lib/qubes/usb-import: line 78: printf: write error: Device or resource busy_')>
Dec 13 00:20:58 dom0 qubesd[143738]:     raise QubesUSBException(
Dec 13 00:20:58 dom0 qubesd[143738]: qubesusbproxy.core3ext.QubesUSBException: Device attach failed:  /usr/lib/qubes/usb-import: line 78: printf: write error: Device or resource busy_
--- BOOT CYCLE 3 (since 2026-12-13 00:21:20) ---
sys-usb:2-1  Keyboard: Generic pid.codes Test PID  
sys-usb:3-1  Keyboard: Generic pid.codes Test PID  
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
BOOT_RESULT cycle=3 attached=2/4 vm_lsusb=2/4
Dec 13 00:22:07 dom0 qubesd[143738]: future: <Task finished name='Task-11293' coro=<USBDeviceExtension.attach_and_notify() done, defined at /usr/lib/python3.13/site-packages/qubesusbproxy/core3ext.py:578> exception=QubesUSBException('Device attach failed:  /usr/lib/qubes/usb-import: line 78: printf: write error: Device or resource busy_')>
Dec 13 00:22:07 dom0 qubesd[143738]:     raise QubesUSBException(
Dec 13 00:22:07 dom0 qubesd[143738]: qubesusbproxy.core3ext.QubesUSBException: Device attach failed:  /usr/lib/qubes/usb-import: line 78: printf: write error: Device or resource busy_
Dec 13 00:22:07 dom0 qubesd[143738]: future: <Task finished name='Task-11294' coro=<USBDeviceExtension.attach_and_notify() done, defined at /usr/lib/python3.13/site-packages/qubesusbproxy/core3ext.py:578> exception=QubesUSBException('Device attach failed:  /usr/lib/qubes/usb-import: line 78: printf: write error: Device or resource busy_')>
Dec 13 00:22:07 dom0 qubesd[143738]:     raise QubesUSBException(
Dec 13 00:22:07 dom0 qubesd[143738]: qubesusbproxy.core3ext.QubesUSBException: Device attach failed:  /usr/lib/qubes/usb-import: line 78: printf: write error: Device or resource busy_
--- BOOT CYCLE 4 (since 2026-12-13 00:22:30) ---
sys-usb:2-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:3-1  Keyboard: Generic pid.codes Test PID  
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
BOOT_RESULT cycle=4 attached=3/4 vm_lsusb=3/4
Dec 13 00:23:17 dom0 qubesd[143738]: future: <Task finished name='Task-11816' coro=<USBDeviceExtension.attach_and_notify() done, defined at /usr/lib/python3.13/site-packages/qubesusbproxy/core3ext.py:578> exception=QubesUSBException('Device attach failed:  /usr/lib/qubes/usb-import: line 78: printf: write error: Device or resource busy_')>
Dec 13 00:23:17 dom0 qubesd[143738]:     raise QubesUSBException(
Dec 13 00:23:17 dom0 qubesd[143738]: qubesusbproxy.core3ext.QubesUSBException: Device attach failed:  /usr/lib/qubes/usb-import: line 78: printf: write error: Device or resource busy_
SUMMARY_BOOT_BEFORE: failed=3/4
```
</details>

<details><summary>After and regression check: qubes-usb-proxy-4.3.8 built with this change</summary>

```text
=== HOST / DOM0 IDENTITY & VERSIONS ===
2026-12-13T00:37:51Z
45920d8d-511d-479c-9b85-4eda3c136e40
dom0
6.18.64-1.qubes.fc41.x86_64
xen_version            : 4.19.6
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch
=== EXPOSED USB DEVICES (4 DEVICES) ===
sys-usb:2-1  Keyboard: Generic pid.codes Test PID  
sys-usb:3-1  Keyboard: Generic pid.codes Test PID  
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  
=== INSTALLING PATCHED qubes-usb-proxy RPM IN TEMPLATE ===
qubes-usb-proxy-4.3.6-1.fc44.noarch
db3c5a228b206add5e88c213a436cc5b9c9ee865972b67caef34b079db53ca0c  /usr/lib/qubes/usb-import
Verifying...                          ########################################
Preparing...                          ########################################
Updating / installing...
qubes-usb-proxy-4.3.8-1.fc44          ########################################
Cleaning up / removing...
qubes-usb-proxy-4.3.6-1.fc44          ########################################
qubes-usb-proxy-4.3.8-1.fc44.noarch
765277288a24d93bb7d6f6570583e75738618e3568f4661ff47cfd4db3a55021  /usr/lib/qubes/usb-import
=== PART A (AFTER): 8 CONCURRENT 4-DEVICE ATTACH ROUNDS ON RUNNING VM ===
qubes-usb-proxy-4.3.8-1.fc44.noarch
765277288a24d93bb7d6f6570583e75738618e3568f4661ff47cfd4db3a55021  /usr/lib/qubes/usb-import
6.18.64-1.qubes.fc41.x86_64
Running 'for _ in 1 2 3 4; do nice -n 10 sha256sum /dev/zero >/dev/null 2>&1 & done' on e2e-if4-usb
--- CONCURRENT ROUND 1 (since 2026-12-13 00:39:40) ---
CONC_RESULT round=1 cmd_fails=0 attached=4/4 vm_lsusb=4/4
--- CONCURRENT ROUND 2 (since 2026-12-13 00:40:25) ---
CONC_RESULT round=2 cmd_fails=0 attached=4/4 vm_lsusb=4/4
--- CONCURRENT ROUND 3 (since 2026-12-13 00:40:44) ---
CONC_RESULT round=3 cmd_fails=0 attached=4/4 vm_lsusb=4/4
--- CONCURRENT ROUND 4 (since 2026-12-13 00:41:03) ---
CONC_RESULT round=4 cmd_fails=0 attached=4/4 vm_lsusb=4/4
--- CONCURRENT ROUND 5 (since 2026-12-13 00:41:26) ---
CONC_RESULT round=5 cmd_fails=0 attached=4/4 vm_lsusb=4/4
--- CONCURRENT ROUND 6 (since 2026-12-13 00:41:50) ---
CONC_RESULT round=6 cmd_fails=0 attached=4/4 vm_lsusb=4/4
--- CONCURRENT ROUND 7 (since 2026-12-13 00:42:08) ---
CONC_RESULT round=7 cmd_fails=0 attached=4/4 vm_lsusb=4/4
--- CONCURRENT ROUND 8 (since 2026-12-13 00:42:29) ---
CONC_RESULT round=8 cmd_fails=0 attached=4/4 vm_lsusb=4/4
=== PART C (REGRESSION): SINGLE ATTACH, LOCK NOT HELD WHILE ATTACHED, SINGLE DETACH ===
sys-usb:2-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:3-1  Keyboard: Generic pid.codes Test PID  
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  
Bus 001 Device 034: ID 1209:0001 Generic pid.codes Test PID
LOCK_RELEASED_WHILE_ATTACHED_OK
sys-usb:2-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:3-1  Keyboard: Generic pid.codes Test PID  
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  
SUMMARY_CONC_AFTER: failed=0/8
=== PART B (AFTER): 4 AUTO-ATTACH BOOT CYCLES WITH 2 NICE DOM0 LOAD WORKERS ===
--- BOOT CYCLE 1 (since 2026-12-13 00:43:02) ---
sys-usb:2-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:3-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
BOOT_RESULT cycle=1 attached=4/4 vm_lsusb=4/4
--- BOOT CYCLE 2 (since 2026-12-13 00:44:25) ---
sys-usb:2-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:3-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
BOOT_RESULT cycle=2 attached=4/4 vm_lsusb=4/4
--- BOOT CYCLE 3 (since 2026-12-13 00:45:44) ---
sys-usb:2-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:3-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
BOOT_RESULT cycle=3 attached=4/4 vm_lsusb=4/4
--- BOOT CYCLE 4 (since 2026-12-13 00:47:05) ---
sys-usb:2-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:3-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:4-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
sys-usb:5-1  Keyboard: Generic pid.codes Test PID  e2e-if4-usb (attached)
BOOT_RESULT cycle=4 attached=4/4 vm_lsusb=4/4
SUMMARY_BOOT_AFTER: failed=0/4
```
</details>

Fixes QubesOS/qubes-issues#11120

Written with AI assistance.
