Restore fbe494a "Query attachments from cache" (reverted on main in 9d4e53d) with two fixes, as agreed with ben-grande.

With the cache commit alone, `qvm-usb detach` failed because the listed device named the frontend qube as its backend. A failed attach left the device listed as attached. A failed detach hid the still-attached device, preventing another detach.

The listed device now uses the cache entry's backend qube for detach and reads its description from that qube's QubesDB. The attach and detach handlers update the cache before calling qrexec and now restore the entry in the same port map if the call fails.

I see no other gaps: domain-shutdown clears entries before deletion, domain-load rebuilds the cache after a qubesd restart, and QubesDB reports plug, unplug and port reuse.

<details><summary><strong>Testing and verification</strong></summary>

I tested on bare-metal Qubes OS 4.3.2 with two throwaway Fedora 44 AppVMs and a dummy_hcd USB mass-storage gadget in the backend. dom0 had the signed stock 4.3.6 package, then local builds of the cache commit alone and of this branch. With the cache commit alone, detach was refused after a normal attach, after a qubesd restart and after a failed detach, and a failed attach left the device listed as attached. All four cases match stock 4.3.6 on this branch. The three new tests fail on the reverted cache code. All 18 pass here, and mypy is clean. Reverting either fix breaks two new tests. I tested one backend and one device, without clicking the GUI widget. I forced failures by moving qubes.USBAttach away in the frontend and making qubes.USBDetach exit 1.

Full logs, scripts and the commits as patches: PROOF_URL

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
--- devices listed as attached to work
  backend_domain=work port_id=1-1
--- failed detach (qubes.USBDetach exits 1), then detach again with it restored
$ qvm-usb detach work sys-usb:1-1
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
$ qvm-usb detach work sys-usb:1-1
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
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
--- failed attach (qubes.USBAttach moved away in work)
$ qvm-usb attach work sys-usb:1-1
Error: qubes-usb-proxy not installed in the VM
--- devices listed as attached to work
  0 attached
--- failed detach (qubes.USBDetach exits 1), then detach again with it restored
$ qvm-usb detach work sys-usb:1-1
Error: Device detach failed:
--- devices listed as attached to work
  backend_domain=sys-usb port_id=1-1
$ qvm-usb detach work sys-usb:1-1
rc=0
```

</details>

<details><summary>Unit tests</summary>

```
--- new tests on the reverted cache code 4591e95
$ python3 -m unittest -v qubesusbproxy.tests.TC_30_USBProxy_core3
qubesusbproxy.core3ext.QubesUSBException: Device sys-usb:1-1 not connected to VM front-vm
AssertionError: Lists differ: [(front-vm+1-1:0000:0000::?******, {})] != []
AssertionError: Lists differ: [front-vm+1-1] != [sys-usb+1-1]
FAILED (failures=2, errors=1)

--- with this PR
Ran 18 tests in 0.757s
OK
```

</details>

Related to QubesOS/qubes-issues#11379

Written with AI assistance: Claude Opus 5.5 reviewed the cache code, wrote the two fixes and the tests and ran them in unit tests and on bare-metal Qubes OS 4.3.2, Claude Fable 5.1 wrote this text, and GPT 6.3 Astra reviewed the code and the text, with nothing checked by hand.
