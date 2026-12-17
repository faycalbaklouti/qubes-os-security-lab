# Adversarial Review of IF10 (`QubesOS/qubes-issues#6829`)

- Reviewer lane: `IF10-gemrev` (independent model-family adversarial review; read-only on GitHub, no subagents, nothing posted)
- Reviewed commit: `4d7b3a588eb5527d5f13a838d3d1e8e4a0cb9c4d` (tree `3259caef416dd6b5ec568f5fe1b83360a5da1df3`, parent `QubesOS/qubes-core-admin` `main` `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d`)
- Reviewed queue manifest: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/IF10-6829-pr.json`
- Reviewed public proof: `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f79d3e463eacbe60e89634b960a6846cd1da30a3/proofs/QubesOS__qubes-core-admin__hvm-stubdom-netvm-change/README.md`
- Verdict: **`needs changes`**
- Design call: **Refusing the live `netvm` change in `qubes-core-admin` (`QubesVMNotHaltedError`, linked as `Related to QubesOS/qubes-issues#6829` without closing `#6829`) is the right design**, matching explicit maintainer intent in duplicate `QubesOS/qubes-issues#10459`. However, the patch introduces a real partial-detach regression on global `default_netvm` changes, triggers an uncaught exception in `qubes-manager`'s right-click Network menu, and has minor guard, unit-test, proof-script, and prose issues that must be fixed before opening a PR.

---

## 1. Evidence Checked & Re-derivation from Upstream Source

### 1.1 Upstream mechanism re-derived (`qubes-core-admin`, `libxl`, `qubes-vmm-xen-stubdom-linux`)
1. **Boot-time stubdomain vif creation (`Xen 4.19.6`)**:
   - When `vm.netvm` is set at domain start, `templates/libvirt/xen.xml:172-176` includes `templates/libvirt/devices/net.xml`, and for `virt_mode == 'hvm'` with `linux-stubdom` enabled (default `True`), lines `201-208` pass `-qubes-net:client_ip=...,dns_0=...,dns_1=...,gw=...,netmask=...` in `<emulator type="stubdom-linux" cmdline="..."/>`.
   - In `tools/libs/light/libxl_nic.c:95-103`, `libxl__device_nic_setdefault(..., hotplug=false)` sets `nic->nictype = LIBXL_NIC_TYPE_VIF_IOEMU` for HVM domains at creation time.
   - In `tools/libs/light/libxl_dm.c:2086-2103`, `libxl__dm_vifs_from_hvm_guest_config()` copies `guest_config->nics` into `dm_config->nics` with `LIBXL_NIC_TYPE_VIF`, creating `/local/domain/<stubdom_xid>/device/vif/0` connected to the initial `netvm`.
   - Inside `qubes-vmm-xen-stubdom-linux` (`rootfs/init:65-100,136-147` and `rootfs/qemu-ifup`), the stubdomain bridges its `eth0` (`vif-0`) and QEMU's TAP interface into `br0` and starts `udhcpd -f -I $net_gw` with the boot-time NetVM gateway and DNS parameters.
2. **PV unplug of the emulated NIC**:
   - When an HVM guest loads Xen PV network drivers and performs the Xen platform PCI unplug (`XEN_UNPLUG_ALL_NICS`), QEMU deletes `nic0` and emits QMP `{"event": "DEVICE_DELETED", "data": {"device": "nic0", ...}}`.
   - `rootfs/init:126-134` watches `/tmp/qmp/qemu.out` for that event and invokes `/etc/qemu-ifdown` (`rootfs/qemu-ifdown`), which unbinds `vif-0` and runs `xenstore-rm device/vif/0`, leaving `/local/domain/<stubdom_xid>/device/vif` empty (`[]`).
   - When the guest has no PV network driver (or does not unplug emulated NICs, e.g. `xen_emul_unplug=ide-disks`), `/local/domain/<stubdom_xid>/device/vif/0` remains in state `4` (`Connected`).
3. **Why runtime `netvm` changes leave traffic on the old NetVM**:
   - `NetVMMixin.detach_network()` and `attach_network()` (`qubes/vm/mix/net.py:429-488`) call `libvirt_domain.detachDevice()` / `attachDevice()`, which invoke `libxl_device_nic_remove` / `libxl_device_nic_add` on the HVM guest `domid` only (`libxl_nic.c:549-558`, `libxl_device.c:1674-1724`).
   - Unlike `libxl_pci.c`, `libxl_nic.c` has zero `libxl_get_stubdom_id()` handling, and on hotplug (`hotplug=true`, `libxl_nic.c:98-99`) forces `LIBXL_NIC_TYPE_VIF` (PV-only). The stubdomain's `vif` stays attached to the old NetVM, which retains the route, `qubes-forward` jump rule, and `nft` `ip qubes allowed` antispoof element for the stubdomain `vif`.
4. **XenStore Python binding behavior (`tools/python/xen/lowlevel/xs/xs.c`)**:
   - Verified `xspy_ls` and `none()` (`xs.c:914-924`):
     - Directory exists with entry `"0"` -> returns `["0"]` (truthy).
     - Directory exists and is empty (after `xenstore-rm device/vif/0`) -> returns `[]` (falsy).
     - Directory does not exist (`errno == ENOENT`, e.g. HVM booted with `netvm = None`) -> returns `None` (falsy, does **not** raise `xs.Error`).
     - Other XenStore errors -> raises `xen.lowlevel.xs.Error`.

### 1.2 Audit of IF10 proof logs, RPM build, captures, and repository state
- **Upstream base freshness**: `QubesOS/qubes-core-admin` `main` is currently `d6f47cb426bfe65aff8cc444d37cde7e147d5c3d` (`release4.3` is `d092db8bd99f77b08eefa6e63e39b3313c26db34`). `git bundle verify` on `fix-6829/qubes-core-admin-6829.bundle` passes cleanly against `d6f47cb4`.
- **RPM build and dom0 swap hygiene**: `qubes-core-dom0-4.3.53-2.if10.fc41.noarch.rpm` (`sha256` `e3cd8ffbfc912b3a58a1adc3d8e75f57f9d07b00d67b48fe92d91516cca1fcd4`) was built via `rpmbuild` from `v4.3.53` + the patch commit and tested against signed stock `qubes-core-dom0-4.3.53-1.fc41.noarch` on Qubes OS 4.3.2 (`boot_id` `b4929fd1-61e5-4453-8f30-363265249253`, `xen-runtime-4.19.6-7.fc41`, `xen-hvm-stubdom-linux-4.3.4-1.fc41`, `libvirt-daemon-driver-libxl-10.5.0-3.fc41`, KSM on at L0 stated). Swaps are logged in `SWAP.log` and restored cleanly (`rpm -V` shows only `.M....... /var/run/qubes`).
- **Raw packet capture verification**: Audited all 24 capture files committed in `faycalbaklouti/qubes-os-security-lab@f79d3e463eacbe60e89634b960a6846cd1da30a3` (`captures/run-before/*` and `captures/run-after/*`). Every packet count in `SUMMARY.md`, `proof/README.md`, and `pr-6829-body.md` matches the raw `tcpdump` captures to the exact packet:
  - Stock `run-before`: `A-netvm-fwa` = `116` HVM packets (`10.137.0.25`) on `test-fwa` / `0` on `test-fwb`; `B-after-netvm-fwb` = `116` on `test-fwa` / `0` on `test-fwb`; `C-after-netvm-none` = `78` on `test-fwa` / `0` on `test-fwb` (with guest `curl http://<public-ip>/` still returning `301`); `D-restarted-on-fwb` = `0` on `test-fwa` / `118` on `test-fwb`.
  - Patched `run-after`: `A-netvm-fwa` = `117` on `test-fwa` / `0` on `test-fwb`; `B-after-netvm-fwb` (refused, exit 1) = `83` on `test-fwa` / `0` on `test-fwb`; `C-after-netvm-none` (refused, exit 1) = `107` on `test-fwa` / `0` on `test-fwb`; `D-restarted-on-fwb` = `0` on `test-fwa` / `117` on `test-fwb`.
- **Regression, unit, lint, and PR-overlap logs**: Verified `unit-6829.log` (new test fails on `main`, passes on branch; wider suite 616 vs 615 passed with identical 6 non-dom0 environment failures), `lint-6829.log` (`black`, `mypy`, `pylint` 4.0.5 10/10 and 4.2.0 parity), and `cherry-pick-overlap-6829.log` (clean cherry-pick onto `#1011` and `#999`). Note one script/log mismatch in `09-extra.sh` documented under Defect 4 below.

---

## 2. Regressions, Edge Cases, and Bugs Found

### Defect 1 (Blocker — functional regression): Changing or resetting global `default_netvm` detaches networking from all lower-`qid` running qubes before aborting on the HVM
- **Code path**: `Qubes.on_property_pre_set_default_netvm` (`qubes/app.py:2025-2045`) -> `NetVMMixin.on_property_pre_set_netvm` (`qubes/vm/mix/net.py:596-649`).
- **What breaks**:
  `on_property_pre_set_default_netvm` iterates `for vm in self.domains:` in ascending numerical `qid` order (`VMCollection.qids()`, `qubes/app.py:773-776`) and fires `property-pre-set:netvm` on each qube where `vm.property_is_default("netvm")` is `True`.
  Because `on_property_pre_set_netvm` both validates *and* executes the destructive side effect `self.detach_network()` (or sets `self.features["deferred-netvm-original"]` on paused/preloaded qubes), consider any normal Qubes system where standard AppVMs/service qubes using `default_netvm` (e.g. `sys-whonix`, `personal`, `work`, `untrusted`, which have low installation `qid`s) are running alongside a user-created emulated-NIC HVM (higher `qid`) that also uses `default_netvm`:
  1. The user runs `qubes-prefs default_netvm <new_running_netvm>`, `qubes-prefs default_netvm ''`, `qubes-prefs --default default_netvm`, or changes "Default net qube" in Qubes Global Config.
  2. Every lower-`qid` running PV/PVH/PV-HVM qube using `default_netvm` passes the pre-checks and executes `vm.detach_network()`, **destroying its live Xen vif** (and any lower-`qid` paused/preloaded qube writes `deferred-netvm-original`).
  3. The loop reaches the emulated-NIC HVM and raises `QubesVMNotHaltedError`.
  4. `property.__set__` / `__delete__` (`qubes/__init__.py:252-314`) aborts before updating `default_netvm` and **never fires `property-set:default_netvm` / `property-reset:netvm`**.
  5. Result: `default_netvm` stays on the old NetVM and every lower-`qid` running qube still reports `vm.netvm == <old_default_netvm>`, **yet all of those qubes have had their network interfaces silently detached and left offline**.
- **Note on why this is new**: The only pre-existing exception in `on_property_pre_set_netvm` was `not newvalue.is_running()` (`QubesVMNotStartedError`), which depends only on `newvalue` and therefore fails on the *very first* running qube in `self.domains` before any `detach_network()` call succeeds. The new stubdomain check depends on per-VM state of a later `vm` in `self.domains`.
- **Required fix**: Validate all affected VMs *before* detaching any VM. For example, factor the non-mutating precondition checks in `NetVMMixin` into a helper (or check all `vm.property_is_default("netvm")` domains in a first pass inside `Qubes.on_property_pre_set_default_netvm`, and return early in `on_property_pre_set_default_netvm` when `event == "property-pre-set:default_netvm" and newvalue == oldvalue`) before any `detach_network()` or `deferred-netvm-original` mutation runs. Add a unit test in `qubes/tests/app.py` with a running low-`qid` AppVM and a running high-`qid` emulated-NIC HVM both on `default_netvm`, asserting `QubesVMNotHaltedError` is raised **and** `mock_detach.assert_not_called()`.

### Defect 2 (Cross-component GUI bug): Qube Manager's right-click `Network` menu (`qubes-manager`) only catches `QubesValueError`, so `QubesVMNotHaltedError` triggers its fatal error dialog
- **Code path**: `qubes-manager` `qubesmanager/qube_manager.py:1063-1074` (`VmManagerWindow.set_network`) and `qubesmanager/utils.py:575-583` (`run_asynchronous`).
- **What breaks**:
  - `qvm-prefs` / Admin API (`qubesd` serializes any `QubesException`), `qubes-vm-settings` (`qubesmanager/settings.py:743`, catches `qubesadmin.exc.QubesException`), and `qubes-global-config` (`qubes_config/global_config/global_config.py:580`, catches `Exception`) all handle `QubesVMNotHaltedError` cleanly.
  - However, Qube Manager's main-window context menu (`Right-click qube -> Network -> <target>`, `qube_manager.py:1068-1070`) only catches `except exc.QubesValueError as ex:`. Because `QubesVMNotHaltedError` subclasses `QubesVMError(QubesException)` rather than `QubesValueError`, changing `netvm` from Qube Manager's right-click menu (the exact user workflow in `#10459` Step 6) escapes uncaught to `run_asynchronous`, which calls `loop_shutdown()` and pops up `"Houston, we have a problem... Whoops. A critical error has occurred. This is most likely a bug in Qubes Manager"`.
- **Assessment & handling**: Raising `QubesVMNotHaltedError` in `qubes-core-admin` is semantically idiomatic (matching `dispvm.py:907` `template`, `qubesvm.py:3229` `maxmem`, `devices.py:375`, `storage/__init__.py:828`). Do **not** change `qubes-core-admin` to raise `QubesValueError` just to appease a overly narrow `except` in `qubes-manager`; instead, note this in the review/tracker (or submit a separate 1-line fix on `qubes-manager` changing `except exc.QubesValueError` to `except exc.QubesException` at `qube_manager.py:1069` if appropriate under PR pacing rules).

### Defect 3 (Guard tightness & unit test gaps): `QubesVM.stubdom_xid` returns cached `_stubdom_xid` before checking `is_running()` / `offline_mode`
- **Code path**: `qubes/vm/qubesvm.py:1091-1114` vs `qubes/vm/mix/net.py:617-625`.
- **Detail**: `QubesVM.stubdom_xid` returns `self._stubdom_xid` immediately whenever `_stubdom_xid != -1` (line `1094`), *before* checking `self.virt_mode != "hvm"` (line `1097`), `not self.is_running()` (line `1100`), or `self.app.vmm.xs is None` (line `1103`). `_stubdom_xid` is reset to `-1` only when libvirt delivers `VIR_DOMAIN_EVENT_STOPPED` (`on_libvirt_domain_stopped`, line `1842`). Guarding the check in `on_property_pre_set_netvm` with `not self.app.vmm.offline_mode and not self.is_halted()` (or `self.is_running()`, matching lines `602-603` immediately above) avoids touching `self.app.vmm.xs` in offline mode or during any shutdown race before `VIR_DOMAIN_EVENT_STOPPED` is processed.
- **Unit test gaps in `test_147_netvm_change_emulated_nic`**:
  - Setting `vm._stubdom_xid = 5` directly bypasses `stubdom_xid`'s `virt_mode`/`is_running`/`xs.read` logic.
  - `xspy_ls` returns `None` (not `[]`) on `ENOENT`; `test_147` only tests `["0"]` and `[]`, not `None`, and does not test a halted VM or `default_netvm`.

### Defect 4 (Proof hygiene & unexplained `01:37:02` error): Published `scripts/09-extra.sh` does not match `logs/default-netvm-and-same-value-patched.log`
- **What happened**:
  - `logs/default-netvm-and-same-value-patched.log` (`extra-after/dom0.log`, recorded `01:35:35Z`–`01:37:23Z`) ends with:
    `qubes-prefs: error: Failed to access 'default_netvm' property` / `default_netvm restored to sys-firewall`.
  - Afterward, `09-extra.sh` was edited (moving `qvm-shutdown` *before* `[ "$(qubes-prefs default_netvm)" = "$ORIG_DEFAULT" ] || qubes-prefs default_netvm "$ORIG_DEFAULT"` and changing the message to `cleanup: $HVM halted, default_netvm is ...`) before running `extra-before` (`01:43:02Z`), and only the edited `09-extra.sh` was published in `proof/.../scripts/09-extra.sh`.
  - Why `01:37:02` actually failed: the earlier `09-extra.sh` ran `qubes-prefs default_netvm sys-firewall` while `default_netvm` was *already* `sys-firewall` and `e2e-if10-hvm` was still running. Because `newvalue is not self.netvm` was `False`, `on_property_pre_set_default_netvm` fell through to `e2e-if10-hvm.detach_network()` on the guest's unconnected (`state=1`) PV vif, which failed in libxl after a 10 s timeout (`libxenlight failed to detach network device`, wrapped by `qubesd` into `QubesPropertyAccessError: Failed to access 'default_netvm' property`), and even on running PV/PVH qubes `on_property_reset_netvm` (`if newvalue == oldvalue: return`) would have skipped re-attaching!
  - Per `qubes-maintainer-review` rule 1.4, every published log must match the exact published script that produced it. When re-testing after fixing Defect 1, re-run `09-extra.sh` cleanly on both builds so the published script and logs match verbatim.

### Defect 5 (Edge cases & overbroad prose claims): Reverse direction (`None -> NetVM`), MiniOS stubdomain, and QWT phrasing
1. **Reverse direction (`netvm = None` at boot -> `qvm-prefs hvm netvm <netvm>` while running)**:
   - When an HVM without PV network drivers boots with `netvm = None`, libvirt omits `<interface>` (`xen.xml:173`), libxl creates `0` stubdomain NICs (`libxl_dm.c:2090`), QEMU has no emulated NIC, and `/local/domain/<stubdom_xid>/device/vif` does not exist (`xs.ls` returns `None`).
   - With this patch, `qvm-prefs hvm netvm sys-firewall` **still succeeds**: `attach_network()` hot-plugs a PV-only vif (`libxl_nic.c:98-99`, `LIBXL_NIC_TYPE_VIF`) that the guest ignores, so `netvm` reports `sys-firewall` while the guest remains offline (noted in duplicate `#10574`).
   - Allowing `None -> NetVM` is reasonable because it fails closed (zero traffic leak) and preserves dynamic NetVM attach for PV-driver Linux HVMs booted with `netvm = None`. However, the commit message and PR body currently overclaim *"so that the netvm property never claims a path the traffic doesn't take"* / *"so `netvm` no longer shows a path the traffic doesn't take"*. Narrow that claim accurately to switching or disconnecting a running HVM whose stubdomain NIC is active.
2. **MiniOS stubdomain (`linux-stubdom` feature `False`)**:
   - MiniOS `ioemu` has no `/etc/qemu-ifdown` hook to remove `device/vif/0` on PV unplug, so every live `netvm` change on a running MiniOS-stubdom HVM is refused even with PV drivers. Since `linux-stubdom` defaults to `True` in R4.3 and MiniOS stubdomains are legacy, failing closed here is acceptable and is already disclosed in the planned PR body.
3. **Dual-NIC HVM (`xen_emul_unplug=ide-disks` without blacklisting `xen_netfront`)**:
   - Checked against `02-inspect.log`: both `xen_netfront` (`eth0`, state 4) and `8139cp` (`eth1`, stubdom vif state 4) exist simultaneously. Checking `/local/domain/<stubdom_xid>/device/vif` (rather than guest PV vif state) refuses the change here too, which is **security-correct** because the guest could otherwise bring `eth1` up and send traffic through the old NetVM.
4. **Windows with QWT phrasing & `#10459` context**:
   - In `#10459` (`Atrate`) and `#10574` (`jmynes`, using `qvm-create-windows-qube`), users hit this bug **with QWT installed** whenever QWT's optional PV network driver (`XenNetwork` / `PvDriversNetwork`) was not installed or active. Word the commit/PR example as *"for example Windows using the emulated network card, without QWT or without QWT's PV network driver"* rather than implying any QWT install avoids it.
5. **Surfaces verified clean (no regression)**:
   - PV and PVH qubes (`virt_mode != "hvm"` -> `stubdom_xid == -1`).
   - HVM with PV network drivers on default `linux-stubdom` (`device/vif` is `[]`; live switch `fwa -> fwb -> none -> fwa` works).
   - Halted HVMs (`stubdom_xid == -1`), `qvm-start`, `qvm-shutdown` (including NetVM `domain-pre-shutdown` / `domain-shutdown` / `domain-start`, which call `detach_network()` / `attach_network()` directly).
   - Named and unnamed disposables (including preloaded disposables: `dvmtemplate.py:171-180` refreshes outdated preloads via cleanup/recreate rather than mutating `disp.netvm` in place, and direct `netvm` mutation on a paused preloaded emulated-NIC HVM is properly refused before queuing an unapplyable `deferred-netvm-original`).

---

## 3. Maintainer-View Design Judgment

### Question
Would `qubes-core-admin`'s maintainers want `qubesd` to **refuse** the live `netvm` change, or would they expect the **stubdomain vif to be moved**, or a **warning** instead?

### Judgment: Refusing the live change in `qubes-core-admin` (`Related to QubesOS/qubes-issues#6829`) is the right design
1. **Direct maintainer evidence from `#6829` and duplicate `#10459`**:
   - On `#6829` (`2021-08-09`, `#issuecomment-895570872`) and `#10459` (`2025-12-13` `#issuecomment-3649631895`, `2026-01-07` `#issuecomment-3719553256`), `@marmarek` identified dynamic stubdomain NIC switching as an upstream Xen `libxl` + Linux stubdomain feature (`C: Xen`, `waiting for upstream`) that he plans to implement in Xen/stubdom himself, and asked for a Linux HVM reproducer using `xen_emul_unplug=ide-disks` + `module_blacklist=xen-netfront` (which IF10's test harness provides).
   - On `#10459` (`2026-01-13` to `2026-01-15`, five days before `@ben-grande` marked `#10459` as a duplicate of `#6829`), `@andrewdavidwong` (`#issuecomment-3746907171`, `#issuecomment-3752181913`) explicitly proposed this exact temporary behavior:
     *"As a temporary measure, attempting to changing the NetVM of a running [affected] qube should fail with an error message saying that the qube must be shut down before the NetVM can be changed... This way, Qubes OS will at least report the accurate state of the qube instead of misleading the user."*
   - `@ben-grande` (`#issuecomment-3750183572`, `#issuecomment-3755129181`) agreed and tried to implement that check, stopping only because checking `os=Windows` missed non-QWT HVMs and checking `virt_mode == "hvm"` blocked Linux HVMs with PV drivers. Checking `/local/domain/<stubdom_xid>/device/vif` in XenStore solves the exact detection problem `@ben-grande` hit.
2. **Why moving the stubdomain vif in `qubes-core-admin` would be rejected**:
   - Libvirt's libxl driver does not manage `<vm>-dm` as a libvirt domain, `libxl_nic.c` has no stubdomain NIC hotplug support, and `qubes-vmm-xen-stubdom-linux/rootfs/init` sets up `br0` (`qemu-ifup`) and `udhcpd` (`-I $net_gw`, `opt router $net_gw`) only once at boot from `dm-argv`.
   - Shelling out to `xl network-detach` / `xl network-attach` on `stubdom_xid` from Python behind libvirt's back would desynchronize libvirt/libxl state and still break `NetVM A -> NetVM B` routing because `br0` has no hotplug rule for a newly attached `ethX`, `udhcpd` keeps the old NetVM's gateway IP, and the guest sees no link flap to renew DHCP. Moving the vif belongs in `libxl` + `qubes-vmm-xen-stubdom-linux` (analogous to how audio switching required stubdomain support in `rootfs/qubes.SetAudioVM`).
3. **Why a warning instead of refusing would be wrong**:
   - `#6829`, `#10459`, and `#10574` are security-labelled specifically because users set `netvm` to `None` (e.g. before opening untrusted files/malware in `#10459`) or to a VPN/Tor gateway (`#6829`) and rely on dom0 (`qvm-ls`, Qube Manager, `qui-domains`) reporting the true isolation state. A warning that still mutates `vm.netvm` to `None` or `sys-whonix` leaves the UI lying and preserves the air-gap/clearnet leak.
4. **Commit linkage**:
   - Using `Related to QubesOS/qubes-issues#6829` (not `Fixes`) is mandatory so merging the fail-closed guard does not auto-close `#6829` while `libxl`/stubdomain hotplug remains open. Mentioning `#10459` (`#issuecomment-3746907171` / `#issuecomment-3755129181`) in the PR body will immediately give `@marmarek` and `@ben-grande` the context for why this PR fails closed in `qubes-core-admin`.

---

## 4. Required Changes Before Submitting the PR

1. **Fix `default_netvm` atomicity (`qubes/app.py` / `qubes/vm/mix/net.py`)**: Ensure `on_property_pre_set_default_netvm` validates all `vm.property_is_default("netvm")` domains before any domain executes `detach_network()` or sets `deferred-netvm-original` (and avoid detaching without re-attaching when `newvalue == oldvalue` on `property-pre-set:default_netvm`).
2. **Tighten the guard and unit tests (`qubes/vm/mix/net.py`, `qubes/tests/vm/mix/net.py`, `qubes/tests/app.py`)**:
   - Check `not self.app.vmm.offline_mode and not self.is_halted()` (or `self.is_running()`) explicitly before querying `self.stubdom_xid` / `self.app.vmm.xs.ls`.
   - Test `xs.ls` returning `None` (`ENOENT`), halted VMs, and `self.app.default_netvm` atomic failure when a low-`qid` running AppVM and high-`qid` running emulated-NIC HVM share `default_netvm` (`mock_detach.assert_not_called()`).
3. **Re-run live proof cleanly and keep `scripts/09-extra.sh` synced with its log**: Include a running PVH qube on `default_netvm` during the `qubes-prefs default_netvm` rejection test to prove live that other default-netvm qubes do **not** lose networking when the change is refused, and publish the exact script that produced every log.
4. **Tighten commit message & PR body prose**:
   - Do not claim `netvm` *never* shows an unreached path (note honestly that `None -> NetVM` on an HVM booted without a NetVM still only hot-plugs a PV vif, which has no leak risk).
   - Clarify the Windows example (*"Windows without QWT or without QWT's PV network driver"*) and briefly reference the `#10459` temporary-refusal discussion and Linux HVM reproducer request.
   - Note (or fix in a separate 1-line `qubes-manager` PR when pacing allows) that `qubesmanager/qube_manager.py:1069` catches `QubesValueError` rather than `QubesException` on right-click `Network` changes.
