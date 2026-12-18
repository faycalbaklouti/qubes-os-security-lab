# Live `qvm-pci detach` does not work on Qubes OS 4.3

On Qubes OS 4.3.2, detaching a PCI device from a running qube fails for every kind of qube. For an HVM qube, `qvm-pci detach` exits 0 and prints nothing, but the device stays in the qube. sys-net and sys-usb are HVMs by default. For a PV qube with two PCI devices, detaching the second one unbinds the driver of the first one inside the qube, and then the request fails with `Got empty response from qubesd`. [live/](live/) lists the runs in order.

We found no security impact. The device stays with the qube that already had it, and libvirt refuses to give it to another qube while it is stuck. We also found no user report of the problem, so it is published here only. Three qubes-core-admin commits in [patch/](patch/) fix it.

## What happens

| Qube and action | Stock qubes-core-dom0 4.3.53 | With the fix |
|---|---|---|
| HVM `sys-net`, unassign + `qvm-pci detach` of one NIC | exit 0, NIC still in sys-net, qubesd logs `Device 00_06.0 already detached` | exit 1: `Cannot detach PCI device dom0:00_04.0 from running qube sys-net, restart the qube instead`; nothing changes |
| PV qube with two NICs, detach the second (guest `00:01.0`) | driver of the first NIC unbound (`e1000e 0000:00:00.0 eth0: removed PHC`), then `Got empty response from qubesd` (`UndefinedError: 'options' is undefined`); both NICs stay attached | exit 0; `00:01.0` is removed and `eth0` keeps its driver |
| PV qube, detach the last NIC | `Got empty response from qubesd`, NIC stays attached | exit 0, NIC removed |
| PV qube, restart with both NICs after the live detaches | not reached | starts, both NICs back, no `virtxend` restart needed |
| Detach when the device has no driver in the qube | `Got empty response from qubesd` | `Failed to detach PCI device ...: ... returned non-zero exit status 1.`; with the agent change below, exit 0 |
| Normal start of sys-net and of the PV qube | works | works |

The runs with the fix used the first two commits. The row for a device without a driver ran with all three ([live/18-after-fix-error-path.txt](live/18-after-fix-error-path.txt)).

## Why it happens

`qubes/ext/pci.py` looks up the address of the device inside the qube with `xl pci-list <xid>`. That source is wrong in both cases:

- For an HVM qube the list is always empty. Since Xen 4.13, libxl writes the PCI backend entries only for the stubdomain. That came with commit `83aa53f11094`, "libxl: do not attach xen-pciback to HVM domain, if stubdomain is in use". So `xl pci-list sys-net` prints nothing while `xl pci-list sys-net-dm` lists every NIC. The handler then logs "already detached" and returns success.
- For a PV qube, the `Vdev` column is the `vdevfn` of libxl, which Qubes never sets. So every device shows `00.0`. The service `qubes.DetachPciDevice` is then always told `00:00.0`. The real address inside the qube is in the record of xen-pciback itself, under `backend/pci/<xid>/0`. There `vdev-N` sits next to `dev-N`.

The libvirt detach call that follows renders `libvirt/devices/pci.xml` without `options`, which the template reads. So it fails with `'options' is undefined`. That has been the case since the template started reading `options` in 2017 (`402afa19`).

libxl itself cannot remove a PCI device from an HVM guest that has a stubdomain either. `do_pci_remove()` looks the device up with `libxl_device_pci_list()` on the HVM domain. It gets nothing and fails before it sends `device_del` to the device model. The output of `xl -vvv pci-detach` ends with `complete, rc=-3` ([live/02-libxl-pci-detach-vvv.txt](live/02-libxl-pci-detach-vvv.txt)). Sending `device_del` to the QEMU of the stubdomain by hand did not help. QEMU accepted it, but the guest never completed the eject, and the NIC stayed ([live/16-hvm-qmp-device-del-experiment.txt](live/16-hvm-qmp-device-del-experiment.txt)). So a live detach from an HVM qube needs more than a change to qubesd, and the fix refuses it with a clear error instead.

Once the PV detach goes through, the libxl driver of libvirt fails to release the device. It parses the detach XML on its own, without the default `xen` backend that it sets for whole domain definitions, and logs `pci backend driver type 'default' is not supported`. The device stays "in use by driver xenlight" until `virtxend` restarts, as live/12 and live/13 show. The second commit names the backend in the template, which avoids that.

## The fix

| Commit | Change |
|---|---|
| `pci: fix detaching a PCI device from a running qube` | Read the in-qube address from the xen-pciback record, refuse the detach when there is no record (HVM qube), pass `options={}` to the template. Replaces the `xl pci-list` call and its regex. |
| `pci: give libvirt the PCI backend in the device XML` | One line in `templates/libvirt/devices/pci.xml`: `<driver name="xen"/>`. |
| `pci: report a failed live detach as an error` | When the in-qube unbind or the libvirt call fails, log it without the stray argument that broke logging and raise a `QubesException` with the reason, so the client prints `Failed to detach PCI device dom0:00_06.0: Command 'qubes.DetachPciDevice' returned non-zero exit status 1.` instead of `Got empty response from qubesd`. |

All three apply to qubes-core-admin main at `d6f47cb4`. The fixes also apply cleanly to `release4.3`.

A related one-line change for qubes-core-agent-linux, in [patch/agent/](patch/agent/), makes `qubes.DetachPciDevice` exit 0 when the device has no driver in the qube. Without it, the service fails on the missing `driver/unbind` file, and qubesd refuses the detach, as live/17 and live/18 show.

## How it was tested

| | |
|---|---|
| System | Qubes OS 4.3.2 running nested under KVM with emulated VT-d (`virt_caps ... hvm_directio`) and four emulated e1000e NICs passed through. KSM was on at the KVM host, and nothing here depends on timing or memory |
| dom0 | `qubes-core-dom0-4.3.53-1.fc41`, `xen-hypervisor-4.19.6-7.fc41`, `xen-libs-4.19.6-7.fc41`, `libvirt-daemon-driver-libxl-10.5.0-3.fc41`, kernel 6.18.64 |
| Qubes used | `sys-net` (HVM, two NICs), a throwaway HVM app qube and a throwaway PV app qube with two NICs (both `fedora-44-xfce`) |
| How the fix was installed | the same changes applied to the installed 4.3.53 `pci.py` and `pci.xml` (sha256 before and after in the logs), then qubesd restarted; the shipped files were put back afterwards, and `rpm -V` shows only bytecode caches (`live/19`) |

The unit tests ran in the same dom0, in live/09, live/15, live/15b and live/18:

| | PCI device tests | qubesvm tests |
|---|---|---|
| `main`, unchanged | 24 OK | 9 errors or failures that also happen without the change in this environment (qdb and kernel tests) |
| the new tests of each commit, on the code before it | fail: `test_020` and `test_023` before commit 1, `test_020` before commit 2, `test_024` before commit 3 | the new libvirt XML tests fail before commit 2 |
| all three commits | 26 OK | the same 9 as unchanged `main` |

The suites are `qubes.tests.devices_pci` and `qubes.tests.vm.qubesvm`. The new qubesvm tests are `test_600_libvirt_xml_hvm_pcidev*`.

`black -l 80` (26.5.1) reports nothing on the changed files.

## Not covered

- Bare metal. The bare-metal Qubes hosts we have give their only NIC to dom0, so passing a device through would cut access to them. The cause is plain logic in libxl and qubesd and does not depend on hardware.
- A real USB controller in sys-usb. The test system has no USB controller to pass through, and the code path is the same for any PCI device.
- Live attach. qubes-core-dom0 4.3.53 refuses manual PCI attachment (`PCI devices cannot be attached manually`).
- Making a live detach from HVM qubes work. That needs a change in libxl and a working eject in the guest, see above.
- The agent change was tested by editing the service inside a running PV qube, whose root volume is discarded at shutdown, not by building a template package.

## Files

- [live/](live/): every run in order, each with the dom0 `boot_id` and the package versions at the top. live/11a shows the first run with an earlier patch that compared xenstore `bytes` with a `str`. This explains why the final patch encodes and decodes.
- [scripts/](scripts/): the exact scripts that produced the logs.
- [patch/](patch/): the three commits for qubes-core-admin `main`. [patch/agent/](patch/agent/) has the qubes-core-agent-linux commit, and `patch/pci-fix-4.3.53.diff` the change to `pci.py` as applied to the installed 4.3.53 file.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
