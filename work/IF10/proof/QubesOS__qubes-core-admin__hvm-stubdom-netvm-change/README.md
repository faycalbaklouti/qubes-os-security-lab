# qubes-core-admin: refuse a netvm change while an HVM's emulated network card is in use

Related to QubesOS/qubes-issues#6829. Commit `4d7b3a58` on qubes-core-admin `main` `d6f47cb4` (also cherry-picks cleanly onto `release4.3` `d092db8b` and onto `v4.3.53`).

## What breaks

A running HVM whose guest has no Xen PV network driver (for example Windows without the Qubes Windows Tools network driver) keeps sending its traffic through its old netvm after `qvm-prefs <qube> netvm` is changed, even after netvm is set to none. The change succeeds and the property shows the new value.

The guest uses its emulated network card. That card is backed by a vif of the device-model stubdomain, which libxl creates as a copy of the guest's NIC when the domain is built (`libxl_dm.c`, `dm_config->nics`). A netvm change detaches and re-attaches only the guest's own PV vif through libvirt; nothing touches the stubdomain's vif. The old net qube keeps the qube's antispoofing entry, route and `qubes-forward` rule, so it keeps forwarding.

## What the change does

`on_property_pre_set_netvm` refuses the change while the qube's stubdomain still has a vif (`/local/domain/<stubdom>/device/vif` in xenstore), with `QubesVMNotHaltedError`: "Cannot change netvm of running qube X: its emulated network card would stay connected to the old netvm". The stubdomain removes that vif itself when the guest's PV drivers unplug the emulated card (`qemu-ifdown` in qubes-vmm-xen-stubdom-linux, on QEMU's `DEVICE_DELETED nic0`), so HVMs with PV network drivers keep changing netvm while running. Setting the same netvm again is still allowed. A change of the global `default_netvm` fires the same event for every qube that uses the default, so it is refused too while such a qube runs on the default netvm.

## Environment

Nested Qubes OS 4.3.2 lab under KVM (KSM on at L0; no timing claims). dom0 boot_id `b4929fd1-61e5-4453-8f30-363265249253`, dom0 kernel 6.18.64-1, Xen 4.19.6 (`xen-runtime-4.19.6-7`, the current security-testing build), `xen-hvm-stubdom-linux-4.3.4-1`, `libvirt-daemon-driver-libxl-10.5.0-3`. Stock `qubes-core-dom0-4.3.53-1` (current stable; signed package from yum.qubes-os.org) against `qubes-core-dom0-4.3.53-2.if10`, built with `rpmbuild` from tag `v4.3.53` plus this commit only.

The test HVM runs the Fedora 44 template with the default VM kernel and `kernelopts` `xen_emul_unplug=ide-disks module_blacklist=xen_netfront`. The guest then has only the emulated rtl8139 card (`8139cp`), its PV vif frontend never connects (state 1), and it takes its address from the stubdomain's DHCP server, the way an OS without PV drivers does (`logs/guest-without-pv-nic.log`). `test-fwa` and `test-fwb` are two net qubes (`provides_network`) behind sys-net. The guest sends one UDP datagram to <public-ip>:9999 per second and fetches `http://<public-ip>/` every second iteration. Each tcpdump window starts after the step before it has finished, so every packet in a window was sent after that step.

## Result

| Step on the running HVM (`test-hvm`) | stock 4.3.53-1 | with the change |
|---|---|---|
| `qvm-prefs test-hvm netvm test-fwb` | exit 0, `netvm` = test-fwb, stubdomain vif still on test-fwa; next 20 s: 116 HVM packets in test-fwa, 0 in test-fwb | exit 1, `Cannot change netvm of running qube test-hvm: its emulated network card would stay connected to the old netvm`; `netvm` = test-fwa; 83 in test-fwa, 0 in test-fwb |
| `qvm-prefs test-hvm netvm ''` | exit 0, `netvm` empty, stubdomain vif still on test-fwa; 78 in test-fwa, 0 in test-fwb; guest `curl http://<public-ip>/` still 301 | exit 1, same message; `netvm` = test-fwa; 107 in test-fwa, 0 in test-fwb |
| shut down, `netvm test-fwb`, start | 0 in test-fwa, 118 in test-fwb | 0 in test-fwa, 117 in test-fwb |

Counts are tcpdump lines in that net qube that carry the HVM address 10.137.0.25: the UDP packets to <public-ip> and the HTTP packets to and from <public-ip>, all on the stubdomain's vif (the net qube's masquerading replaces the address on its uplink). After the stock steps, test-fwa still had the qube's antispoof entry, route and `qubes-forward` rule on the stubdomain's vif (`logs/run-before-stock.log`, "net qube state"). Raw output of every window is in `captures/`.

## Regression

| Check | stock | with the change |
|---|---|---|
| PVH qube: test-fwa → test-fwb → none → test-fwa while running | exit 0 each; 15 s after the switch to test-fwb: 0 UDP packets in test-fwa, 30 in test-fwb; curl 301, 000, 301 | the same |
| HVM with PV network driver (its stubdomain's `device/vif` is empty), traffic loop started before each change | exit 0 each; test-fwa/test-fwb windows 30/0, 0/30, 0/0, 28/0 | exit 0 each; 30/0, 0/30, 0/0, 30/0 |
| Set the netvm the emulated-NIC HVM already uses (sys-firewall, its default) | exit 0 | exit 0 |
| `qubes-prefs default_netvm test-fwb` while the emulated-NIC HVM runs on the default netvm | exit 0; the qube's `netvm` becomes test-fwb, its stubdomain vif stays on sys-firewall | exit 1 with the same message; `default_netvm` stays sys-firewall |

In the first regression run (`logs/regression-stock.log`, `logs/regression-patched.log`) the PV-driver HVM's 15 s window after the change counted 0 UDP packets on both net qubes with the change, against 30 on stock. That script started the guest's traffic loop only after the netvm change. The rerun starts the loop before the change and checks that it runs; it gives the same counts on both builds (`logs/regression-pv-driver-hvm-rerun-*.log`).

Seen once, not caused by the change: on the patched build, setting `default_netvm` back to its unchanged value at the end of the last check failed with `libxenlight failed to detach network device` in `detach_network()` (client: `Failed to access 'default_netvm' property`). The guard returns early when the value doesn't change, so that call runs the same code as stock. The stock run did that cleanup after shutting the HVM down, so the step wasn't repeated there (`logs/default-netvm-and-same-value-*.log`).

## Unit tests and lint

The new `test_147_netvm_change_emulated_nic` fails on `main` without the fix (`AssertionError: QubesVMNotHaltedError not raised`) and passes with it; `qubes/tests/vm/mix/net.py` 14 passed, 1 skipped (dom0-only). `qubes/tests/vm`, `app.py`, `api_admin.py`, `firewall.py`: the same 6 failures on `main` and with the change (Btrfs/ext4 pool and GPU kernelopts tests that need a real dom0, and `test_notes_set`), 615 and 616 passed (`checks/unit-tests.log`). `black -l80 --check` clean, pylint 4.0.5 10.00/10 on both files, mypy with CI's arguments clean; CI's whole-package pylint 4.2.0 gives the same 5 messages (missing `sphinx` in the venv) on `main` and with the change (`checks/lint.log`). The commit cherry-picks cleanly onto the heads of the open PRs #1011, #999, #970, #957, #939 and #791, which touch `net.py`. Of the ten open PRs that touch `net.py`, only #1011 and #999 merge with current `main`; the other eight already conflict with it in their own lines (`checks/open-pr-overlap.log`).

## Not covered

A real Windows guest (the Linux guest with its PV network driver blacklisted stands in for it); the MiniOS stubdomain (`linux-stubdom` feature false), which has no `qemu-ifdown` hook and would have every netvm change of a running HVM refused; bare metal (the code path is the same, and nothing here depends on timing).

## Files

`logs/` dom0 logs of every run (the published copies; the RPM release tag `2.if10` is the local build's name), `captures/` the raw tcpdump output of each window, `scripts/` the scripts that produced them, `checks/` unit tests, lint, RPM build and PR overlap, `qubes-core-admin-6829.patch` the commit. Qube names are shortened from the lab names (`e2e-…` → `test-…`).
