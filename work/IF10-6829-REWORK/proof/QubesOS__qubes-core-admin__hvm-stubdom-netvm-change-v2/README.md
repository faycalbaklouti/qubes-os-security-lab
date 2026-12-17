# qubes-core-admin: refuse a netvm change while an HVM's emulated network card is in use (v2)

For QubesOS/qubes-issues#6829. Commit `bae015cc` on qubes-core-admin `main` `d6f47cb4` (`qubes-core-admin-6829-v2.patch`). It replaces an earlier version of the change (`4d7b3a58`), which refused the netvm change correctly but, when it refused a `default_netvm` change, could leave other running qubes without network. This record shows both.

## What breaks

A running HVM whose guest has no Xen PV network driver (for example Windows without the Qubes Windows Tools network driver) keeps sending its traffic through its old net qube after `qvm-prefs <qube> netvm` is changed, even after netvm is set to none. The change succeeds and the property shows the new value. The same happens when the qube uses the default net qube and `qubes-prefs default_netvm` changes.

The guest uses its emulated network card, which is backed by a vif of the device-model stubdomain. libxl copies that vif from the guest's NIC when it builds the stubdomain, and a netvm change only detaches and re-attaches the guest's own PV vif, so the stubdomain's vif stays on the old net qube.

## What the change does

`NetVMMixin.check_netvm_change()` holds the checks that decide whether a netvm change can happen now, and changes nothing: the existing one (a running qube can't be attached to a halted net qube) and the new one (refuse while the qube's stubdomain still has a vif, `/local/domain/<stubdomain>/device/vif` in xenstore). The stubdomain removes that vif itself when the guest's PV driver unplugs the emulated card, so HVMs with PV network drivers can still change netvm while running. `on_property_pre_set_netvm` calls the check before it detaches anything. `Qubes.on_property_pre_set_default_netvm` calls it for every qube on the default net qube before the existing loop that detaches them, so a refused `default_netvm` change leaves every qube connected.

## Environment

Nested Qubes OS 4.3.2 lab under KVM (KSM on at L0, so no timing or memory-accounting claims). dom0 boot_id `f84f3606-23d9-4298-9799-d26ae361463e` for every run below; dom0 kernel and VM kernel 6.18.66-2 (the current security-testing builds, installed with `qubes-dom0-update --enablerepo=qubes-dom0-security-testing`, `logs/00-dom0-update.log`; the first attempt failed on the lab's network and installed nothing, `logs/00-dom0-update-attempt1-failed-network.log`), Xen 4.19.6 (`xen-runtime-4.19.6-7`), `xen-hvm-stubdom-linux-4.3.4-1`, `libvirt-daemon-driver-libxl-10.5.0-3`.

Lab-only settings, all in `logs/00-labfix.log`: TX scatter-gather off on sys-net's uplink and `qrexec_timeout` 600 for sys-net and sys-firewall (both from the lab host's README for nested labs), `qrexec_timeout` 300 for the two test HVMs, sys-firewall `maxmem` 1500 instead of 4000 (it had taken the memory the test HVM needs); sys-usb and sys-whonix stopped.

Four builds of `qubes-core-dom0`, swapped into dom0 with `scripts/lab/08-swap.sh` (`logs/swap.log`, `rpm -V` after each swap in `logs/rpmV-*.txt`: only the usual `/var/run/qubes` mode line):

| Build | What it is | sha256 |
|---|---|---|
| stock `4.3.53-1` | the signed package from yum.qubes-os.org r4.3 `current` (`rpm -K`: digests signatures OK); its netvm code is the same as on `main` | `a76c08f55a98059aa13224a491a986562439e34df736c0f7a021eb7d692b3db6` |
| fix `4.3.53-2.if10rwfix` | tag `v4.3.53` plus this change: the same added and removed lines as the `main` commit (`backport-v4.3.53.patch`, `checks/build-rpm.log`) | `f15d41a6d21eb804d124e935dad2f06a0a0df604bad34801861b0f54dd4b9ca6` |
| held `4.3.53-4.if10rwheld` | tag `v4.3.53` plus the earlier version, `4d7b3a58` | `d4cc24ca1a399904812f51525a84bbe84986314625593550b663bd836126def1` |
| revert `4.3.53-3.if10rwrevert` | the fix build's tree plus `git revert` of the change; its tree is identical to `v4.3.53` | `38fcf7748f8bd0daf8143e1aa8be2995561a05d3ba19b5f93cf73df7df33c205` |

The three local builds come from `rpmbuild` with the repository's `rpm_spec/core-dom0.spec.in` in a Fedora 41 container (`scripts/build-and-checks/build-rpm.sh`). v4.3.53's `default_netvm` handler has no reset path (`main` added one in 6d07c2cf, and release4.3 has it too), so the live runs cover setting `default_netvm`; the unit test covers the reset on `main`.

## Method

The HVM under test (`test-hvm`) runs the Fedora 44 template with `kernelopts` `xen_emul_unplug=ide-disks module_blacklist=xen_netfront`. The guest then keeps only the emulated rtl8139 card (`8139cp`), its PV vif never connects (state 1), and it takes its address from the stubdomain's DHCP server, the way an OS without Xen PV drivers does (`scripts/lab/guest-setup.sh`). It stands in for Windows without the Qubes Windows Tools network driver; no Windows guest was run. It sends one UDP packet per second to <public-ip>:9999 and fetches `http://<public-ip>/` every two seconds. Every other test qube sends one UDP packet per second to the same address.

`test-fwa` and `test-fwb` are two net qubes (`provides_network`) behind sys-net; sys-firewall is the default net qube. A capture is a tcpdump in the net qubes named in the row, started after the step before it had finished (`capture()` in `scripts/lab/common.sh`). A count is the number of UDP packets that arrived in that net qube from the given qube (tcpdump `In` direction, the qube's address as source), so every counted packet was sent after the step. One packet per second gives about 15 in a 15 s window and about 19 in a 20 s window. The raw tcpdump output of every window is next to each `dom0.log`.

Order of the runs: `scripts/lab/chain-main2.sh` (after `05-repro.sh stock`, which ran on its own first).

## Result 1: the issue's scenario, three arms (`scripts/lab/05-repro.sh`)

The emulated-card HVM runs on test-fwa. Counts are its UDP packets in the next 20 s.

| Step on the running HVM | stock 4.3.53-1 (`logs/repro-stock/`) | with the change (`logs/repro-fix/`) | change reverted (`logs/repro-revert/`) |
|---|---|---|---|
| before any change | test-fwa 19, test-fwb 0 | test-fwa 18, test-fwb 0 | test-fwa 19, test-fwb 0 |
| `qvm-prefs test-hvm netvm test-fwb` | exit 0, `netvm` shows test-fwb, the stubdomain's vif stays on test-fwa; test-fwa 19, test-fwb 0 | exit 1, `Cannot change netvm of running qube test-hvm until it is shut down: its emulated network card would stay connected to the old netvm`; `netvm` stays test-fwa; test-fwa 19, test-fwb 0 | exit 0, the stubdomain's vif stays on test-fwa; test-fwa 19, test-fwb 0 |
| `qvm-prefs test-hvm netvm ''` | exit 0, `netvm` empty; test-fwa 18, test-fwb 0; the guest's `curl http://<public-ip>/` still gets 301 | exit 1, same message; `netvm` stays test-fwa; test-fwa 19 | exit 0, `netvm` empty; test-fwa 18; curl still 301 |
| shut down, `netvm test-fwb`, start | exit 0; test-fwa 0, test-fwb 17 | exit 0; test-fwa 0, test-fwb 19 | exit 0; test-fwa 0, test-fwb 19 |

## Result 2: `default_netvm` with several qubes running (`scripts/lab/09-default.sh`, part 2)

test-a-pvh (PVH) and test-b-pv (PV) sort before test-hvm, so the loop over the qubes, which goes in name order, handles them first; test-z-pvh sorts after it. Counts are UDP packets per qube in the next 20 s.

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

## Unit tests and lint

`checks/unit.log` (`scripts/build-and-checks/unit.sh`, Fedora 41 container): `test_147_netvm_change_emulated_nic` (net mixin) and `test_210_default_netvm_change_emulated_nic` (`qubes/tests/app.py`: a running qube that sorts before a running emulated-card HVM, both on the default netvm).

| Tree | test_147 | test_210 |
|---|---|---|
| `main` d6f47cb4 with the new tests | fails | fails: `QubesVMNotHaltedError not raised` |
| earlier version 4d7b3a58 with the new tests | fails | fails: `Expected 'detach_network' to not have been called. Called 6 times.` |
| the change, bae015cc | passes | passes |
| the change reverted, tests kept | fails | fails: `QubesVMNotHaltedError not raised` |

`checks/lint.log` (`scripts/build-and-checks/lint.sh`, the CI commands from `.gitlab-ci.yml`): black 26.12.0 `-l80` leaves the four changed files unchanged; pylint 4.2.0 on the whole package gives the same 5 messages on `main` and with the change (all `sphinx` imports, which the lint environment doesn't have); mypy 2.4.1 the same 2 errors on both.

`checks/open-pr-overlap-and-release4.3.log`: the commit cherry-picks cleanly onto release4.3 `d092db8b`; after each of the 8 open PRs that touch the same files and still merge into `main`, it still applies cleanly.

## Not tested

A Windows guest; the MiniOS stubdomain (`linux-stubdom` feature off), which has no hook to remove its vif, so every live change of such an HVM is refused; Qube Manager and Global Config; the reset of `default_netvm` on a live system (only in the unit test, see Environment); real hardware.

## Notes on the record

Qube names in the scripts and logs were renamed from the lab prefix to `test-` with one search-and-replace applied to scripts and logs alike, and the lab's work directory to `/root/test-6829`; nothing else was edited. `01-setup.sh` and `02-after-reboot.sh` ran before the last two changes to `common.sh` (`tcpdump -nn` in `capture()`, `start_retry()`), which those two scripts don't use. In part 2 of `09-default.sh` the curl line also lists test-hvmpv, which the script had stopped for that part; `qvm-run` started it again for the curl, so that entry means nothing. It comes after the capture and changes no count.

`logs/aborted/` keeps four attempts that were stopped before the runs above: a count pattern that didn't match tcpdump's port name (fixed with `-nn` before any capture ran), an HVM that hung in early boot in the nested lab, an HVM that couldn't start for lack of memory, and a run where the lab was overloaded. All four ran on the stock build. In the last two, the stock `default_netvm` change failed in libxl (`libxenlight failed to detach network device`) and left the qubes already detached without network. That is a separate, pre-existing problem of the `default_netvm` loop on runtime failures, not a refusal, and this change doesn't address it.
