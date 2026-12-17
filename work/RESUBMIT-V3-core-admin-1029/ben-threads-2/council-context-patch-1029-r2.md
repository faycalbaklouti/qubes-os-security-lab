# Context for tests patch round 2: QubesOS/qubes-core-admin#1029 rework (`tests: change netvm of a running HVM`)

Writer: Claude Opus 5.5. Round 1 (GPT 6.3 Astra) was blocking with 2 points; its RESPONSES.md is below. The patch under review is the branch head 166c30f9 (tree a5de6b3f), one commit on `main` fb2b66d8.

## What changed since round 1

1. Round 1's wording points are applied (unplug at boot described as Linux's boot-time decision, the semicolon, the docstrings).
2. `test_116` no longer configures the emulated card in the guest. The first live run showed why it must not: on stock packages the test failed at that setup step, `Error: ipv4: Address already assigned.`, before the switch. The qube's own network setup configures the card at boot: `network-uplink-wait.sh` starts `qubes-network-uplink@<iface>` for the interface `get_qubes_managed_iface` returns, and that function picks the interface whose MAC is the qube's `/qubes-mac` from QubesDB; the emulated card has that MAC. The udev rules match only Xen vifs, so I had assumed nothing configured an emulated card; the code says otherwise. The setup block and the docstring sentence about it are removed (8 lines out, 2 in); `test_116` now differs from `test_115` only by the kernel options and by asserting that the stubdomain has a vif.

qubes-core-agent-linux (`main` as audited) excerpts:
```
573c5c05
get_qubes_managed_iface() {
    local mac
    local qubes_iface
    mac="$(qubesdb-read /qubes-mac 2> /dev/null)"
    if [ -z "$mac" ]; then
        # no qubes-managed network interface
        return
    fi
    # Load the module explicitly here, to avoid waiting for udev doing that
    [ -e /sys/module/xen_netfront ] || modprobe xen-netfront || :
    qubes_iface="$(get_iface_from_mac "$mac")"
    if [ -n "$qubes_iface" ]; then
        echo "$qubes_iface"
    elif [ -e /sys/class/net/eth0 ]; then
        echo eth0
    fi
}
#!/bin/sh

# Source Qubes library.
# shellcheck source=init/functions
. /usr/lib/qubes/init/functions

# Setup IP address at specific time of system boot, instead of asynchronously
# by udev
QUBES_MANAGED_IFACE="$(get_qubes_managed_iface)"
if [ -n "$QUBES_MANAGED_IFACE" ]; then
    # systemd does not support conditional After= dependencies, nor a tool to
    # just wait for the unit to be activated
    # if the network interface is expected, use `systemctl start` to wait for
    # it to be started - it would be started by udev (SYSTEMD_WANTS) anyway
    systemctl start "qubes-network-uplink@$QUBES_MANAGED_IFACE.service"
fi

```

3. After that change, `test_116` passed on stock packages too, so it could not catch the bug: `ip link set test0 down` in the old net qube does not stop it answering. Linux keeps the local route of an address on a downed interface, so the old net qube still answers pings forwarded to it. Checked in a network namespace on Linux 6.8 with the same setup (a dummy `test0` with 192.168.123.45/24, a ping forwarded in over a veth): with `test0` down, the local route stays and the ping gets an answer (exit 0); after `ip addr del 192.168.123.45/24 dev test0` there is no local route and no answer (exit 1). The shared switch helper now deletes the test address in the old net qube instead (`ip addr del {}/24 dev test0`), which makes "only the new netvm can answer now" true. This changes 3 lines of `_dynamic_netvm_change()`; both tests use it.

## How the live runs work (lab adaptations, not part of the PR)

The tests run from a qubes-core-admin 4.3.53 tree (the installed version) plus the commit, on `PYTHONPATH`, with qubesd stopped, as the repository guide says, on a bare-metal Qubes OS 4.3.2 host, template fedora-44-xfce, Xen 4.19.6-7, Linux stubdomain 4.3.4-1. Two things of this host needed a lab-only adaptation:
- No GUI daemon runs for new qubes in the host's desktop session, so `qubes.WaitForSession` never returned and `start_vm()` timed out (checked: without `qubes-guid` the service timed out after 25 s; with it, it returned in 1 s). A script starts `qubes-guid` for each running `test-inst-*` qube, as `qvm-start-daemon` would.
- The host has no default net qube, and `remove_vms()` evaluates `self.app.default_netvm.name` (qubes/tests/__init__.py:1177 in 4.3.53, 1195 on `main`), so each test's cleanup raised `AttributeError` and left its qubes behind. A separate lab-only commit guards it with `getattr(self.app.default_netvm, "name", "")`. Neither is in the PR.

## Round 1 responses (as written before the live run; point 2 of "Non-blocking" about the manual configuration is superseded by the change above)

# Responses to tests patch round 1 (critic: GPT 6.3 Astra), by Claude Opus 5.5

## Blocking

1. Unplug attributed to the network driver loading. Accepted and fixed. Linux decides the unplug at boot from its configuration and `xen_emul_unplug`, not when `xen_netfront` loads. The commit body now says "Linux normally unplugs the emulated network card of an HVM at boot and uses the Xen PV network driver, so the traffic goes through the HVM's own vif, as for a PVH qube. With xen_emul_unplug=ide-disks, Linux keeps the emulated card, and without xen_netfront it uses it. Traffic then goes through the stubdomain's vif." `test_115`'s docstring says "Linux unplugs the emulated network card at boot and uses the Xen PV network driver, so the traffic goes through the HVM's own vif." `test_116`'s docstring says "With xen_emul_unplug=ide-disks Linux keeps the card, and without xen_netfront it has to use it. Nothing in the qube configures an emulated card, so the test does." (which also answers the non-blocking point about explaining the manual configuration). style-check on the commit message: 0 failures, 0 warnings.
2. No integration results. Accepted: the tests run on bare-metal Qubes OS 4.3.2 (perf3bm) from a 4.3.53 tree plus this commit, with qubesd stopped: stock packages, the #231/#78 builds, stock again, in both `VmNetworking_fedora-44-xfce` and the inherited `VmIPv6Networking_fedora-44-xfce`. The results, including where `test_116` fails on stock, go into round 2's context; round 2 runs only after them.

## Non-blocking

- Structure: agreed, no change.
- Manual configuration in the emulated test: the docstring now says why the test configures the card (above).
- Windows: agreed; the net.py reply leaves the request open and asks ben directly; the tests aren't described as Windows coverage.
- Commit scope and references: agreed; `Requires:` lines and the testing evidence go into the PR body, not the commit.
- The semicolon: replaced with a full stop ("…#78. Without them, the traffic stays on the old net qube.").


## Live results of this commit (tree on perf3bm: 4.3.53 + this commit + the lab-only guard; qubesd stopped; template fedora-44-xfce; bare-metal Qubes OS 4.3.2, KSM off, boot_id 7824a2b8)

### stock (xen 4.19.6-7, stubdomain 4.3.4-1)
VmNetworking_fedora-44-xfce test_115 test_116 (stock3-v4):
```
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... FAIL
  File ".../qubes/tests/integ/network.py", line 1115, in _dynamic_netvm_change
    self.assertEqual(self.run_cmd(self.testvm1, self.ping_deadline_ip), 0)
AssertionError: 4 != 0
Ran 2 tests in 118.806s
FAILED (failures=1)
```
VmIPv6Networking_fedora-44-xfce test_115 test_116 (stock3-v6):
```
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... FAIL
  File ".../qubes/tests/integ/network.py", line 1115, in _dynamic_netvm_change
    self.assertEqual(self.run_cmd(self.testvm1, self.ping_deadline_ip), 0)
AssertionError: 4 != 0
Ran 2 tests in 121.975s
FAILED (failures=1)
```

### builds of #231 and #78 (xen-libs 4.19.6-7.fix, stubdomain 4.3.4-1.fix)
VmNetworking_fedora-44-xfce test_115 test_116 (fix3-v4):
```
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... ok
Ran 2 tests in 92.997s
OK
```
VmIPv6Networking_fedora-44-xfce test_115 test_116 (fix3-v6):
```
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... ok
Ran 2 tests in 97.396s
OK
```

### stock again
VmNetworking_fedora-44-xfce test_115 test_116 (reverted3-v4):
```
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... FAIL
  File ".../qubes/tests/integ/network.py", line 1115, in _dynamic_netvm_change
    self.assertEqual(self.run_cmd(self.testvm1, self.ping_deadline_ip), 0)
AssertionError: 4 != 0
Ran 2 tests in 117.554s
FAILED (failures=1)
```
VmIPv6Networking_fedora-44-xfce test_115 test_116 (reverted3-v6):
```
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... FAIL
  File ".../qubes/tests/integ/network.py", line 1115, in _dynamic_netvm_change
    self.assertEqual(self.run_cmd(self.testvm1, self.ping_deadline_ip), 0)
AssertionError: 4 != 0
Ran 2 tests in 125.151s
FAILED (failures=1)
```

Superseded runs (earlier versions of the commit, logs kept): the first version failed on every package set while configuring the card (`Error: ipv4: Address already assigned.`); the second passed on stock (`ip link set test0 down` left the old net qube answering).
