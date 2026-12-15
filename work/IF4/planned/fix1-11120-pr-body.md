When two or more USB devices are attached to a qube concurrently (for example multiple auto-attach USB devices on qube startup), some devices intermittently fail to attach with `/usr/lib/qubes/usb-import: line 78: printf: write error: Device or resource busy`.

`USBDeviceExtension._auto_attach_devices()` and `resolve_conflicts_and_attach()` start `qubes.USBAttach` calls in parallel. Inside the target qube, concurrent `usb-import` processes read `/sys/devices/platform/vhci_hcd.0/status` in `find_port` before either writes to `/sys/devices/platform/vhci_hcd.0/attach`, so they can pick the same free root-hub port (`VDEV_ST_NULL`). Kernel `attach_store()` transitions the port status synchronously on the first write and rejects the competing write with `EBUSY`.

`usb-import` now holds an exclusive `flock` on `usb-import.lock` in the statefile directory (`/var/run/qubes/usb-import.lock`) across `find_port` and `attach`, closing the lock file descriptor before `wait_for_attached` and `wait_for_detached`. `TC_20_USBProxy_core3` also adds `test_012_assign_multiple` covering two auto-assigned `dummy_hcd` USB gadgets on startup. The commit cherry-picks cleanly onto `release4.3`.

| Check (4 USB devices `sys-usb:2-1`..`5-1`) | Stock `qubes-usb-proxy-4.3.6-1.fc44` | Patched `qubes-usb-proxy-4.3.8-1.fc44` |
|---|---|---|
| 4 auto-attach VM boot cycles (`qvm-start` under dom0 CPU load) | 3 / 4 boots failed (`3/4`, `2/4`, `3/4` attached; `Device or resource busy`) | 0 / 4 boots failed (`4/4` attached on every boot) |
| 8 concurrent 4-device `qvm-usb attach` rounds on running VM | 2 / 8 rounds failed (`3/4` attached; `Device or resource busy`) | 0 / 8 rounds failed (`4/4` attached in every round) |
| Single attach/detach & lock state while attached | N/A | `lsusb` sees device, `flock -n /var/run/qubes/usb-import.lock` succeeds while attached, detach clean |

Key lines from the live run:

```text
# Before (stock qubes-usb-proxy-4.3.6-1.fc44.noarch):
BOOT_RESULT cycle=3 attached=2/4 vm_lsusb=2/4
Dec 13 00:22:07 dom0 qubesd[143738]: qubesusbproxy.core3ext.QubesUSBException: Device attach failed:  /usr/lib/qubes/usb-import: line 78: printf: write error: Device or resource busy_
SUMMARY_CONC_BEFORE: failed=2/8
SUMMARY_BOOT_BEFORE: failed=3/4

# After (patched qubes-usb-proxy-4.3.8-1.fc44.noarch):
LOCK_RELEASED_WHILE_ATTACHED_OK
SUMMARY_CONC_AFTER: failed=0/8
BOOT_RESULT cycle=1 attached=4/4 vm_lsusb=4/4
BOOT_RESULT cycle=2 attached=4/4 vm_lsusb=4/4
BOOT_RESULT cycle=3 attached=4/4 vm_lsusb=4/4
BOOT_RESULT cycle=4 attached=4/4 vm_lsusb=4/4
SUMMARY_BOOT_AFTER: failed=0/4
```

Tested on Qubes OS 4.3.2 (Xen `4.19.6`, dom0 and VM kernel `6.18.64-1.qubes.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch`, nested lab with KSM on at L0) by installing `qubes-usb-proxy-4.3.8-1.fc44.noarch.rpm` in the `fedora-44-xfce` template and running 8 concurrent 4-device attach rounds, 4 auto-attach VM boot cycles, and single-device attach/detach + non-blocking lock checks against 4 `dummy_hcd` USB devices in `sys-usb`, plus `TC_30_USBProxy_core3` (15 passed), `sh -n`, `black -l80 --check`, and `mypy`. Not tested with SuperSpeed (`ss`, `>= 5000` Mbps) physical USB 3.x devices (`dummy_hcd` uses high-speed `hs` ports; both hub types share the same `vhci_hcd` `status`/`attach` sysfs files under the lock). Raw logs: [proof record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8f2f55291b284aacf3805eb8ee6db022c2ce42d7/proofs/QubesOS__qubes-app-linux-usb-proxy__usb-import-port-lock-11120/README.md).

<details><summary>Before: stock qubes-usb-proxy-4.3.6-1.fc44.noarch (concurrent attach + auto-attach boots)</summary>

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

<details><summary>After + regression: patched qubes-usb-proxy-4.3.8-1.fc44.noarch RPM</summary>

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

<details><summary>Unit tests, linters, and RPM build check on main</summary>

```text
All done! ✨ 🍰 ✨
1 file would be left unchanged.
libvirt: XML-RPC error : Failed to connect socket to '/var/run/libvirt/virtxend-sock-ro': No such file or directory
qubesusbproxy.tests/TC_30_USBProxy_core3/test_010_on_qdb_change_multiple_assignments_including_full ... /work/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
ok
qubesusbproxy.tests/TC_30_USBProxy_core3/test_011_on_qdb_change_multiple_assignments_port_vs_dev ... ok
qubesusbproxy.tests/TC_30_USBProxy_core3/test_012_on_qdb_change_multiple_assignments_dev ... ok
qubesusbproxy.tests/TC_30_USBProxy_core3/test_013_on_qdb_change_two_fronts ... ok
qubesusbproxy.tests/TC_30_USBProxy_core3/test_014_failed_confirmation ... ok
qubesusbproxy.tests/TC_30_USBProxy_core3/test_015_successful_confirmation ... ok
qubesusbproxy.tests/TC_30_USBProxy_core3/test_016_on_qdb_change_ask ... ok
qubesusbproxy.tests/TC_30_USBProxy_core3/test_020_on_startup_multiple_assignments_including_full ... ok
qubesusbproxy.tests/TC_30_USBProxy_core3/test_021_on_startup_multiple_assignments_port_vs_dev ... ok
qubesusbproxy.tests/TC_30_USBProxy_core3/test_022_on_startup_multiple_assignments_dev ... ok
qubesusbproxy.tests/TC_30_USBProxy_core3/test_023_on_startup_already_attached ... ok
qubesusbproxy.tests/TC_30_USBProxy_core3/test_030_on_domain_shutdown_frontend ... ok
qubesusbproxy.tests/TC_30_USBProxy_core3/test_100_device_id_plus ... ok
qubesusbproxy.tests/TC_30_USBProxy_core3/test_101_device_id_plus_everywhere ... ok
qubesusbproxy.tests/TC_30_USBProxy_core3/test_102_device_id_qarg_roundtrip ... ok

----------------------------------------------------------------------
Ran 15 tests in 0.552s

OK
Success: no issues found in 4 source files
Building target platforms: noarch
Building for target noarch
setting SOURCE_DATE_EPOCH=1797120000
Executing(%mkbuilddir): /bin/sh -e /var/tmp/rpm-tmp.s7mHYi
Executing(%prep): /bin/sh -e /var/tmp/rpm-tmp.0VSMlh
+ umask 022
+ cd /tmp/rpmbuild/BUILD/qubes-usb-proxy-4.3.8-build
+ cd /tmp/rpmbuild/BUILD/qubes-usb-proxy-4.3.8-build
+ rm -rf qubes-usb-proxy-4.3.8
...
++ jobs -p
+ exit 0
'/tmp/rpmbuild/RPMS/noarch/qubes-usb-proxy-4.3.8-1.fc44.noarch.rpm' -> '/work/rpms/qubes-usb-proxy-4.3.8-1.fc44.noarch.rpm'
=== VERIFY BUILT RPM CONTAINS FLOCK FIX ===
fi

if [ "$speed" -ge 5 ]; then
    hub_type="ss"
else
    hub_type="hs"
fi
# Request that both IN and OUT be handled on a single (stdin) socket
kill -USR1 "$QREXEC_AGENT_PID" || exit 1

lockfile="$(dirname -- "$statefile")/usb-import.lock"
exec 9>"$lockfile"
flock 9 || exit 1
port=$(find_port "$hub_type")
attach "$port" "$devid" "$speed" || exit 1
exec 9>&-

echo "$port" >"$statefile"

# wait for device really being attached
wait_for_attached "$port"

# notify qubes.USBAttach service about successful connection
if [ -n "$SERVICE_ATTACH_PID" ]; then
    kill -HUP $SERVICE_ATTACH_PID
fi
```
</details>

Fixes QubesOS/qubes-issues#11120

Written with AI assistance.
