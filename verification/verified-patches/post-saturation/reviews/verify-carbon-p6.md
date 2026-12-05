# Adversarial Security & Patch Review — Lane P6 (`qubesd`, NetVM/Firewall Stack, & Whonix 18)

- **Reviewer:** `gemini-4-carbon` (independent adversarial verifier)
- **Date:** 2026-12-05
- **Audited Target (read-only):** `/srv/qubes-lab/runs/post-sat-20261204/p6-qubesd-net-stack/` (`8` findings `P6-1`..`P6-8`, `13` patches)
- **Verification Workspace:** `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p6/`
  - Corrected patch set (`12` patches; `p6-08` retracted): `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p6/patches-fixed/`
  - Adversarial test suites: `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p6/tests/`
  - Verbatim failure log against P6's original patches: `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p6/pre_fix_p6_failures.log`
  - Verbatim post-fix pass log: `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p6/post_fix_verification.log`

---

## 1. Executive Verdict Summary

Out of Lane P6's **8 findings (`13` patches)**:
- **1 finding (`P6-8`, `1` patch) is COMPLETELY REFUTED (FALSE POSITIVE) and its patch BREAKS Whonix IPv6 Tor proxying.** Real `/usr/lib/systemd/systemd-socket-proxyd` splits `HOST:PORT` via `strrchr(arg_remote_host, ':')` and passes `node` straight to `getaddrinfo()` without stripping `[` or `]`. Upstream's unbracketed `fd19:c33d:88bc::10:9050` works 100%; `p6-08`'s bracketed `[fd19:c33d:88bc::10]:9050` fails 100% with `Failed to resolve host: Name or service not known`. **Retract `P6-8` and drop `p6-08` immediately.**
- **5 findings (`P6-1`, `P6-2`, `P6-3`, `P6-6`, `P6-7` — `8` patches) are real bugs worth fixing, but ALL 8 original patches failed adversarial testing** (including severe functional regressions in `p6-01`, `p6-02`, `p6-03`, and `p6-07`). Corrected, `git am --whitespace=error`-clean replacements are provided in `patches-fixed/`.
- **2 findings (`P6-4`, `P6-5` — `4` patches) PASSED all adversarial kernel `ip netns`, `nft`, `conntrack`, and `qubes-nmhook` tests unchanged.**
- **Strict QSB Threat-Model Placement (`01-in-qubes-threat-model-qsb` vs `02-outside-threat-model-worth-fixing`):** **0 of 8** meet the strict QSB bar as delivered (`P6-1`..`P6-7` -> **`02-outside-threat-model-worth-fixing`**, with `P6-2` flagged as the sole borderline QSB candidate *only after* replacing broken `p6-02` and capturing a live Qubes 4.3.2 `default-dvm` trace because `preload-dispvm-max = 1` **is** enabled by default on `dom0` in Qubes 4.3.2; `P6-8` -> **RETRACT**).

| Finding | Original Patch(es) | Patch Verdict | Adversarial Counterexample That Broke P6's Patch | Threat-Model Placement |
|---|---|---|---|---|
| **P6-1** | `p6-01-...-{main,r43}.patch` | **FAIL -> FIXED** | Rejecting `mode != MANUAL` with `ProtocolError` in `vm_device_attach()` breaks `qvm-device <cls> attach --persistent` (`qvm-usb`/`qvm-block`/`qvm-pci attach -p`), which sends `mode='required'` to `Attach` (`qubesadmin/tools/qvm_device.py:224-257`) and silently skips live attachment on running VMs even when `devices_denied == ""`. | **`02-outside-threat-model-worth-fixing`** (Non-QSB: requires non-default delegated `Attach` policy + non-default `devices_denied`) |
| **P6-2** | `p6-02-...-{main,r43}.patch` | **FAIL (CRITICAL REGRESSION) -> FIXED** | 1) In real `qubes.Qubes` (with `GUI`/`AUDIO` extensions loaded), `QubesVM.__init__` fires `domain-init` (`guivm-dom0`, `audiovm-dom0`) *before* `DispVM.__init__` runs `clone_properties()`, and `GUI`/`AUDIO` lack `clone-properties` handlers—so **every** preloaded DispVM on any template with `audiovm=None`, `guivm=None`, `guivm=sys-gui`, or `domain-add` tags (`qubeswhonix`) is **born with `is_preload_outdated() != {}`**, breaking preloading 100%! 2) Expiring an `expire=` `accept` rule makes `api_rule` become `None` on both `disp` and `appvm` (`[] == []`), failing to invalidate the preload despite `p6-02`'s commit message claim. | **`02-outside-threat-model-worth-fixing`** *(Borderline QSB candidate once fixed & live-traced: `preload-dispvm-max=1` IS default in Qubes 4.3.2, contrary to `report.md`, but transitional to admin policy-tightening)* |
| **P6-3** | `p6-03-...-{main,r43}.patch` | **FAIL -> FIXED** | 1) On `main`, cancelling inside `change_libvirt_state("STARTED")` (after `createWithFlags` spawned the paused Xen domain!) fails to `destroy()` the spawned domain before `storage.stop()` AND leaves a cancelled `Future` in `_lifecycle_waiter["STARTED"]`, crashing `end_lifecycle_waiter("STARTED")` with `InvalidStateError`. 2) `startup_task` leaks on `prohibit-start` & `libvirtError`. 3) `ImportEnd` checks `is_halted()` without `startup_lock` (racy during `storage.start()` on `r43`). | **`02-outside-threat-model-worth-fixing`** (Non-QSB: `dom0` `qubesd` lifecycle/reliability & Admin API race hardening) |
| **P6-4** | `p6-04-...-{main,r43}.patch` | **PASS (VERIFIED)** | Survived `ip netns` disabled/enabled IPv6 tests + `qubes-antispoof.nft` (`table ip6 qubes` raw prerouting) + `qubesagent/test_firewall.py` (`25/25`). | **`02-outside-threat-model-worth-fixing`** (Non-QSB: downstream IPv6 already dropped at `raw` by `qubes-antispoof.nft` and kernel `ip6_forwarding=0`) |
| **P6-5** | `p6-05-...-{main,r43}.patch` | **PASS (VERIFIED)** | Survived empty DNS (`drop` in `type nat`), single DNS, dual DNS, `sys.exit(100)`, `0`-flow `conntrack -D` (`rc=1`), active UDP/53 flow, active TCP/53 flow, RPM/DEB `conntrack` dependency check, and `qubes-nmhook` exit status checks. | **`02-outside-threat-model-worth-fixing`** (+ companion to `03-community-vpn-guides-leaks`; Non-QSB: Qubes ships no built-in NM VPN ProxyVM) |
| **P6-6** | `p6-06-onion-grater-...patch` | **MINOR FAIL -> FIXED** | Control-character check allowed `\r` anywhere in `line` and `(?P<cmd_arg_sep>\s*)` matched `\r`, allowing `b"DEL_ONION\rQUIT\r\n"` to smuggle bare `\r` straight to `stem`/Tor. | **`02-outside-threat-model-worth-fixing`** (Non-QSB: optional `40_*.yml` example profiles are disabled by default in Qubes-Whonix) |
| **P6-7** | `p6-07-whonix-firewall-...patch` | **FAIL -> FIXED** | 1) Emits substring `"tcp dport 9108 counter reject"`, **breaking upstream Whonix CI** (`tests/test_firewall_dry_run.sh` lines 254 & 328). 2) Matching only `127.0.0.1`/`::1` before `oifname "lo" accept` lets local `UID 1000` on Gateway bypass `timesync-fail-closed` via Gateway's own local IPs (`10.152.152.10:9050`, `[fd19:c33d:88bc::10]:9050`, `127.0.0.2:9108`), proven in live `ip netns`! 3) Left `nd-redirect` in `whonix-host-firewall:141`. | **`02-outside-threat-model-worth-fixing`** (Non-QSB: `timesync-fail-closed` and IPv6 are non-default; intra-VM hardening) |
| **P6-8** | `p6-08-anon-ws-disable-...patch` | **REFUTED / REJECT** | Real `systemd-socket-proxyd` (`src/socket-proxy/socket-proxyd.c:311-323`) uses `strrchr(arg_remote_host, ':')` + `getaddrinfo()` **without** bracket stripping. Upstream `fd19:c33d:88bc::10:9050` **SUCCEEDS**; `p6-08`'s `[fd19:c33d:88bc::10]:9050` **FAILS** (`Name or service not known`)! | **RETRACT COMPLETELY** (Not a bug; patch introduces total IPv6 breakage) |

---

## 2. Detailed Adversarial Findings & Required Patch Fixes

### 2.1 `P6-8` / `p6-08`: REFUTED False Positive — Patch Breaks All 9 IPv6 Tor Proxy Units
- **Root cause of false claim:** Lane P6's test (`TC_P6_8_AnonWsDisableStackedTor`) only ran a static regex (`r"^\[[0-9a-fA-F:]+\]:\d+$"`) against the `.service` files instead of executing `/usr/lib/systemd/systemd-socket-proxyd`.
- **Proof from upstream `systemd` C source (`src/socket-proxy/socket-proxyd.c`, `resolve_remote()`):**
  ```c
  service = strrchr(arg_remote_host, ':');
  if (service) {
          node = strndupa_safe(arg_remote_host, service - arg_remote_host);
          service++;
  }
  r = resolve_getaddrinfo(c->context->resolve, &c->resolve_query, node, service, &hints, ...);
  ```
  `systemd-socket-proxyd` splits on the **last** colon and passes `node` verbatim to `getaddrinfo()`, which rejects bracketed IPv6 literals (`[fd19:c33d:88bc::10]`) with `EAI_NONAME` (`Name or service not known`).
- **Live Linux kernel `ip netns` + `systemd-socket-proxyd` proof:**
  ```text
  UPSTREAM (unbracketed): target='fd19:c33d:88bc::10:9050' -> WORKS! Backend got b'SOCKS5_HELLO', client got b'SOCKS5_OK' | stderr=''
  P6-08 PATCH (bracketed): target='[fd19:c33d:88bc::10]:9050' -> BROKEN! TimeoutError: timed out | stderr='Failed to resolve host: Name or service not known'
  ```
- **Required action:** Delete `p6-08-anon-ws-disable-stacked-tor-ipv6-brackets.patch` and remove `P6-8` from the report (or record it under Negative/Refuted Checks).

---

### 2.2 `P6-2` / `p6-02`: Critical Preload-Breaking Tag Regression + Broken `expire=` Claim (`qubes-core-admin`)
- **Defect 1 — Always-outdated preloaded DispVMs on non-default `guivm`/`audiovm` or `domain-add` tags:**
  - Why Lane P6 missed it: `TC_P6_2` inherited from `TC_00_DispVM`, which uses a mock `TestApp` that does **not** load Qubes extensions (`qubes.ext.gui.GUI`, `qubes.ext.audio.AUDIO`).
  - What happens in real `qubesd` (`qubes.Qubes`):
    1. `DispVM.__init__()` calls `super().__init__()` (`QubesVM.__init__()`), which enables events and fires `domain-init` **before** `self.clone_properties(template, ...)` runs.
    2. `GUI.on_domain_init_load` adds `'guivm-dom0'` and `AUDIO.on_domain_init_load` adds `'audiovm-dom0'` (from `default_guivm` / `default_audiovm`).
    3. `self.clone_properties(template, ...)` copies `guivm` and `audiovm` via `_property_init()` and fires `'clone-properties'` — **never** `'property-set:guivm'` or `'property-set:audiovm'`. Neither `GUI` nor `AUDIO` handles `'clone-properties'`.
    4. `self.tags.update(template.tags)` only adds tags, never removing `'guivm-dom0'` or `'audiovm-dom0'`.
    5. Consequently, on **any** disposable template with `audiovm=None` (`qvm-prefs dvm audiovm ''`), `guivm=None`, `guivm=sys-gui`, `audiovm=sys-audio`, or where an extension such as `QubesWhonixExtension.on_domain_add` adds a tag on `domain-add`, `set(self.tags) != set(appvm.tags)` is **`True` the instant the DispVM is created**:
       ```text
       FAIL: dvm-noaudio: {'tags': ['audiovm-dom0']} != {} (dvm.tags=['guivm-dom0'], disp.tags=['audiovm-dom0', 'guivm-dom0'])
       FAIL: dvm-sysgui:  {'tags': ['guivm-dom0']} != {}   (dvm.tags=['audiovm-dom0', 'guivm-sys-gui'], disp.tags=['audiovm-dom0', 'guivm-dom0', 'guivm-sys-gui'])
       FAIL: dvm-nogui:   {'tags': ['guivm-dom0']} != {}   (dvm.tags=['audiovm-dom0'], disp.tags=['audiovm-dom0', 'guivm-dom0'])
       FAIL: dvm-ext:     {'tags': ['ext-auto-tag']} != {}
       ```
       Every `request_preload()` discards the preloaded DispVM and cold-boots a fallback DispVM while scheduling another doomed preload!
- **Defect 2 — `expire=` rule expiration does NOT mark preloaded DispVMs outdated:**
  - `p6-02`'s commit message and `report.md` claim expiring an `accept` rule invalidates preloaded DispVMs. In fact, `DispVM.__init__` clones `expire=<ts>` onto `disp.firewall.rules`, so once `<ts>` passes, `rule.api_rule` returns `None` on **both** `disp` and `appvm` (`self_fw_rules == appvm_fw_rules == []`), leaving `disp` (which booted its entire session with full internet access) marked valid (`{}`).
- **Verified fix (`patches-fixed/p6-02-qubes-core-admin-preload-dispvm-firewall-tags-{main,r43}.patch`):**
  1. Add `@qubes.ext.handler("clone-properties")` to `GUI` (`qubes/ext/gui.py`) and `AUDIO` (`qubes/ext/audio.py`, excluding `"clone-properties"` from `set_qubesdb_audiovm` before startup), fixing stale `guivm-dom0`/`audiovm-dom0` tags on all `DispVM`s and cloned VMs.
  2. Track `_had_expired_rule = True` in `Firewall._on_expire_timer()` / `_expire_rules()` and check `getattr(self.firewall, "_had_expired_rule", False) or any(r.expire and r.expire.expired for r in self.firewall.rules)` in `DispVM.is_preload_outdated()`.
  3. Snapshot `_preload_template_tags` and `_preload_self_tags` in `DispVM.mark_preload()` (falling back to `set(self.tags) != set(appvm.tags)` across `qubesd` restarts) so `domain-add` extension tags never cause false-positive preload churn.

---

### 2.3 `P6-1` / `p6-01`: Breaks `qvm-device <cls> attach --persistent` (`qubes-core-admin`)
- **Defect:** In `qubes-core-admin-client` (`qubesadmin/tools/qvm_device.py:224-257` on both `main` and `release4.3`, and tested in `qubesadmin/tests/devices.py::test_022_attach_required`), `qvm-device <cls> attach --persistent <vm> <dev>` constructs `DeviceAssignment(device, mode="required")` and calls `vm.devices[devclass].attach(assignment)` (`admin.vm.device.<cls>.Attach` with `mode='required'`) before calling `.assign(assignment)`.
- With `p6-01`'s `ProtocolError` in `vm_device_attach()`, `qvm-usb/qvm-block/qvm-pci attach --persistent` on a running VM (even when `devices_denied` is empty!) raises `ProtocolError`, which `qvm_device.py:258` (`except qubesadmin.exc.QubesException:`) catches and **silently skips live attachment to the running VM**!
- **Verified fix (`patches-fixed/p6-01-qubes-core-admin-devices-denied-bypass-{main,r43}.patch`):** Omit the `qubes/api/admin.py` `ProtocolError` rejection and keep only the `qubes/ext/admin.py` fix (`AdminExtension.on_device_attach()` unconditionally enforces `dest.devices_denied` regardless of `mode`). Non-denied `mode='required'` attaches succeed; denied devices are blocked with `PermissionDenied` across all modes (`manual`, `required`, `auto-attach`, `ask-to-attach`).

---

### 2.4 `P6-3` / `p6-03`: Unkilled Spawned Domain & `InvalidStateError` on `STARTED` Waiter Cancel (`qubes-core-admin`)
- **Defects proven in `TC_Adv_P6_3_StartCancelEdgeCases`:**
  1. **`main` Block 3 (`change_libvirt_state("STARTED")`):** `self.libvirt_domain.createWithFlags(VIR_DOMAIN_START_PAUSED)` executes *before* `change_libvirt_state.__aexit__` awaits the `STARTED` lifecycle future. Cancelling `start()` during that `await` enters Block 3's `except BaseException:`, which calls `storage.stop()` **without** destroying the newly spawned paused Xen domain, AND leaves a cancelled `Future` in `self._lifecycle_waiter["STARTED"]`, causing `end_lifecycle_waiter("STARTED")` to crash with `asyncio.exceptions.InvalidStateError: invalid state` when libvirt delivers `VIR_DOMAIN_EVENT_STARTED`.
  2. **`main` `startup_task` leaks:** `prohibit-start`, `_ensure_shutdown_handled()`, and `except libvirt.libvirtError:` exit `start()` without resetting `self.startup_task = None`.
  3. **`main` & `r43` `ImportEnd` race + `r43` `try/finally` cleanup:** `vm_volume_import_end()` checked `self.dest.is_halted()` without acquiring `self.dest.startup_lock` (on `r43`, `is_halted()` stays `True` throughout `storage.start()` until `createWithFlags()`!), and `r43`'s `except BaseException:` blocks awaited `domain-start-failed` before `qmemman_client.close()`, `storage.stop()`, and `self.kill()` without `try/finally`.
- **Verified fix (`patches-fixed/p6-03-qubes-core-admin-start-cancel-and-remove-race-{main,r43}.patch`):** Wraps `start()` body in `try/finally: self.startup_task = None`, tracks `domain_created = True` after `createWithFlags` to `destroy()` on Block 3 failure/cancel, clears `_lifecycle_waiter[event]` in `change_libvirt_state`'s `finally` and guards `not waiter.done()` in `end_lifecycle_waiter`, wraps cleanup in `try/finally` on both branches, and serializes `vm_volume_import_end` (`success=True`) under `self.dest.startup_lock`.

---

### 2.5 `P6-6` / `p6-06`: Bare-`\r` Smuggling in `cmd_arg_sep` (`onion-grater`)
- **Defect:** `p6-06` exempted `\r` across the entire `line` (`ch not in ("\t", "\r", "\n")`), while line 711 `(?P<cmd_arg_sep>\s*)` matches `\r`. Sending `b"DEL_ONION\rQUIT\r\n"` bypassed both checks and forwarded `'DEL_ONION\rQUIT'` to `controller.msg()`.
- **Verified fix (`patches-fixed/p6-06-onion-grater-post-sat-hardening.patch`):** Strip the single trailing `\r?\n` (`body = line[:-2] if line.endswith("\r\n") else line[:-1]`) and reject any `ord(ch) < 0x20 and ch != "\t"` or `ord(ch) == 0x7F` in `body`.

---

### 2.6 `P6-7` / `p6-07`: Upstream Whonix CI Failure + Gateway Local-IP Bypass (`whonix-firewall`)
- **Defect 1 — Breaks upstream `tests/test_firewall_dry_run.sh`:** Lines 254 & 328 of `whonix-firewall/tests/test_firewall_dry_run.sh` assert `assert_not_contains ... "tcp dport 9108 counter reject"`. `p6-07` emitted `add rule inet filter output skuid != 104 ip daddr 127.0.0.1 tcp dport 9108 counter reject`, matching that substring and failing upstream CI.
- **Defect 2 — Trivial `timesync-fail-closed` bypass via Gateway's own interface IPs:** On Linux, local processes connecting to *any* local IP on the machine (including Whonix-Gateway's `eth1`/`vif+` addresses `10.152.152.10`, `fd19:c33d:88bc::10`, `10.137.0.X`, or `127.0.0.2`, where Tor's `SocksPort` listens!) traverse `oifname "lo"`. Because `p6-07` only rejected `ip daddr 127.0.0.1` and `ip6 daddr ::1` before `oifname "lo" counter accept`, `UID 1000` connected directly in live Linux kernel `ip netns`:
  ```text
  u1000_gw4_9050=OPEN
  u1000_gw6_9050=OPEN
  u1000_lo2_9108=OPEN
  ```
- **Defect 3:** `usr/bin/whonix-host-firewall:141` still accepted `nd-redirect` on `output`.
- **Verified fix (`patches-fixed/p6-07-whonix-firewall-post-sat-ipv6-ndp-timesync.patch`):** Match `oifname "lo"` on all `timesync-fail-closed` port rejections, place `skuid != "${SDWDATE_USER}"` after `tcp dport 9108` (`oifname "lo" tcp dport 9108 skuid != "${SDWDATE_USER}" counter reject`), and drop `nd-redirect` in `whonix-host-firewall`. Post-fix live `ip netns` result: `u1000_gw4_9050=BLOCKED`, `u1000_gw6_9050=BLOCKED`, `u1000_lo2_9108=BLOCKED`, `sdwdate_lo_9108=OPEN`.

---

## 3. Strict QSB vs Non-QSB Threat-Model Evaluation (`P6-1`..`P6-8`)

1. **`P6-2` (`preload-dispvm` stale firewall & tags) — Important Correction to `report.md` + Placement:**
   - **Correction to `report.md`:** Lane P6 wrote *"affects users enabling Qubes 4.3 `preload-dispvm-max`"*. That understates exposure: in Qubes OS 4.3.2, **`preload-dispvm-max = 1` is enabled by default on `dom0`** (`qvm-features dom0`), meaning `default-dvm` has a preloaded `dispXXXX` running/paused out of the box with `action=accept` already loaded in `sys-firewall`. If a Qubes 4.3.2 user restricts `default-dvm`'s firewall in Qube Settings ("Limit outgoing connections") or removes a tag and then opens an untrusted file in a DisposableVM, the queued preloaded `dispXXXX` launches with the **old wide-open `sys-firewall` rules** for that first disposable session.
   - **Placement:** Keep in **`02-outside-threat-model-worth-fixing`** for now (until live-reproduced end-to-end on Qubes 4.3.2 with the corrected `p6-02` patch), while flagging it to the orchestrator as the **only borderline QSB candidate in Lane P6**: it affects a default Qubes 4.3.2 feature (`preload-dispvm-max=1`) across a Qubes-enforced boundary (`sys-firewall` / qrexec tags), though it only triggers across an admin policy-tightening transition for at most `preload-dispvm-max` (default `1`) already-queued disposable(s).
2. **`P6-1` (`devices_denied` bypass via `Attach` `mode`) -> `02-outside-threat-model-worth-fixing` (Non-QSB):**
   - Default Qubes 4.3.2 only grants `admin.vm.device.*.Attach` to `dom0` and leaves `devices_denied = ""`. Exploiting this requires both non-default Admin API delegation (`sys-gui` / management VM) and non-default `devices_denied` rules.
3. **`P6-3` (`QubesVM.start()` `CancelledError` / `Remove` / `ImportEnd`) -> `02-outside-threat-model-worth-fixing` (Non-QSB):**
   - `dom0` `qubesd` daemon state-machine and Admin API concurrency hardening; not triggerable by untrusted VMs in default Qubes OS.
4. **`P6-4` (`qubes-iptables` dead IPv6-disabled check) -> `02-outside-threat-model-worth-fixing` (Non-QSB):**
   - Downstream `vif+` IPv6 traffic is already dropped unconditionally at `prerouting priority raw` by `qubes-antispoof.nft` when IPv6 is disabled, and kernel `net.ipv6.conf.all.forwarding` is `0` by default.
5. **`P6-5` (`qubes-setup-dnat-to-ns` conntrack + `qubes-nmhook`) -> `02-outside-threat-model-worth-fixing` + `03-community-vpn-guides-leaks` (Non-QSB):**
   - Qubes OS does not ship a default NetworkManager VPN ProxyVM (`sys-whonix` uses Tor/`whonix-firewall`), and UDP/53 conntrack persistence only affects clients reusing a fixed source port continuously across DNS switches (though `qubes-nmhook` `down`/`dns-change` affects all subsequent queries on NM WireGuard teardown). High practical value for Qubes VPN ProxyVM users and community VPN guides, strictly non-QSB.
6. **`P6-6` (`onion-grater`) & `P6-7` (`whonix-firewall`) -> `02-outside-threat-model-worth-fixing` (Non-QSB):**
   - `40_cwtch.yml`, `40_haveno.yml`, `40_onionshare.yml`, `40_wahay.yml`, `40_bitcoind.yml`, `timesync-fail-closed`, and IPv6 are all non-default in Qubes-Whonix.
7. **`P6-8` (`anon-ws-disable-stacked-tor`) -> RETRACTED:**
   - False positive; patch breaks IPv6 proxying.

---

## 4. Corrected Patch Manifest (`verify-carbon-p6/patches-fixed/SHA256SUMS.txt`)

All 12 patches apply cleanly with `git am --whitespace=error` onto the pre-P6 stack and pass all adversarial, P6, and upstream test suites (`post_fix_verification.log`):

```text
c4c8034c1b9483714520cc750784ffafcb12e7ed9041d840a0eb28bc1b6c99db  p6-01-qubes-core-admin-devices-denied-bypass-main.patch
1889d76d4c91f48671a0ade303d1a7bd17da4b551b95962d6b0fe38f54ebd2b3  p6-01-qubes-core-admin-devices-denied-bypass-r43.patch
9b787f05ef518cf4f6ab2a66735d2cc9c0ba0e13fd3b85e40b2372e806624868  p6-02-qubes-core-admin-preload-dispvm-firewall-tags-main.patch
03c8690d83dcff83b9f1c8e6b22872f35505d3719c7f3777e5f8c8a2b6bd4de8  p6-02-qubes-core-admin-preload-dispvm-firewall-tags-r43.patch
b73426990f6d58803fb475dd66f044001afa89c0d89b95ffb122b136d0c3f9e3  p6-03-qubes-core-admin-start-cancel-and-remove-race-main.patch
afaddb23e41ca7ab605fdd02b39abce04c5ba9b5c1687042582d3da814479463  p6-03-qubes-core-admin-start-cancel-and-remove-race-r43.patch
87c9aa5fd060eae0cdd0c39b690355537f3b20fda0e798747b11f4ba770455ec  p6-04-qubes-core-agent-linux-ipv6-disabled-nft-main.patch
9c1354b60f8e9379bbe314d334d424c55c29ae9f95fd3570fb4d1c20f6371419  p6-04-qubes-core-agent-linux-ipv6-disabled-nft-r43.patch
ff969a0e1f4d5feadd97c30fa4116e1434bcac995493ae36faa26e4f5a6f9fd1  p6-05-qubes-core-agent-linux-dnat-dns-conntrack-and-nmhook-main.patch
f2e3b33ef073723ca77dbc8ce74fa5c01cd71b97170ffb5c8a9f20d76353210d  p6-05-qubes-core-agent-linux-dnat-dns-conntrack-and-nmhook-r43.patch
7f30411038ed9a0075c0f51111bfb7ec23441008dd11c2f5eb10dd03ba822d05  p6-06-onion-grater-post-sat-hardening.patch
8d719ca7de88245a8ff58a44b9799f4ad9ce46e2d6c073a3be0e7e528cedea26  p6-07-whonix-firewall-post-sat-ipv6-ndp-timesync.patch
```
