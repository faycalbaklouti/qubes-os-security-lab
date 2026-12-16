A non-hex character in an interface code from a USB qube breaks USB listing in dom0. Every qube with a USB assignment from that backend fails to start. Both persist until the USB qube writes a valid value or restarts.

Interface codes other than six lower-case hex digits now become unknown (`?******`). The device remains listed with its valid interfaces, and the qube starts.

The proposed `ProtocolError` handler catches non-hex values but misses length errors. Today an over-long value makes the client print "Invalid length of interfaces" and lose the device's vendor and product names. Short and upper-case codes, currently padded or accepted, also become unknown. The agent never writes them.

<details><summary><strong>Testing and verification</strong></summary>

I tested stock `qubes-usb-proxy-dom0-4.3.6-1` and a patched rebuild on bare-metal Qubes OS 4.3.2. Both runs used hand-written QubesDB entries in a throwaway backend qube. With `:zz0101:` on stock, `qvm-usb list` fails and the qube with the assignment stays Halted. With the fix, `qvm-usb list` shows `?******: Manuf Serial1` and the qube starts. Both packages list `:030101:` as `Keyboard: Manuf Serial1` and let the qube start. I didn't attach a physical USB device. Full logs: [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9692873ac8cb5625bd313dbb6c153b87dd694edb/proofs/QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339/README.md). Per-commit unit runs and the two unrelated core packages in the patched run: [addendum page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-app-linux-usb-proxy__66-commit-split/README.md).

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
