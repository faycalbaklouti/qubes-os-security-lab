`qvm-usb detach` failed because the cached attachment list named the frontend qube as the backend. A failed attach left the device listed as attached. A failed detach hid a still-attached device.

The first commit reverts 9d4e53d to restore fbe494a unchanged. Two fixes follow. The device now lists the cached backend, where dom0 sends the detach request and reads the description from QubesDB. The attach and detach handlers update the cache before calling qrexec and now restore the entry in the same port map if the service fails.

<details><summary><strong>Testing and verification</strong></summary>

I tested on bare-metal Qubes OS 4.3.2 with two temporary Fedora 44 app qubes and a dummy_hcd USB mass-storage gadget in the backend. dom0 ran signed stock 4.3.6, then local builds of the cache commit alone and this branch. With the cache commit alone, detach failed after a normal attach and after a qubesd restart. A failed attach left the device listed as attached. This branch matches stock 4.3.6 on normal attach and detach, detach after a qubesd restart and both failures. All three new tests fail on 4591e95 (just before the revert). All 18 pass here. Reverting only the rollback makes both failure tests fail again. mypy passes. I tested one backend and one device without the Devices Widget. To force failures, I moved qubes.USBAttach away in the frontend and made qubes.USBDetach exit 1.

Full logs, scripts and the commits as patches: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a785a52e3d25b93e07bd5a7cc00acddafb665cf7/proofs/QubesOS__qubes-app-linux-usb-proxy__65-cache-review/README.md

</details>

<details><summary>Cache restored without fixes (first commit only)</summary>

```
$ qvm-usb attach work sys-usb:1-1
rc=0
$ qvm-usb detach work sys-usb:1-1
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
rc=1
--- failed attach (qubes.USBAttach moved away in work)
$ qvm-usb attach work sys-usb:1-1
Error: qubes-usb-proxy not installed in the VM
>>> list(app.domains['work'].devices['usb'].get_attached_devices())
  1 attached
  backend_domain=work port_id=1-1
```

</details>

<details><summary>With this PR</summary>

```
$ qvm-usb attach work sys-usb:1-1
rc=0
$ qvm-usb list sys-usb
sys-usb:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  work (attached)
$ qvm-usb detach work sys-usb:1-1
rc=0
--- attach, restart qubesd, detach
$ qvm-usb attach work sys-usb:1-1
rc=0
$ systemctl restart qubesd
$ qvm-usb detach work sys-usb:1-1
rc=0
--- failed attach (qubes.USBAttach moved away in work)
$ qvm-usb attach work sys-usb:1-1
Error: qubes-usb-proxy not installed in the VM
>>> list(app.domains['work'].devices['usb'].get_attached_devices())
  0 attached
--- failed detach (qubes.USBDetach exits 1), then detach again with it restored
$ qvm-usb detach work sys-usb:1-1
Error: Device detach failed:
>>> list(app.domains['work'].devices['usb'].get_attached_devices())
  1 attached
  backend_domain=sys-usb port_id=1-1
$ qvm-usb detach work sys-usb:1-1
rc=0
```

</details>

<details><summary>Unit tests</summary>

```
--- new tests on 4591e95 (cache, no fixes)
$ python3 -m unittest -v qubesusbproxy.tests.TC_30_USBProxy_core3
qubesusbproxy.core3ext.QubesUSBException: Device sys-usb:1-1 not connected to VM front-vm
FAILED (failures=2, errors=1)

--- this branch with only the rollback fix reverted
FAIL: qubesusbproxy.tests/TC_30_USBProxy_core3/test_032_failed_attach_not_listed
AssertionError: Lists differ: [(sys-usb+1-1:1a0a:badd:Device:uffff00u020600u0a0000, {})] != []
FAIL: qubesusbproxy.tests/TC_30_USBProxy_core3/test_033_failed_detach_still_listed
AssertionError: Lists differ: [] != [sys-usb+1-1]

--- this branch
Ran 18 tests in 0.757s
OK
```

</details>

Related to QubesOS/qubes-issues#11379

Written with AI assistance: Claude Opus 5.5 wrote and tested the fixes on Qubes OS, Claude Fable 5.1 drafted this text, and GPT 6.3 Astra reviewed both, with nothing checked by hand.
