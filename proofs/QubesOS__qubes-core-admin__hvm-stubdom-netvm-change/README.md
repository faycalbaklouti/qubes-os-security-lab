# qubes-core-admin: refuse a netvm change while an HVM uses its emulated network card (first version, not posted)

A running HVM without a Xen PV network driver keeps sending its traffic through its old net qube after its netvm is changed, even after netvm is set to none. The first fix blocked the switch in qubesd while the emulated card was in use. With the stock package, the HVM kept sending 116 packets in 20 s through the old net qube after the switch. With the change, the switch was refused and the property kept the net qube that the traffic used. The test ran on Qubes OS 4.3.2 nested under KVM. The logs are [logs/run-before-stock.log](logs/run-before-stock.log) and [logs/run-after-patched.log](logs/run-after-patched.log).

This version was never posted. When it refused a `default_netvm` change, it could leave other running qubes without network. [Version 2](../QubesOS__qubes-core-admin__hvm-stubdom-netvm-change-v2/README.md) replaced it, and that page says what happened to the change afterwards.

The commit is `4d7b3a58` on qubes-core-admin main at `d6f47cb4`, related to QubesOS/qubes-issues#6829. It also cherry-picks cleanly onto release4.3 at `d092db8b` and onto `v4.3.53`.

## What breaks

Take a running HVM whose guest has no Xen PV network driver, for example Windows without the network driver of the Qubes Windows Tools. It keeps sending its traffic through its old netvm after `qvm-prefs <qube> netvm` is changed. That holds even after netvm is set to none. The change succeeds, and the property shows the new value.

The guest uses its emulated network card. That card is backed by a vif of the device-model stubdomain, which libxl creates as a copy of the NIC of the guest when the domain is built (`libxl_dm.c`, `dm_config->nics`). A netvm change detaches and re-attaches only the PV vif of the guest itself, through libvirt. Nothing touches the vif of the stubdomain. The old net qube keeps the antispoofing entry of the qube, its route and its `qubes-forward` rule, so it keeps forwarding.

## What the change does

`on_property_pre_set_netvm` refuses the change while the stubdomain of the qube still has a vif, which is `/local/domain/<stubdom>/device/vif` in xenstore. It raises `QubesVMNotHaltedError` with the message "Cannot change netvm of running qube X: its emulated network card would stay connected to the old netvm".

The stubdomain removes that vif itself when the PV drivers of the guest unplug the emulated card. That happens through `qemu-ifdown` in qubes-vmm-xen-stubdom-linux, on the `DEVICE_DELETED nic0` event of QEMU. So HVMs with PV network drivers can still change netvm while they run. Setting the same netvm again is still allowed. A change of the global `default_netvm` fires the same event for every qube that uses the default. So such a change is refused too, while such a qube runs on the default netvm.

## Result

The HVM is test-hvm, and its net qubes are test-fwa and test-fwb.

| Step on the running HVM | Stock 4.3.53-1 | With the change |
|---|---|---|
| `qvm-prefs test-hvm netvm test-fwb` | exit 0, `netvm` = test-fwb, stubdomain vif still on test-fwa; next 20 s: 116 HVM packets in test-fwa, 0 in test-fwb | exit 1, `Cannot change netvm of running qube test-hvm: its emulated network card would stay connected to the old netvm`; `netvm` = test-fwa; 83 in test-fwa, 0 in test-fwb |
| `qvm-prefs test-hvm netvm ''` | exit 0, `netvm` empty, stubdomain vif still on test-fwa; 78 in test-fwa, 0 in test-fwb; guest `curl http://1.1.1.1/` still 301 | exit 1, same message; `netvm` = test-fwa; 107 in test-fwa, 0 in test-fwb |
| shut down, `netvm test-fwb`, start | 0 in test-fwa, 118 in test-fwb | 0 in test-fwa, 117 in test-fwb |

The counts are tcpdump lines in that net qube that carry the HVM address 10.137.0.25. They are the UDP packets to 9.9.9.9 and the HTTP packets to and from 1.1.1.1, all on the vif of the stubdomain. The masquerading of the net qube replaces the address on its uplink. After the stock steps, test-fwa still had the antispoof entry of the qube, its route and its `qubes-forward` rule on the vif of the stubdomain. That is the "net qube state" in [logs/run-before-stock.log](logs/run-before-stock.log). The raw output of every window is in [captures/](captures/).

## Regression

| Check | Stock | With the change |
|---|---|---|
| PVH qube: test-fwa → test-fwb → none → test-fwa while running | exit 0 each; 15 s after the switch to test-fwb: 0 UDP packets in test-fwa, 30 in test-fwb; curl 301, 000, 301 | the same |
| HVM with PV network driver (its stubdomain's `device/vif` is empty), traffic loop started before each change | exit 0 each; test-fwa/test-fwb windows 30/0, 0/30, 0/0, 28/0 | exit 0 each; 30/0, 0/30, 0/0, 30/0 |
| Set the netvm the emulated-NIC HVM already uses (sys-firewall, its default) | exit 0 | exit 0 |
| `qubes-prefs default_netvm test-fwb` while the emulated-NIC HVM runs on the default netvm | exit 0; the qube's `netvm` becomes test-fwb, its stubdomain vif stays on sys-firewall | exit 1 with the same message; `default_netvm` stays sys-firewall |

In the first regression run ([logs/regression-stock.log](logs/regression-stock.log), [logs/regression-patched.log](logs/regression-patched.log)), the 15 s window of the HVM with the PV driver counted 0 UDP packets on both net qubes with the change, against 30 on stock. That script started the traffic loop of the guest only after the netvm change. The rerun starts the loop before the change and checks that it runs. It gives the same counts on both builds (`logs/regression-pv-driver-hvm-rerun-*.log`).

Seen once, and not caused by the change: on the patched build, the last check ended by setting `default_netvm` back to its unchanged value, and that failed in `detach_network()`. The error was `libxenlight failed to detach network device`, and the client printed `Failed to access 'default_netvm' property`. The guard returns early when the value doesn't change, so that call runs the same code as on stock. The stock run did that cleanup after it had shut the HVM down, so the step wasn't repeated there (`logs/default-netvm-and-same-value-*.log`).

## How it was tested

Qubes OS 4.3.2 ran nested under KVM. KSM was on at the KVM host, and nothing here depends on timing or memory.

| | |
|---|---|
| dom0 | boot_id `b4929fd1-61e5-4453-8f30-363265249253`, kernel 6.18.64-1 |
| Xen | 4.19.6 (`xen-runtime-4.19.6-7`, then the current security-testing build) |
| Stubdomain and libvirt | `xen-hvm-stubdom-linux-4.3.4-1`, `libvirt-daemon-driver-libxl-10.5.0-3` |
| Stock | `qubes-core-dom0-4.3.53-1`, current stable, the signed package from yum.qubes-os.org |
| With the change | `qubes-core-dom0-4.3.53-2.if10`, built with `rpmbuild` from the tag `v4.3.53` plus this commit only |

The test HVM runs the Fedora 44 template with the default VM kernel and the `kernelopts` `xen_emul_unplug=ide-disks module_blacklist=xen_netfront`. The guest then has only the emulated rtl8139 card, `8139cp`. Its PV vif frontend stays disconnected in state 1. It takes its address from the DHCP server of the stubdomain, the way an OS without PV drivers does ([logs/guest-without-pv-nic.log](logs/guest-without-pv-nic.log)).

test-fwa and test-fwb are two net qubes, with `provides_network`, behind sys-net. The guest sends one UDP datagram to 9.9.9.9:9999 per second and fetches `http://1.1.1.1/` every second iteration. Each tcpdump window starts after the step before it has finished, so every packet in a window was sent after that step.

## Unit tests and lint

- The new `test_147_netvm_change_emulated_nic` fails on main without the fix, and passes with it. The failure is `AssertionError: QubesVMNotHaltedError not raised`.
- `qubes/tests/vm/mix/net.py`: 14 passed and 1 skipped, which needs dom0.
- Across four suites, the same 6 tests fail on main and with the change. The suites are `qubes/tests/vm`, `app.py`, `api_admin.py` and `firewall.py`. The failures are Btrfs and ext4 pool tests and GPU kernelopts tests that need a real dom0, and `test_notes_set`. 615 tests passed on main and 616 with the change ([checks/unit-tests.log](checks/unit-tests.log)).
- `black -l80 --check` is clean, pylint 4.0.5 gives 10.00/10 on both files, and mypy with the arguments of CI is clean. The whole-package pylint 4.2.0 of CI gives the same 5 messages on `main` and with the change, because `sphinx` is missing in the venv ([checks/lint.log](checks/lint.log)).
- The commit cherry-picks cleanly onto the heads of the open PRs that touch `net.py`: #1011, #999, #970, #957, #939 and #791. Of the ten open PRs that touch `net.py`, only #1011 and #999 merge with the current `main`. The other eight already conflict with it in their own lines ([checks/open-pr-overlap.log](checks/open-pr-overlap.log)).

## Not covered

- A real Windows guest. The Linux guest with its PV network driver blacklisted stands in for it.
- The MiniOS stubdomain, with the `linux-stubdom` feature false. It has no `qemu-ifdown` hook, so every netvm change of a running HVM would be refused.
- Bare metal. The code path is the same, and nothing here depends on timing.

## Files

- [logs/](logs/): the dom0 logs of every run, as published. The RPM release tag `2.if10` is the name of the local build.
- [captures/](captures/): the raw tcpdump output of each window.
- [scripts/](scripts/): the scripts that produced them.
- [checks/](checks/): the unit tests, lint, the RPM build and the overlap with open PRs.
- [qubes-core-admin-6829.patch](qubes-core-admin-6829.patch): the commit.

The qube names are shortened from the names of the test system (`e2e-…` became `test-…`).

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
