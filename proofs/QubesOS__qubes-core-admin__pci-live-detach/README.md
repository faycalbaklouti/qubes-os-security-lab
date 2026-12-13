# Live `qvm-pci detach` does not work on Qubes OS 4.3

On Qubes OS 4.3.2, detaching a PCI device from a running qube fails for every kind of qube. For an HVM qube (sys-net and sys-usb are HVM by default) `qvm-pci detach` exits 0 and prints nothing, but the device stays in the qube. For a PV qube with two PCI devices, detaching the second one unbinds the driver of the first one inside the qube, and then the request fails with `Got empty response from qubesd`.

We found no security impact. The device stays with the qube that already had it, and libvirt refuses to give it to another qube while it is stuck. We also found no user report of the problem, so it is published here only. Three small qubes-core-admin commits fix it; they are in `patch/`.

## What happens

| Qube and action | Stock qubes-core-dom0 4.3.53 | With the two commits |
|---|---|---|
| HVM `sys-net`, unassign + `qvm-pci detach` of one NIC | exit 0, NIC still in sys-net, qubesd logs `Device 00_06.0 already detached` | exit 1: `Cannot detach PCI device dom0:00_04.0 from running qube sys-net, restart the qube instead`; nothing changes |
| PV qube with two NICs, detach the second (guest `00:01.0`) | driver of the first NIC unbound (`e1000e 0000:00:00.0 eth0: removed PHC`), then `Got empty response from qubesd` (`UndefinedError: 'options' is undefined`); both NICs stay attached | exit 0; `00:01.0` is removed and `eth0` keeps its driver |
| PV qube, detach the last NIC | `Got empty response from qubesd`, NIC stays attached | exit 0, NIC removed |
| PV qube, restart with both NICs after the live detaches | not reached | starts, both NICs back, no `virtxend` restart needed |
| Detach when the device has no driver in the qube | `Got empty response from qubesd` | `Failed to detach PCI device ...: ... returned non-zero exit status 1.`; with the agent change below, exit 0 |
| Normal start of sys-net and of the PV qube | works | works |

## Why it happens

`qubes/ext/pci.py` looks up the in-qube address of the device with `xl pci-list <xid>`. That is the wrong source in both cases Qubes uses:

- For an HVM qube the list is always empty. Since Xen 4.13 (commit `83aa53f11094`, "libxl: do not attach xen-pciback to HVM domain, if stubdomain is in use") libxl writes the PCI backend entries only for the stubdomain, so `xl pci-list sys-net` prints nothing while `xl pci-list sys-net-dm` lists every NIC. The handler then logs "already detached" and returns success.
- For a PV qube the `Vdev` column is libxl's `vdevfn`, which Qubes never sets, so every device shows `00.0` and `qubes.DetachPciDevice` is always told `00:00.0`. The real in-qube address is in xen-pciback's own record (`vdev-N` next to `dev-N` in `backend/pci/<xid>/0`).

The libvirt detach call that follows renders `libvirt/devices/pci.xml` without `options`, which the template reads, so it fails with `'options' is undefined`. This has been the case since the template started reading `options` in 2017 (`402afa19`).

libxl itself cannot remove a PCI device from an HVM guest that has a stubdomain either. `do_pci_remove()` looks the device up with `libxl_device_pci_list()` on the HVM domain, gets nothing and fails before it sends `device_del` to the device model (`xl -vvv pci-detach` ends with `complete, rc=-3`, see `live/02-libxl-pci-detach-vvv.txt`). Sending `device_del` to the stubdomain's QEMU by hand did not help: QEMU accepted it, but the guest never completed the eject and the NIC stayed (`live/16-hvm-qmp-device-del-experiment.txt`). So live detach from an HVM qube needs more than a qubesd change, and the fix refuses it with a clear error instead.

Once the PV detach goes through, libvirt's libxl driver fails to release the device: it parses the detach XML on its own, without the default `xen` backend that it sets for whole domain definitions, and logs `pci backend driver type 'default' is not supported`. The device stays "in use by driver xenlight" until `virtxend` restarts (`live/12` and `live/13`). The second commit names the backend in the template, which avoids that.

## The fix

| Commit | Change |
|---|---|
| `pci: fix detaching a PCI device from a running qube` | Read the in-qube address from the xen-pciback record, refuse the detach when there is no record (HVM qube), pass `options={}` to the template. Replaces the `xl pci-list` call and its regex. |
| `pci: give libvirt the PCI backend in the device XML` | One line in `templates/libvirt/devices/pci.xml`: `<driver name="xen"/>`. |
| `pci: report a failed live detach as an error` | When the in-qube unbind or the libvirt call fails, log it without the stray argument that broke logging and raise a `QubesException` with the reason, so the client prints `Failed to detach PCI device dom0:00_06.0: Command 'qubes.DetachPciDevice' returned non-zero exit status 1.` instead of `Got empty response from qubesd`. |

All three apply to qubes-core-admin `main` (`d6f47cb4`); the non-test parts also apply cleanly to `release4.3`.

A related one-line change for qubes-core-agent-linux (`patch/agent/`) makes `qubes.DetachPciDevice` exit 0 when the device has no driver in the qube. Without it, the service fails on the missing `driver/unbind` file and qubesd refuses the detach (`live/17`, `live/18`).

## How it was tested

| | |
|---|---|
| System | Qubes OS 4.3.2 in a nested lab under KVM with emulated VT-d (`virt_caps ... hvm_directio`) and four emulated e1000e NICs passed through. KSM was on at the outer host. |
| dom0 | `qubes-core-dom0-4.3.53-1.fc41`, `xen-hypervisor-4.19.6-7.fc41`, `xen-libs-4.19.6-7.fc41`, `libvirt-daemon-driver-libxl-10.5.0-3.fc41`, kernel 6.18.64 |
| Qubes used | `sys-net` (HVM, two NICs), a throwaway HVM AppVM and a throwaway PV AppVM with two NICs (both `fedora-44-xfce`) |
| How the fix was installed | the same changes applied to the installed 4.3.53 `pci.py` and `pci.xml` (sha256 before and after in the logs), qubesd restarted; the shipped files were restored afterwards and `rpm -V` shows only bytecode caches (`live/19`) |

Unit tests, run in the same dom0 (`live/09`, `live/15`, `live/15b`, `live/18`):

| | `qubes.tests.devices_pci` | `qubes.tests.vm.qubesvm` |
|---|---|---|
| main, unchanged | 24 OK | 9 errors/failures that also happen without the change in this environment (qdb and kernel tests) |
| each commit's new tests on the code before it | fail: `test_020` and `test_023` before commit 1, `test_020` before commit 2, `test_024` before commit 3 | `test_600_libvirt_xml_hvm_pcidev*` fail before commit 2 |
| all three commits | 26 OK | same 9 as unchanged main |

`black -l 80` (26.5.1) reports nothing on the changed files.

## Not covered

- Bare metal. The bare-metal Qubes hosts we have give their only NIC to dom0, so passing a device through would cut access to them. The root cause is plain libxl and qubesd logic and does not depend on hardware.
- A real USB controller in sys-usb. The lab has no USB controller to pass through; the code path is the same for any PCI device.
- Live attach. qubes-core-dom0 4.3.53 refuses manual PCI attach (`PCI devices cannot be attached manually`), so it was not exercised.
- Making live detach from HVM qubes work. That needs a libxl change and a working guest-side eject, see above.
- The agent change was tested by editing the service inside a running PV qube (its root volume is discarded at shutdown), not by building a template package.

## Files

- `live/`: every run in order, each with the dom0 `boot_id` and package versions at the top. `live/11a` is the first after-run of an earlier version of the patch that compared the `bytes` returned by xenstore with a `str`; it is kept because it shows why the final patch encodes and decodes.
- `scripts/`: the exact scripts that produced the logs.
- `patch/`: the three commits for qubes-core-admin `main`, `patch/agent/` the qubes-core-agent-linux commit, and `patch/pci-fix-4.3.53.diff` the `pci.py` change as applied to the installed 4.3.53 file.
