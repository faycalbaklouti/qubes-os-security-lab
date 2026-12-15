A USB qube that writes a non-hex `interfaces` value to QubesDB breaks `qvm-usb list` in dom0 and stops every qube with a USB assignment from that backend from starting (QubesOS/qubes-issues#11339). This makes the loader keep only values of six lower-case hex digits, the format the agent writes from udev's `ID_USB_INTERFACES`, and turn anything else into `DeviceInterface.unknown()` (`?******`), so the device is still listed and the qube still starts.

The issue suggests catching `ProtocolError` around the existing `_sanitize()` call. Checking the value with a regex, next to the other ones at the top of `core3ext.py`, gives the same result for broken values. It also maps upper-case and over-long values to unknown instead of to the "USB device" or "Invalid length" results they get today. Real devices never produce those.

Tested on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off in dom0) with `qubes-usb-proxy-dom0-4.3.6-1` and the same package rebuilt with this change. The backend is a throwaway qube that writes the QubesDB entries by hand:

```text
[e2e-u2v-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':zz0101:'

stock 4.3.6:
$ qvm-usb list
Error: Failed to list 'usb' devices, this device type either does not exist or you do not have access to it.
$ qvm-start e2e-u2v-fe
Error: Got empty response from qubesd. See journalctl in dom0 for details.
journal: qubesd[300335]: ERROR: vm.e2e-u2v-fe: Start failed: Invalid characters in interface encoding

with this change:
$ qvm-usb list
e2e-u2v-usb:1-1  ?******: Manuf Serial1
$ qvm-start e2e-u2v-fe
[exit 0]
```

With a well-formed `:030101:` value, both packages list the device as `Keyboard: Manuf Serial1` and start the qube with the assignment. The new test fails on `main` with `ProtocolError`, and `TC_30_USBProxy_core3` passes 16/16 with the change. The changed function is the same on `main`, `release4.3` and `v4.3.6`. Raw logs, build script and RPM checksums are in the [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9692873ac8cb5625bd313dbb6c153b87dd694edb/proofs/QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339/README.md).

Fixes QubesOS/qubes-issues#11339

<details><summary>Full bare-metal runs: stock 4.3.6, then this change (each starts with the normal-use check)</summary>

```text
host=bare-metal host 2 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 date=2026-12-12T16:30:09Z xen=4.19.6 dom0_kernel=6.18.66-2.qubes.fc41.x86_64 dom0_KSM_run=0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
##### EXP-U2-01: malformed /qubes-usb-devices/<port>/interfaces from a USB backend qube
### 1. well-formed interfaces value: device listed, qube with an auto-attach assignment starts (normal use)
[e2e-u2v-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':030101:'   (desc '1234:5678 Manuf Name Serial1')
$ qvm-usb list e2e-u2v-usb
e2e-u2v-usb:1-1  Keyboard: Manuf Serial1  
[exit 0]
$ qvm-usb assign e2e-u2v-fe e2e-u2v-usb:1-1
[exit 0]
$ qvm-start e2e-u2v-fe
[exit 0]
$ qvm-ls --raw-data --fields name,state e2e-u2v-fe
e2e-u2v-fe|Running
[exit 0]
### 2. backend writes a non-hex interfaces value
[e2e-u2v-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':zz0101:'   (desc '1234:5678 Manuf Name Serial1')
$ qvm-usb list
Error: Failed to list 'usb' devices, this device type either does not exist or you do not have access to it.
[exit 1]
$ qvm-usb list e2e-u2v-usb
Error: Failed to list 'usb' devices, this device type either does not exist or you do not have access to it.
[exit 1]
$ qvm-start e2e-u2v-fe
Error: Got empty response from qubesd. See journalctl in dom0 for details.
[exit 1]
$ qvm-ls --raw-data --fields name,state e2e-u2v-fe
e2e-u2v-fe|Halted
[exit 0]
### 3. upper-case and over-long values (listing only)
[e2e-u2v-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':E00101:'   (desc '1234:5678 Manuf Name Serial1')
$ qvm-usb list e2e-u2v-usb
e2e-u2v-usb:1-1  USB device: Manuf Serial1  
[exit 0]
[e2e-u2v-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':03010100:'   (desc '1234:5678 Manuf Name Serial1')
$ qvm-usb list e2e-u2v-usb
Invalid length of interfaces='u03010100' (is 9, expected multiple of 7)
e2e-u2v-usb:1-1  ?******: unknown vendor unknown usb device  
[exit 0]
### qubesd journal for this test
    Dec 12 16:30:18 bare-metal host 2 qubesd[300335]: Traceback (most recent call last):
    Dec 12 16:30:18 bare-metal host 2 qubesd[300335]: Traceback (most recent call last):
    Dec 12 16:30:24 bare-metal host 2 qubesd[300335]: WARNING: protocol error for call b'admin.vm.device.usb.Available'+b'' (b'dom0' → b'e2e-u2v-usb') with payload of 0 bytes
    Dec 12 16:30:24 bare-metal host 2 qubesd[300335]: WARNING: protocol error for call b'admin.vm.device.usb.Available'+b'' (b'dom0' → b'e2e-u2v-usb') with payload of 0 bytes
    Dec 12 16:30:31 bare-metal host 2 qubesd[300335]: ERROR: vm.e2e-u2v-fe: Start failed: Invalid characters in interface encoding
    Dec 12 16:30:32 bare-metal host 2 qubesd[300335]: WARNING: protocol error for call b'admin.vm.Start'+b'' (b'dom0' → b'e2e-u2v-fe') with payload of 0 bytes
    Dec 12 16:30:37 bare-metal host 2 qubesd[300335]: interface_encoding='03010100' is too long (is 8, expected max. 6) for given devclass='usb'
### cleanup
[e2e-u2v-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':030101:'   (desc '1234:5678 Manuf Name Serial1')
$ qvm-usb list e2e-u2v-usb
[exit 0]

host=bare-metal host 2 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 date=2026-12-12T16:30:48Z xen=4.19.6 dom0_kernel=6.18.66-2.qubes.fc41.x86_64 dom0_KSM_run=0
qubes-core-dom0-4.3.53-1.u2vcore.fc41.noarch
qubes-usb-proxy-dom0-4.3.6-1.u2vusb.fc41.noarch
python3-qubesadmin-4.3.36-1.u2vcli.fc41.noarch
qubes-core-admin-client-4.3.36-1.u2vcli.fc41.noarch
##### EXP-U2-01: malformed /qubes-usb-devices/<port>/interfaces from a USB backend qube
### 1. well-formed interfaces value: device listed, qube with an auto-attach assignment starts (normal use)
[e2e-u2v-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':030101:'   (desc '1234:5678 Manuf Name Serial1')
$ qvm-usb list e2e-u2v-usb
e2e-u2v-usb:1-1  Keyboard: Manuf Serial1  
[exit 0]
$ qvm-usb assign e2e-u2v-fe e2e-u2v-usb:1-1
[exit 0]
$ qvm-start e2e-u2v-fe
[exit 0]
$ qvm-ls --raw-data --fields name,state e2e-u2v-fe
e2e-u2v-fe|Running
[exit 0]
### 2. backend writes a non-hex interfaces value
[e2e-u2v-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':zz0101:'   (desc '1234:5678 Manuf Name Serial1')
$ qvm-usb list
e2e-u2v-usb:1-1  ?******: Manuf Serial1  
[exit 0]
$ qvm-usb list e2e-u2v-usb
e2e-u2v-usb:1-1  ?******: Manuf Serial1  
[exit 0]
$ qvm-start e2e-u2v-fe
[exit 0]
$ qvm-ls --raw-data --fields name,state e2e-u2v-fe
e2e-u2v-fe|Running
[exit 0]
### 3. upper-case and over-long values (listing only)
[e2e-u2v-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':E00101:'   (desc '1234:5678 Manuf Name Serial1')
$ qvm-usb list e2e-u2v-usb
e2e-u2v-usb:1-1  ?******: Manuf Serial1  
[exit 0]
[e2e-u2v-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':03010100:'   (desc '1234:5678 Manuf Name Serial1')
$ qvm-usb list e2e-u2v-usb
e2e-u2v-usb:1-1  ?******: Manuf Serial1  
[exit 0]
### qubesd journal for this test
    Dec 12 16:30:57 bare-metal host 2 qubesd[331403]: Traceback (most recent call last):
    Dec 12 16:30:57 bare-metal host 2 qubesd[331403]: Traceback (most recent call last):
### cleanup
[e2e-u2v-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':030101:'   (desc '1234:5678 Manuf Name Serial1')
$ qvm-usb list e2e-u2v-usb
[exit 0]
```

The two `Traceback` lines in both journal extracts are the failed `qubes.USBAttach` of the fake device (no real USB device is behind the QubesDB entry).

</details>

<details><summary>Unit tests: new test on main, then with this change</summary>

```text
--- new test on unpatched main 4591e95
tree: qubes-app-linux-usb-proxy u2v-main e7cf1bd on upstream main 4591e95
$ python3 -m unittest -v qubesusbproxy.tests -k test_090
    DeviceInterface(
    ~~~~~~~~~~~~~~~^
        self._sanitize(ifc, safe_chars=string.hexdigits), devclass="usb"
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
  File "/root/e2e/exp-u2-ver/src/qubes-core-admin/qubes/device_protocol.py", line 759, in __init__
    raise ProtocolError("Invalid characters in interface encoding")
qubes.exc.ProtocolError: Invalid characters in interface encoding

======================================================================
FAIL: qubesusbproxy.tests/TC_30_USBProxy_core3/test_090_invalid_interfaces
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/root/e2e/exp-u2-ver/src/qubes-core-admin/qubes/tests/__init__.py", line 596, in cleanup_loop
    self.loop.run_until_complete(
    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~^
        asyncio.wait_for(libvirt_event_impl.drain(), timeout=30)
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    )
    ^
  File "/usr/lib64/python3.13/asyncio/base_events.py", line 725, in run_until_complete
    return future.result()
           ~~~~~~~~~~~~~^^
  File "/usr/lib64/python3.13/asyncio/tasks.py", line 507, in wait_for
    return await fut
           ^^^^^^^^^
  File "/usr/lib64/python3.13/site-packages/libvirtaio.py", line 345, in drain
    assert self._finished is None
           ^^^^^^^^^^^^^^^^^^^^^^
AssertionError

======================================================================
FAIL: qubesusbproxy.tests/TC_30_USBProxy_core3/test_090_invalid_interfaces
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/root/e2e/exp-u2-ver/src/qubes-core-admin/qubes/tests/__init__.py", line 577, in cleanup_gc
    assert not leaked
           ^^^^^^^^^^
AssertionError

----------------------------------------------------------------------
Ran 2 tests in 30.695s

FAILED (failures=9, errors=1)

--- with this change
tree: qubes-app-linux-usb-proxy u2v-main e7cf1bd on upstream main 4591e95
$ python3 -m unittest qubesusbproxy.tests.TC_30_USBProxy_core3
/root/e2e/exp-u2-ver/src/qubes-core-admin/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
  self.loop = asyncio.get_event_loop()
................
----------------------------------------------------------------------
Ran 16 tests in 0.638s

OK
```

</details>

Written with AI assistance.
