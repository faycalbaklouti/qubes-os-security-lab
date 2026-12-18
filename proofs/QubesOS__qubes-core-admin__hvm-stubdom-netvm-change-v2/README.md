# QubesOS/qubes-core-admin#1029 as first posted: refuse a netvm change while an HVM uses its emulated network card (version 2)

A running HVM without a Xen PV network driver keeps sending its traffic through its old net qube after its netvm is changed, even to none. Version 2 made qubesd refuse the switch while the emulated network card was in use. A refused `default_netvm` change left every other qube connected. The test ran on Qubes OS 4.3.2 nested under KVM. The stock package and the reverted build let the HVM keep sending through the old net qube, and the change refused the switch. The logs are in [logs/](logs/), one folder per run.

QubesOS/qubes-core-admin#1029 carried this change from 14 Dec 2026, signed as `639dab77` with the tested tree `2ddc1091`. In review, ben-grande asked about the real fix in libxl and the stubdomain, and marmarek wrote "I would insist on a proper fix here." That fix is now QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78, both open on 18 Dec. On 17 Dec, integration tests replaced the refusal in #1029, and [a separate page](../QubesOS__qubes-core-admin__netvm-change-tests/README.md) records them.

The commit is `bae015cc` on qubes-core-admin main at `d6f47cb4` ([qubes-core-admin-6829-v2.patch](qubes-core-admin-6829-v2.patch)), for QubesOS/qubes-issues#6829. It replaced [an earlier version](../QubesOS__qubes-core-admin__hvm-stubdom-netvm-change/README.md), `4d7b3a58`. That version refused the netvm change correctly, but when it refused a `default_netvm` change, it could leave other running qubes without network.

## What breaks

Take a running HVM whose guest has no Xen PV network driver, for example Windows without the network driver of the Qubes Windows Tools. It keeps sending its traffic through its old net qube after `qvm-prefs <qube> netvm` is changed. That holds even after netvm is set to none. The change succeeds, and the property shows the new value. The same happens when the qube uses the default net qube and `qubes-prefs default_netvm` changes.

A vif of the device-model stubdomain backs the guest's emulated network card. libxl copies that vif from the NIC of the guest when it builds the stubdomain. A netvm change only detaches and re-attaches the PV vif of the guest itself, so the vif of the stubdomain stays on the old net qube.

## What the change does

`NetVMMixin.check_netvm_change()` holds the checks that decide whether a netvm change can happen now, and it changes nothing. It still rejects attaching a running qube to a halted net qube. The new check refuses the change while the stubdomain of the qube still has a vif, which is `/local/domain/<stubdomain>/device/vif` in xenstore. The stubdomain removes that vif itself when the PV driver of the guest unplugs the emulated card. So HVMs with PV network drivers can still change netvm while they run.

`on_property_pre_set_netvm` calls the check before it detaches anything. `Qubes.on_property_pre_set_default_netvm` calls it for every qube on the default net qube, before the existing loop that detaches them. So a refused `default_netvm` change leaves every qube connected.

## Result 1: the scenario of the issue, three runs (`scripts/lab/05-repro.sh`)

The HVM with the emulated card runs on test-fwa. The counts are its UDP packets in the next 20 s.

| Step on the running HVM | stock 4.3.53-1 (`logs/repro-stock/`) | with the change (`logs/repro-fix/`) | change reverted (`logs/repro-revert/`) |
|---|---|---|---|
| before any change | test-fwa 19, test-fwb 0 | test-fwa 18, test-fwb 0 | test-fwa 19, test-fwb 0 |
| `qvm-prefs test-hvm netvm test-fwb` | exit 0, `netvm` shows test-fwb, the stubdomain's vif stays on test-fwa; test-fwa 19, test-fwb 0 | exit 1, `Cannot change netvm of running qube test-hvm until it is shut down: its emulated network card would stay connected to the old netvm`; `netvm` stays test-fwa; test-fwa 19, test-fwb 0 | exit 0, the stubdomain's vif stays on test-fwa; test-fwa 19, test-fwb 0 |
| `qvm-prefs test-hvm netvm ''` | exit 0, `netvm` empty; test-fwa 18, test-fwb 0; the guest's `curl http://1.1.1.1/` still gets 301 | exit 1, same message; `netvm` stays test-fwa; test-fwa 19 | exit 0, `netvm` empty; test-fwa 18; curl still 301 |
| shut down, `netvm test-fwb`, start | exit 0; test-fwa 0, test-fwb 17 | exit 0; test-fwa 0, test-fwb 19 | exit 0; test-fwa 0, test-fwb 19 |

## Result 2: `default_netvm` with several qubes running (`scripts/lab/09-default.sh`, part 2)

test-a-pvh, a PVH qube, and test-b-pv, a PV qube, sort before test-hvm. The loop handles them first, in name order. test-z-pvh sorts after it. The counts are UDP packets per qube in the next 20 s.

| `qubes-prefs default_netvm test-fwb` while test-a-pvh, test-b-pv, test-z-pvh and the emulated-card test-hvm run on sys-firewall | Result |
|---|---|
| stock 4.3.53-1 (`logs/default-stock/`) | exit 0. test-a-pvh, test-b-pv, test-z-pvh move to test-fwb (20, 20, 19 there). test-hvm's `netvm` shows test-fwb, but its stubdomain's vif stays on sys-firewall: 19 of its packets in sys-firewall, 0 in test-fwb. |
| earlier version, `4d7b3a58` (`logs/default-held/`) | exit 1, refused, and `default_netvm` stays sys-firewall. But test-a-pvh and test-b-pv have already lost their vifs: 0 packets from them afterwards, and curl from them gives 000. test-z-pvh 19 and test-hvm 18 in sys-firewall. |
| with the change (`logs/default-fix/`) | exit 1, `Cannot change netvm of running qube test-hvm until it is shut down: its emulated network card would stay connected to the old netvm`. `default_netvm` stays sys-firewall and every vif stays connected there: test-a-pvh 19, test-b-pv 20, test-z-pvh 19, test-hvm 18 packets in sys-firewall afterwards, 0 in test-fwb; curl 301 from the three. |
| change reverted (`logs/default-revert/`) | exit 0, like stock: the three move to test-fwb (20, 20, 20), test-hvm's 19 packets stay in sys-firewall, 0 in test-fwb. |

## Result 3: must keep working (`must-keep-working.md`, written before the patched runs)

| # | Behaviour | Result with the change |
|---|---|---|
| 1 | running PVH qube switches netvm | test-a-pvh: test-fwa 15 / test-fwb 0, after `netvm test-fwb` 0 / 15, after `netvm ''` 0 / 0 (curl 000), after `netvm test-fwa` 15 / 0 (curl 301); every step exit 0 (`logs/regress-fix/`) |
| 2 | running PV qube switches netvm | test-b-pv: 14 / 0, 0 / 15, 0 / 0 (curl 000), 15 / 0 (curl 301); every step exit 0 |
| 3 | running HVM with the PV network driver switches netvm | test-hvmpv (its stubdomain's `device/vif` is empty, the guest uses `eth0=vif`): 14 / 0, 0 / 14, 0 / 0 (curl 000), 15 / 0 (curl 301); every step exit 0 |
| 4 | emulated-card HVM gets a new netvm while halted | exit 0; after start test-fwa 0, test-fwb 19, and the guest's DHCP router is test-fwb (`logs/repro-fix/`) |
| 5 | `default_netvm` change while several qubes run | test-a-pvh, test-b-pv, test-z-pvh and test-hvmpv on sys-firewall: exit 0, all four move (test-fwb 14, 15, 15, 15; sys-firewall 0; curl 301 each); changing it back: exit 0, sys-firewall 15, 15, 14, 14 (`logs/default-fix/`, part 1) |
| 6 | a refused `default_netvm` change leaves every other qube connected | Result 2, "with the change" |
| 7 | setting the netvm the emulated-card HVM already uses, and resetting it to the same default | `qvm-prefs test-hvm netvm sys-firewall` exit 0, `qvm-prefs --default test-hvm netvm` exit 0 (`logs/default-fix/`, part 3) |
| 8 | existing unit tests | 617 passed with the change, 615 on `main` (the two new tests make the difference), the same 6 environment failures on both (`checks/unit.log`) |

## How it was tested

Qubes OS 4.3.2 ran nested under KVM. KSM was on at the KVM host, so the record makes no claim about timing or memory accounting. The dom0 boot_id was `f84f3606-23d9-4298-9799-d26ae361463e` for every run below.

| | |
|---|---|
| Kernels | dom0 and VM kernel 6.18.66-2, the current security-testing builds |
| Xen | 4.19.6 (`xen-runtime-4.19.6-7`) |
| Stubdomain and libvirt | `xen-hvm-stubdom-linux-4.3.4-1`, `libvirt-daemon-driver-libxl-10.5.0-3` |

The kernels were installed with `qubes-dom0-update --enablerepo=qubes-dom0-security-testing` ([logs/00-dom0-update.log](logs/00-dom0-update.log)). The first attempt failed on the network of the test system and installed nothing ([logs/00-dom0-update-attempt1-failed-network.log](logs/00-dom0-update-attempt1-failed-network.log)).

Settings for this test system only, all in [logs/00-labfix.log](logs/00-labfix.log):

- TX scatter-gather off on the uplink of sys-net, and `qrexec_timeout` 600 for sys-net and sys-firewall. Both come from the setup notes of the host for nested Qubes systems.
- `qrexec_timeout` 300 for the two test HVMs.
- sys-firewall `maxmem` 1500 instead of 4000, because it had taken the memory that the test HVM needs.
- sys-usb and sys-whonix stopped.

Four builds of `qubes-core-dom0` were swapped into dom0 with `scripts/lab/08-swap.sh` ([logs/swap.log](logs/swap.log)). After each swap, `rpm -V` showed only the usual line for the mode of `/var/run/qubes`. The output is in `logs/rpmV-*.txt`.

| Build | What it is |
|---|---|
| stock `4.3.53-1` | the signed package from yum.qubes-os.org r4.3 `current` (`rpm -K`: digests signatures OK); its netvm code is the same as on `main` |
| fix `4.3.53-2.if10rwfix` | tag `v4.3.53` plus this change: the same added and removed lines as the `main` commit (`backport-v4.3.53.patch`, `checks/build-rpm.log`) |
| held `4.3.53-4.if10rwheld` | tag `v4.3.53` plus the earlier version, `4d7b3a58` |
| revert `4.3.53-3.if10rwrevert` | the fix build's tree plus `git revert` of the change; its tree is identical to `v4.3.53` |

The sha256 of each package:

- stock: `a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6`
- fix: `f15d41a6d21eb804d124e935dad2f06a0a0df604bad34801861b0f54dd4b9ca6`
- held: `d4cc24ca1a399904812f51525a84bbe84986314625593550b663bd836126def1`
- revert: `38fcf7748f8bd0daf8143e1aa8be2995561a05d3ba19b5f93cf73df7df33c205`

The three local builds come from `rpmbuild` with `rpm_spec/core-dom0.spec.in`, in a Fedora 41 container. The script is `scripts/build-and-checks/build-rpm.sh`. The `default_netvm` handler of v4.3.53 has no reset path. `main` added one in `6d07c2cf`, and release4.3 has it too. So the live runs cover setting `default_netvm`, and the unit test covers the reset on `main`.

### Method

The HVM under test, test-hvm, runs the Fedora 44 template with the `kernelopts` `xen_emul_unplug=ide-disks module_blacklist=xen_netfront`. The guest then keeps only the emulated rtl8139 card, `8139cp`, and its PV vif never connects, staying in state 1. It takes its address from the DHCP server of the stubdomain, the way an OS without Xen PV drivers does (`scripts/lab/guest-setup.sh`). It stands in for Windows without the Qubes Windows Tools network driver. No Windows guest ran. It sends one UDP packet per second to 9.9.9.9:9999 and fetches `http://1.1.1.1/` every two seconds. Every other test qube sends one UDP packet per second to the same address.

test-fwa and test-fwb are two net qubes, with `provides_network`, behind sys-net, and sys-firewall is the default net qube. A capture is a tcpdump in the net qubes named in the row, started after the step before it had finished (`capture()` in `scripts/lab/common.sh`). A count is the number of UDP packets that arrived in that net qube from the given qube: tcpdump direction `In`, with the address of the qube as the source. So every counted packet was sent after the step. One packet per second gives about 15 in a 15 s window and about 19 in a 20 s window. The raw tcpdump output of every window is next to each `dom0.log`.

The runs went in the order of `scripts/lab/chain-main2.sh`, after `05-repro.sh stock`, which ran on its own first.

## Unit tests and lint

[checks/unit.log](checks/unit.log) comes from `scripts/build-and-checks/unit.sh`, in a Fedora 41 container. It has two new tests. `test_147_netvm_change_emulated_nic` is for the net mixin. `test_210_default_netvm_change_emulated_nic` is in `qubes/tests/app.py`. The second has a running qube that sorts before a running HVM with the emulated card, both on the default netvm.

| Tree | test_147 | test_210 |
|---|---|---|
| `main` d6f47cb4 with the new tests | fails | fails: `QubesVMNotHaltedError not raised` |
| earlier version 4d7b3a58 with the new tests | fails | fails: `Expected 'detach_network' to not have been called. Called 6 times.` |
| the change, bae015cc | passes | passes |
| the change reverted, tests kept | fails | fails: `QubesVMNotHaltedError not raised` |

[checks/lint.log](checks/lint.log) comes from `scripts/build-and-checks/lint.sh`, with the CI commands from `.gitlab-ci.yml`:

- black 26.12.0 `-l80` leaves the four changed files unchanged.
- pylint 4.2.0 on the whole package gives the same 5 messages on `main` and with the change. All of them are `sphinx` imports, which the lint environment doesn't have.
- mypy 2.4.1 gives the same 2 errors on both.

[checks/open-pr-overlap-and-release4.3.log](checks/open-pr-overlap-and-release4.3.log): the commit cherry-picks cleanly onto release4.3 at `d092db8b`. It still applies cleanly after each of the 8 open PRs that touch the same files and still merge into `main`.

## Not tested

- A Windows guest.
- The MiniOS stubdomain, with the `linux-stubdom` feature off. It has no hook to remove its vif, so every live change of such an HVM is refused.
- Qube Manager and Global Config.
- Resetting `default_netvm` live. Only the unit test covers it.
- Real hardware.

## About the logs

One search-and-replace changed the test system's qube prefix to `test-` in both scripts and logs. The work directory of the test system became `/root/test-6829`. Nothing else was edited.

The setup scripts `01-setup.sh` and `02-after-reboot.sh` ran before the last two changes to the shared helpers. One change added `-nn` to the tcpdump call in `capture()`. The other added `start_retry()`, both in `common.sh`. The two setup scripts use neither. In part 2 of `09-default.sh`, the curl line also lists test-hvmpv, which the script had stopped for that part. `qvm-run` started it again for the curl, so that entry means nothing. It comes after the capture and changes no count.

[logs/aborted/](logs/aborted/) keeps four attempts that were stopped before the runs above, all on the stock build:

- a count pattern that didn't match the port name of tcpdump, fixed with `-nn` before any capture ran
- an HVM that hung early in its boot on the nested system
- an HVM that couldn't start for lack of memory
- a run while the test system was overloaded

In the last two, the stock `default_netvm` change failed in libxl (`libxenlight failed to detach network device`). It left the qubes that were already detached without network. That is a separate, pre-existing runtime failure in the `default_netvm` loop, not a refusal. This change doesn't fix it.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
