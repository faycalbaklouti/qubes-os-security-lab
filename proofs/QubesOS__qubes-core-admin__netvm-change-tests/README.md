# Integration tests for changing the net qube of a running HVM, and the netvm detach moved to property-set

Two changes to QubesOS/qubes-core-admin answer ben-grande's review of QubesOS/qubes-core-admin#1029.

- QubesOS/qubes-core-admin#1029 now holds two integration tests that switch a running HVM to another net qube: a normal HVM, which unplugs its emulated network card at boot and uses the Xen PV network driver, and an HVM that keeps the emulated card, so its traffic goes through the stubdomain's vif. The second test needs QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78.
- A separate draft PR moves the detach of the old vif from the `property-pre-set:netvm` handler to `property-set:netvm`, as ben asked, so a pre-event handler no longer writes anything. On the way it fixes a disconnect: on `main`, setting `default_netvm` to its current value cuts off every running qube that uses the default.

**Result: on stock packages `test_116` fails at its last ping after the switch. With the builds of QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78 it passes, and on stock packages again it fails. `test_115` passes in every arm. With the handler change installed, setting `default_netvm` to its current value keeps the running qubes connected, and the existing network tests pass.**

## What ships

| | |
|---|---|
| QubesOS/qubes-core-admin#1029 | branch `fix/hvm-stubdom-netvm-change`, one commit on `main` fb2b66d8: `tests: change netvm of a running HVM`; tree `a5de6b3fc8415a926755a2fcdab008b6c6e1ddcc` (`patches/pr1029-0001-*.patch`) |
| draft PR | branch `netvm-detach-on-set`, two commits on `main` fb2b66d8: `Detach the old net qube in property-set:netvm`, then `tests: keep qubes connected if default_netvm doesn't change`; tree `ef1bd7e445e11fb7d2ebd56583aad96bc4acf467` (`patches/draft-000[12]-*.patch`) |

Signing the commits changes their hashes but not the trees.

## How it was tested

The host is a bare-metal Qubes OS 4.3.2 machine with the stock qubes-core-dom0 4.3.53-1, Xen 4.19.6-7 and Linux stubdomain 4.3.4-1 packages, and the template `fedora-44-xfce` with kernel 6.18.66-2. KSM was off, though the tests are functional and don't depend on timing or memory. The builds of the two fixes are the ones on the proof page of QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78 (xen 4.19.6-7 with the libxl patch and the stubdomain 4.3.4-1 with both commits, dist tag `.fix`): `build/vmm-xen-builds-libxenlight-and-rootfs-sha256.txt`. The host's signed packages were reinstalled after each arm (`rpm -V` the same as before every part, `logs/rpmv-*.txt`).

Qubes are named by role here, and the logs carry their unique names (prefixed `e2e-r1029t-` for the package and Windows arms, `test-inst-` for the integration tests). In the package and Windows arms, `net-a` and `net-b` are net qubes without an uplink, each with the test address 192.168.123.45 on a dummy interface. After a switch to `net-b` these arms take the interface down in `net-a` and read the qube's vif list, which shows the net qube its traffic uses. The integration tests use their own two test net qubes and delete the address in the old one (`ip addr del`). Taking the interface down is not enough there, because the test decides by the ping alone. Linux keeps the local route of an address on a downed interface and still answers pings forwarded to it (`scripts/t-down-dummy.sh` and `scripts/t-del-addr.sh`, run in network namespaces: exit 0 with the interface down, exit 1 with the address deleted).

### The integration tests (QubesOS/qubes-core-admin#1029)

They ran from a tree of qubes-core-admin 4.3.53 (the installed version) plus the commit, on `PYTHONPATH`, with qubesd stopped, as the repository guide says (`build/tree-4.3.53-plus-tests.txt`), both in `VmNetworking_fedora-44-xfce` and in the inherited `VmIPv6Networking_fedora-44-xfce`, which runs the same IPv4 checks with IPv6 enabled in the qubes. Two things of this host needed a lab-only change, in a separate commit of the test tree that is not part of either PR:

- No GUI daemon runs for new qubes in the host's desktop session, so `qubes.WaitForSession` never returned and the test framework's `start_vm()` timed out. `scripts/guid-watch.sh` starts `qubes-guid` for each running `test-inst-*` qube, as `qvm-start-daemon` would.
- The host has no default net qube, and the framework's `remove_vms()` reads `self.app.default_netvm.name` (`qubes/tests/__init__.py:1177` in 4.3.53, 1195 on `main`), so every test's cleanup raised `AttributeError` and left its qubes behind. The lab commit guards it with `getattr(self.app.default_netvm, "name", "")` (`patches/lab-only-0001-guard-default_netvm-None-in-remove_vms.patch`).

| Packages | `test_115` (HVM on the PV network driver) | `test_116` (HVM on the emulated card) | logs |
|---|---|---|---|
| stock (xen 4.19.6-7, stubdomain 4.3.4-1) | passes (IPv4 and IPv6 class) | fails at the last ping, after the switch (IPv4 and IPv6 class) | `logs/integration/integ-stock3-v{4,6}.log` |
| builds of QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78 | passes (IPv4 and IPv6 class) | passes (IPv4 and IPv6 class) | `logs/integration/integ-fix3-v{4,6}.log` |
| stock again | passes (IPv4 and IPv6 class) | fails at the last ping again (IPv4 and IPv6 class) | `logs/integration/integ-reverted3-v{4,6}.log` |

On stock packages `test_116` fails in `_dynamic_netvm_change()` at the deadline ping after the switch (`logs/integration/integ-stock3-v4.log`):

```
  File ".../qubes/tests/integ/network.py", line 1115, in _dynamic_netvm_change
    self.assertEqual(self.run_cmd(self.testvm1, self.ping_deadline_ip), 0)
AssertionError: 4 != 0
```

With both builds (`logs/integration/integ-fix3-v4.log`):

```
  Change netvm of a running HVM ... ok
  Change netvm of a running HVM that uses the emulated network card ... ok
Ran 2 tests in 92.997s
OK
```

The first two versions of `test_116` are superseded, and their windows' logs are in `logs/superseded/`. The first configured the emulated card in the guest and failed in that setup on every package set (`Error: ipv4: Address already assigned.`): the qube's own network setup configures the card at boot, because `get_qubes_managed_iface` (qubes-core-agent-linux) picks the interface with the qube's MAC address. The second took `test0` down in the old net qube and passed on stock packages, because the old net qube still answered.

### The handler change on the installed package (draft PR)

`qubes-core-dom0` 4.3.53-1 rebuilt from its signed source package with the fix commit (`build/build-core-dom0.sh`, dist tag `.r1029`, `net.py` sha256 `57110c0168fd2e43...`), installed, then the signed package again (`logs/run-a.log`). A running PVH qube (`test-pvh`) follows the default net qube, `net-a`:

| `qubes-prefs default_netvm net-a` while it is already `net-a` | vif of `test-pvh` after | ping 192.168.123.45 from `test-pvh` |
|---|---|---|
| stock 4.3.53-1 | none | fails (exit 2) |
| with the change | `net-a`, connected | works (exit 0) |
| stock again | none | fails (exit 2) |

With the change installed, the other switches behaved as on stock:

| Switch of a running qube | vif after | ping 192.168.123.45 |
|---|---|---|
| inherited net qube to `net-b` | backend `net-b` | works |
| to none | none | fails |
| to none while paused, then resume | none after resume | fails |
| to `net-b` while paused, then resume | backend `net-b` after resume | works |
| an HVM on the PV network driver to `net-b` | backend `net-b` | works |

While a change waited on a paused qube, `deferred-netvm-original` was `net-a`, and the resume cleared it.

The existing network integration tests also pass with the change: `test_000`, the six paused-qube tests `test_001_*`, and `test_110` to `test_114` of `VmNetworking_fedora-44-xfce`, 12 tests in three windows (`logs/integration/integ-move-{a,b,c}.log`). They ran on the stock packages from a 4.3.53 tree with the change and its tests on `PYTHONPATH` (`build/tree-4.3.53-plus-move-plus-tests.txt`). qubesd was stopped, with the same two lab adaptations as above.

### Windows

A clone of a Windows 10 qube with Qubes Windows Tools, on stock packages and with the builds of both fixes (`logs/run-a.log`). Windows unplugs the emulated card at boot and uses "Xen PV Network Device #0", so its stubdomain has no vif in either case. Before the switch it has 10.137.0.13 and reaches the test address through `net-a`. After `qvm-prefs <qube> netvm net-b` its vif and route move to `net-b`, but Windows keeps only 169.254.25.67 and gets no reply for 60 s. It gets a reply 2 s after `network-setup.exe` (Qubes Windows Tools) runs again, which sets 10.137.0.13 again. Both package sets gave the same result, so this is in Qubes Windows Tools, not in libxl or the stubdomain.

### Unit tests and lint (draft PR)

The unit tests ran in the repository's CI container `localhost/qubes-ci-ca` (`logs/unit-arms.txt`). The two new `TC_90_Qubes` tests fail on `main` and with the fix reverted, and pass with the fix. A mutant that restores only the early deferred-netvm write fails `test_211` alone. The tests in `qubes/tests/vm/mix/net.py` and `test_208`/`test_209` pass unchanged. The full unit suite has the same failures as `main`, none in the touched modules: storage and pool tests that need block devices the container lacks. black and pylint (10.00/10) are clean on both branches, see `checks/`.

A unit-level experiment makes `detach_network()` raise a libvirt error once (`scripts/scratch_detach_fail.py`, not committed). It checks in-memory values and mocked calls, not traffic. With the move, the new value is set and the old vif kept. Repeating a removal, a reset to the default or a `default_netvm` change then doesn't retry the detach for the affected qube. On `main` the change is refused (`logs/retry-results.txt`). This is why the PR is a draft.

## Not tested

Other templates such as Debian, minimal and Whonix, the MiniOS stubdomain, and a Windows qube without Qubes Windows Tools: its emulated card is the path `test_116` takes with Linux. A real libvirt failure while detaching: only the unit-level experiment covers it.

## Checks

- Every commit message and both branches pass the mechanical checks of the description and code guides with 0 failures (`checks/`). The draft branch has one warning, for its size: 49 changed non-test lines. Moving the detach also moves the deferred-netvm write, lets a deferred change to no net qube fire `property-set:netvm`, and drops the netvm guard in `detach_network()`.
- Recorded trees: `a5de6b3fc8415a926755a2fcdab008b6c6e1ddcc` for QubesOS/qubes-core-admin#1029 and `ef1bd7e445e11fb7d2ebd56583aad96bc4acf467` for the draft PR.
- mypy reports the same 3 errors on `main` and on the draft branch, in files the change doesn't touch (`checks/mypy-main-and-draft-branch.txt`).

Models used: the tests, the handler change and its unit tests, the run scripts, the fact sheets and this page are by Claude Opus 5.5 (every assistant message of the lane's transcript for this round). The plan critique (three rounds), the patch reviews (two rounds for the tests, three for the handler change), both shape reviews and every cut-only text round are by GPT 6.3 Astra. The two PR texts and the net.py reply were drafted by Claude Opus 5.5, and the app.py reply by Claude Fable 5.1, with prose_writer.py. The scripts ran the live tests on the bare-metal host, and Claude Opus 5.5 read the results. No refusal fallback answered any step.

Written with AI assistance: AI models wrote the tests, the handler change, the scripts and this page and ran the tests on a bare-metal Qubes OS 4.3.2 host, with no check by hand.

<!-- models: QubesOS/qubes-core-admin -->
## Models used for each step of QubesOS/qubes-core-admin

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| request | ben-grande (r4959664519) |
| plan, change, its unit tests, commit messages, fact sheet, proof README, queue item | anthropic/claude-opus-5-5 |
| plan critique rounds 1-3, patch rounds 1-3, shape round on tree ef1bd7e4 | openai/gpt-6.3-astra |
| installed-package and integration runs (scripts on the bare-metal host, results read) | anthropic/claude-opus-5-5 |
| PR text | anthropic/claude-opus-5-5 (prose_writer.py) |
| cut-only prose round 1 (cut and reader) | openai/gpt-6.3-astra |
| hold fix for #1042: plan, the conflict sentence, fold commands restored from the proof scripts, scope restorations, responses, queue item | anthropic/claude-opus-5-5 |
| hold-fix plan critique rounds 1-3 | openai/gpt-6.3-astra |
| hold-fix cut-only prose rounds 1-3 (cut and reader) | openai/gpt-6.3-astra |
<!-- /models: QubesOS/qubes-core-admin -->

<!-- models: QubesOS/qubes-core-admin#1029 -->
## Models used for each step of QubesOS/qubes-core-admin#1029

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | users (QubesOS/qubes-issues#6829) |
| decision, plan, fact sheets, proof README, queue item | anthropic/claude-opus-5-5 |
| plan critique, rounds 1-3 | openai/gpt-6.3-astra |
| tests commit (code and message), from its first version | anthropic/claude-opus-5-5 |
| patch review rounds 1-2 and the shape review on tree a5de6b3f | openai/gpt-6.3-astra |
| live runs (scripts on the bare-metal host, results read) | anthropic/claude-opus-5-5 |
| PR text | anthropic/claude-opus-5-5 (prose_writer.py) |
| cut-only prose rounds 1-2 (cut and reader) | openai/gpt-6.3-astra |
| the fixes the tests check (QubesOS/qubes-vmm-xen#231, QubesOS/qubes-vmm-xen-stubdom-linux#78) | anthropic/claude-fable-5-1, reviewed by openai/gpt-6.3-astra |
<!-- /models: QubesOS/qubes-core-admin#1029 -->
