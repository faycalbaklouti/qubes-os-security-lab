`qvm-usb detach` failed because the cached attachment list named the frontend qube as the backend. A failed attach left the device listed as attached. A failed detach hid a still-attached device.

This restores fbe494a (reverted in 9d4e53d) with two fixes. The listed device now names the backend from the cache. dom0 sends the detach request there and reads the description from its QubesDB. The attach and detach handlers update the cache before calling qrexec. If the service exits with an error, they now restore the entry in the same port map.

<details><summary><strong>Testing and verification</strong></summary>

I tested on bare-metal Qubes OS 4.3.2 with two temporary Fedora 44 app qubes and a dummy_hcd USB mass-storage gadget in the backend. dom0 had the signed stock 4.3.6 package, then local builds of the cache commit alone and of this branch. With the cache commit alone, detach failed after a normal attach and after a qubesd restart. A failed attach left the device listed as attached. On this branch, normal attach and detach, detach after a qubesd restart and both failure cases match stock 4.3.6. All three new tests fail on 4591e95, the last commit before the revert. All 18 pass here. Reverting only the rollback makes both failure tests fail again. mypy passes. I tested one backend and one device, without the Devices Widget, and forced the failures by moving qubes.USBAttach away in the frontend and making qubes.USBDetach exit 1.

Full logs, scripts and the commits as patches: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9748b3acb1f8917407ff6a34e9a1871e0c724353/proofs/QubesOS__qubes-app-linux-usb-proxy__65-cache-review/README.md

</details>

<details><summary>Cache restored without fixes (76f979f)</summary>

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
