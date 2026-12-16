A non-hex character in an interface code reported by a USB qube breaks USB device listing in dom0. Every qube with a USB assignment from that backend also fails to start. Both failures persist until the USB qube writes a valid value or restarts.

Interface codes other than six lower-case hex digits now become unknown (`?******`). The device remains listed with its valid interfaces, and the qube starts.

Catching `ProtocolError` as suggested in the issue also handles non-hex values but misses length errors. Today an over-long value makes the client print "Invalid length of interfaces" and lose the device's vendor and product names. Short and upper-case codes, currently padded or accepted, also become unknown. The agent never writes them.

<details><summary><strong>Testing and verification</strong></summary>

I tested stock `qubes-usb-proxy-dom0-4.3.6-1` and a patched rebuild on bare-metal Qubes OS 4.3.2. In both runs, a throwaway backend qube wrote the QubesDB entries by hand. With `:zz0101:`, the stock package fails `qvm-usb list` and the qube with the assignment stays Halted. With the fix, the device appears as `?******: Manuf Serial1` and the qube starts. Both packages list `:030101:` as `Keyboard: Manuf Serial1` and let the qube start. I didn't attach a physical USB device. The full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9692873ac8cb5625bd313dbb6c153b87dd694edb/proofs/QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339/README.md). The per-commit unit runs and the two unrelated core packages in the patched run are on the [addendum page](ADDENDUM_URL).

</details>

<details><summary>Stock qubes-usb-proxy-dom0 4.3.6</summary>

```
[test-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':030101:'
$ qvm-usb list test-usb
test-usb:1-1  Keyboard: Manuf Serial1
[test-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':zz0101:'
$ qvm-usb list
Error: Failed to list 'usb' devices, this device type either does not exist or you do not have access to it.
$ qvm-start test-front
Error: Got empty response from qubesd. See journalctl in dom0 for details.
qubesd: ERROR: vm.test-front: Start failed: Invalid characters in interface encoding
```

</details>

<details><summary>With this change</summary>

```
[test-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':030101:'
$ qvm-usb list test-usb
test-usb:1-1  Keyboard: Manuf Serial1
[test-usb]# qubesdb-write /qubes-usb-devices/1-1/interfaces ':zz0101:'
$ qvm-usb list
test-usb:1-1  ?******: Manuf Serial1
$ qvm-start test-front
[exit 0]
```

</details>

<details><summary>Unit test</summary>

```
--- new test on unpatched main 4591e95
$ python3 -m unittest -v qubesusbproxy.tests -k test_090
qubes.exc.ProtocolError: Invalid characters in interface encoding
FAIL: qubesusbproxy.tests/TC_30_USBProxy_core3/test_090_invalid_interfaces

--- with this change
$ python3 -m unittest qubesusbproxy.tests.TC_30_USBProxy_core3
Ran 16 tests in 0.638s
OK
```

</details>

Fixes QubesOS/qubes-issues#11339

Written with AI assistance: AI models reproduced the bug, wrote the fix, test and text, and ran the tests, with nothing checked by hand.
