Commit `fbe494a2` passes the frontend `vm` instead of the USB backend VM to `Port(vm, port_id, 'usb')` in `on_device_list_attached()`. On `main` this breaks `qvm-usb detach` (the device stays in the frontend qube until it shuts down) and makes dom0 read attached-device descriptors from the frontend's `untrusted_qdb`.

Pass the USB backend domain to `Port()` instead. Released packages (4.3.6, tag `v4.3.8`) don't contain `fbe494a2`, so only `main` is affected.

Tested on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, `qubes-core-dom0-4.3.53`) with dom0 RPMs built from `main` (`4591e95c`) and from this branch, and a USB mass-storage device emulated in a throwaway backend qube (`dummy_hcd` + configfs gadget):

| dom0 package | attached device reported with backend | `qvm-usb detach` | detach after `qubesd` restart |
|---|---|---|---|
| released 4.3.6 | backend qube | works | works |
| `main` `4591e95c` | frontend qube | fails | fails |
| this PR | backend qube | works | works |

With `main`:

```text
$ qvm-usb detach e2e-b2b-front e2e-b2b-usb:1-1
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
rc=1
--- frontend sees: 1  (lsusb count of the stick in e2e-b2b-front)
```

Unit tests: the 2 new tests fail on `main` and pass with the fix; `TC_30_USBProxy_core3` passes 16/16; no new pylint or black issues. The GUI devices widget wasn't clicked; it uses the same admin API call as `qvm-usb detach`.

Fixes QubesOS/qubes-issues#11379

<details><summary>Before: dom0 RPM from main 4591e95c (detach fails)</summary>

```text
### run main-4591e95c 2026-12-12T15:13:00Z host=bare-metal-lab dom0 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 ksm_run=0
### qubes-usb-proxy-dom0-4.3.8-1.b2b.main.fc41.noarch qubes-core-dom0-4.3.53-1.fc41.noarch python3-qubesadmin-4.3.36-1.fc41.noarch  xen 4.19.6
### core3ext.py md5: 8f49469248c4acf1cb1ee4bf7fb9eb3b
$ qvm-usb list
e2e-b2b-usb:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  

## A. attach then detach
$ qvm-usb attach e2e-b2b-front e2e-b2b-usb:1-1
rc=0
$ python3 -c "for d in qubesadmin.Qubes().domains['e2e-b2b-front'].devices['usb'].get_attached_devices(): ..."
  get_attached_devices(e2e-b2b-front): backend_domain=e2e-b2b-front port_id=1-1 description='?******: unknown vendor unknown usb device'
$ qvm-usb detach e2e-b2b-front e2e-b2b-usb:1-1
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
rc=1
$ qvm-usb list
e2e-b2b-usb:1-1    USB_Storage: Linux Foundation Multifunction Composite Gadget  
--- frontend sees: 1  (lsusb count of the stick in e2e-b2b-front)
$ qvm-usb detach e2e-b2b-front    (detach all)
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
rc=1
--- frontend sees: 1

## B. device attached before qubesd restart, then detach
$ qvm-usb attach e2e-b2b-front e2e-b2b-usb:1-1
Error: "'Device e2e-b2b-usb:1-1:1d6b:0104:B2B-0001:u080650 already attached to e2e-b2b-front'"
rc=1
$ systemctl restart qubesd
$ python3 -c "for d in qubesadmin.Qubes().domains['e2e-b2b-front'].devices['usb'].get_attached_devices(): ..."
  get_attached_devices(e2e-b2b-front): backend_domain=e2e-b2b-front port_id=1-1 description='?******: unknown vendor unknown usb device'
$ qvm-usb detach e2e-b2b-front e2e-b2b-usb:1-1
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
rc=1
--- frontend sees: 1
(cleanup: stick still in frontend; qvm-shutdown --wait + qvm-start of the frontend)
--- after cleanup frontend sees: 0
### end main-4591e95c 2026-12-12T15:13:30Z
```

</details>

<details><summary>After: dom0 RPM from this branch a6c13960 (detach works)</summary>

```text
### run pr65-a6c13960 2026-12-12T15:13:37Z host=bare-metal-lab dom0 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 ksm_run=0
### qubes-usb-proxy-dom0-4.3.8-1.b2b.pr65.fc41.noarch qubes-core-dom0-4.3.53-1.fc41.noarch python3-qubesadmin-4.3.36-1.fc41.noarch  xen 4.19.6
### core3ext.py md5: 70a37fa5eb6f6a09ba3aa5d73714c84b
$ qvm-usb list
e2e-b2b-usb:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  

## A. attach then detach
$ qvm-usb attach e2e-b2b-front e2e-b2b-usb:1-1
rc=0
$ python3 -c "for d in qubesadmin.Qubes().domains['e2e-b2b-front'].devices['usb'].get_attached_devices(): ..."
  get_attached_devices(e2e-b2b-front): backend_domain=e2e-b2b-usb port_id=1-1 description='USB_Storage: Linux Foundation Multifunction Composite Gadget'
$ qvm-usb detach e2e-b2b-front e2e-b2b-usb:1-1
rc=0
$ qvm-usb list
e2e-b2b-usb:1-1  USB_Storage: Linux Foundation Multifunction Composite Gadget  
--- frontend sees: 0  (lsusb count of the stick in e2e-b2b-front)
$ qvm-usb detach e2e-b2b-front    (detach all)
rc=0
--- frontend sees: 0

## B. device attached before qubesd restart, then detach
$ qvm-usb attach e2e-b2b-front e2e-b2b-usb:1-1
rc=0
$ systemctl restart qubesd
$ python3 -c "for d in qubesadmin.Qubes().domains['e2e-b2b-front'].devices['usb'].get_attached_devices(): ..."
  get_attached_devices(e2e-b2b-front): backend_domain=e2e-b2b-usb port_id=1-1 description='USB_Storage: Linux Foundation Multifunction Composite Gadget'
$ qvm-usb detach e2e-b2b-front e2e-b2b-usb:1-1
rc=0
--- frontend sees: 0
--- after cleanup frontend sees: 0
### end pr65-a6c13960 2026-12-12T15:13:59Z
```

</details>

The released 4.3.6 run, build scripts and restore check are in the [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/380457208fb02256dd8d89a4223831e7483ef0f9/proofs/QubesOS__qubes-app-linux-usb-proxy__65/README.md).

Written with AI assistance.
