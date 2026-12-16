If a USB qube reports a device interface code with a non-hex character, listing USB devices in dom0 fails. Every qube with a USB assignment from that backend also fails to start. This lasts until the USB qube writes a valid value again or is restarted.

With this change, an interface code that isn't exactly six lower-case hex digits is treated as the unknown interface (`?******`). The device is still listed and the qube still starts. Valid interfaces of the same device are kept.

The issue suggests catching `ProtocolError` instead. That gives the same result for non-hex values, but it doesn't check the length. Today an over-long value makes the client print "Invalid length of interfaces" and lose the device's vendor and product names. The regex check also turns short and upper-case codes into the unknown interface, while today they are padded or accepted. The agent never writes them.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with the stock `qubes-usb-proxy-dom0-4.3.6-1` and with the same package rebuilt with this change. In both runs, a throwaway backend qube wrote the QubesDB entries by hand. With `:zz0101:`, the stock package fails `qvm-usb list` and the qube with the assignment stays Halted. With the change, the device is listed as `?******: Manuf Serial1` and the qube starts, and a valid `:030101:` is listed as `Keyboard: Manuf Serial1` and the qube starts with both packages. I didn't attach a physical USB device. The full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9692873ac8cb5625bd313dbb6c153b87dd694edb/proofs/QubesOS__qubes-app-linux-usb-proxy__malformed-interfaces-11339/README.md). The per-commit unit runs and the two unrelated core packages in the patched run are on the [addendum page](ADDENDUM_URL).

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
