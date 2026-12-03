# Hostile Adversarial Security Review — Wave 1 Core Python, Firewall, Restore, Policy & CTAP Patches

- **Reviewed directory:** `/srv/qubes-lab/runs/wave1-core-python/out/` (`23` patches across `main` and `release4.3`)
- **Review workspace:** `/srv/qubes-lab/runs/adv-review-wave1/` on AWS (`Python 3.12.3`, `pytest 9.2.0`, `nftables v1.0.9`, `conntrack v1.4.8`, Linux `ip netns`)
- **Overall summary:** **8 PASS / 15 BLOCKED** (`23` total patches audited with executable Python, `nft -c -f`, `conntrack -L/-D`, and `ip netns` counterexamples)

---

## Strict Verdict Table (All 23 Patches)

| # | Patch File | Repo (`Branch`) | `git am --whitespace=error` (Standalone + Series) | Companion Patch Compat | Verdict | Exact `file:line` Counterexamples / Findings |
|---|---|---|---|---|---|---|
| 1 | `11318-qubes-core-admin-dispvm-firewall-main.patch` | `qubes-core-admin` (`main`) | PASS | PASS (`patches/qubes-core-admin.patch` both orders) | **BLOCKED** | `qubes/firewall.py:562` (`DispVM.on_domain_create_on_disk` -> `qubes/vm/dispvm.py:630`): `Firewall.save()` calls unguarded `asyncio.get_event_loop()`; when `offline_mode=False` and no thread event loop is set (Python 3.14 default per PEP 734 or `asyncio.set_event_loop(None)` / worker thread), saving inherited `expire=` rules crashes with `RuntimeError: There is no current event loop in thread 'MainThread'`. |
| 2 | `11318-qubes-core-admin-dispvm-firewall-r43.patch` | `qubes-core-admin` (`release4.3`) | PASS | N/A (`qubes-core-admin.patch` targets `main`) | **BLOCKED** | `qubes/firewall.py:642` (`DispVM.on_domain_create_on_disk` -> `qubes/vm/dispvm.py:503`): same unguarded `asyncio.get_event_loop()` `RuntimeError` crash in `Firewall.save()`. |
| 3 | `11319-qubes-core-admin-firewall-expire-reload-main.patch` | `qubes-core-admin` (`main`) | PASS | PASS (`patches/qubes-core-admin.patch` both orders) | **BLOCKED** | (1) `qubes/vm/mix/net.py:334-335` -> `qubes/firewall.py:480` -> `562`: when `firewall.xml` has 1 past `expire=` rule + 1 future `expire=` rule and `Qubes(store, offline_mode=False)` runs synchronously without a current event loop, `_on_expire_timer()` -> `self.save()` crashes `Qubes()` init with `RuntimeError`. (2) `qubes/vm/mix/net.py:334`: `self.firewall.rules` only catches `OSError`/`XMLSyntaxError` earlier, so valid XML with `<property name="expire">not_an_int</property>` raises uncaught `ValueError: bad expiration time` during `domain-load`, aborting `qubesd` startup for the entire host. (3) `qubes/firewall.py:480,486,560-566`: standalone `11319` leaves `Firewall.save()`'s `loop.call_later(..., self._expire_rules)` untracked (`_expire_timer = None`), leaking timers that crash on closed/removed VMs (`AttributeError: property 'name' have no default`) and scheduling duplicate timers alongside `_schedule_expire()`. |
| 4 | `11319-qubes-core-admin-firewall-expire-reload-r43.patch` | `qubes-core-admin` (`release4.3`) | PASS | N/A | **BLOCKED** | `qubes/vm/mix/net.py:337-338`, `qubes/firewall.py:524,530,606-612`: identical three blockers (`RuntimeError` on `Qubes()` init without event loop, uncaught `ValueError` on malformed `expire` aborting `qubesd` load, and standalone untracked/duplicate timer leak in `Firewall.save()`). |
| 5 | `11317a-qubes-core-admin-tag-created-vm-with-main.patch` | `qubes-core-admin` (`main`) | PASS | **FAIL** (`git am` conflict at `qubes/ext/admin.py:51` & `qubes/tests/ext_admin.py:84` vs `patches/qubes-core-admin.patch`) | **BLOCKED** | (1) **CRITICAL REGRESSION** at `qubes/ext/admin.py:81-86,133`: helper methods (`@staticmethod def _is_disallowed_created_vm_tag`, `_can_set_restore_in_progress_creator_tag`, `on_tag_created_vm_with_pre_set`) were inserted **between** `@qubes.ext.handler("admin-permission:admin.vm.feature.Set", "admin-permission:admin.vm.feature.Remove")` and `def on_feature_set_or_remove`! `on_feature_set_or_remove` lost its event-handler decorator and **never executes**: upstream test `qubes/tests/api_admin.py::TC_00_VMs::test_303_feature_prohibited` **FAILS**, any VM permitted `admin.vm.feature.Set` can set `PROHIBITED_FEATURES` (`deferred-netvm-original`, `preload-dispvm*`), and any untrusted `auto_cleanup=True` `disp1234` can set `tag-created-vm-with=backup-restore-in-progress` via `QubesAdminAPI` (`_can_set_restore_in_progress_creator_tag` is dead code). (2) `qubes/ext/admin.py:53`: conflicts with `patches/qubes-core-admin.patch` `[PATCH 4/4]` and leaves `"backup-restore-"` out of `PROTECTED_TAG_PREFIXES`, allowing `@tag:backup-restore-mgmt` to call `admin.vm.tag.Set +backup-restore-mgmt` on `@tag:backup-restore-in-progress` qubes. |
| 6 | `11317a-qubes-core-admin-tag-created-vm-with-r43.patch` | `qubes-core-admin` (`release4.3`) | PASS | N/A | **BLOCKED** | `qubes/ext/admin.py:77-82,129` and `qubes/ext/admin.py:50`: identical detached `@qubes.ext.handler` bug (`test_303_feature_prohibited` **FAILS**, `PROHIBITED_FEATURES` unprotected, `_can_set_restore_in_progress_creator_tag` dead code) and unprotected `admin.vm.tag.Set +backup-restore-*`. |
| 7 | `11317b-qubes-core-admin-client-paranoid-restore-main.patch` | `qubes-core-admin-client` (`main`) | PASS (standalone + `h08-01`) | N/A | **BLOCKED** | (1) `qubesadmin/backup/dispvm.py:223-229,303-308,563-573`: `create_dispvm()` assigns `self.dispvm` (`auto_cleanup=False` initially) **before** `self.dispvm.auto_cleanup = True` succeeds; if setting `auto_cleanup=True` fails (`QubesDaemonAccessError` or transient error), `finally:` calls `_remove_dispvm(self.dispvm)` which rejects `auto_cleanup == False` and leaves an orphan `disp-backup-restore` (`auto_cleanup=False`) that **permanently wedges all subsequent paranoid restores** (`clear_old_tags()` raises `Qube 'disp-backup-restore' already exists and is not a temporary auto-cleanup DisposableVM` even after policy is fixed). (2) `qubesadmin/backup/dispvm.py:416-436`: `_finalize_domain()` does not strip `anon-gateway`, `anon-vm`, or `whonix-*` tags planted directly via `admin.vm.tag.Set` (`85-admin-backup-restore.policy`). (3) Blocker 4 (`RESTORE_V3_REVIEW_BLOCKERS_2026-12-02.md`): `test_11317b_real_policy.py` still mocks inner archive extraction rather than testing a real benign backup archive. |
| 8 | `11317b-qubes-core-admin-client-paranoid-restore-r43.patch` | `qubes-core-admin-client` (`release4.3`) | PASS (standalone + `h08-01`) | N/A | **BLOCKED** | `qubesadmin/backup/dispvm.py:223-229,297-302,410-430,553-563`: identical `create_dispvm()` orphan self-wedging regression, unstripped `anon-gateway`/`anon-vm`/`whonix-*` tags, and missing real benign archive test. |
| 9 | `11317c-qubes-core-admin-duplicate-ip-firewall-main.patch` | `qubes-core-admin` (`main`) | PASS | **FAIL** (`git am` conflict at `qubes/vm/mix/net.py:684` vs `patches/qubes-core-admin.patch`) | **BLOCKED** | (1) **FIREWALL BYPASS & STATE CORRUPTION** at `qubes/vm/mix/net.py:593-608,619-628,647-657`: `domain-pre-spawn` (`on_pre_spawn`) runs at `qubes/vm/qubesvm.py:1590` **before** `_update_libvirt_domain()` (`1593`); when `self.libvirt_domain` is `None` (`VIR_ERR_NO_DOMAIN`), calling `vm.is_halted()` inside `_conflicting_firewall_owner()` overwrites `vm._power_state` from `"Transient"` back to `"Halted"` (`qubes/vm/qubesvm.py:2878`) and returns `True`, causing `reload_firewall_for_vm()` and `set_mapped_ip_info_for_vm()` to **skip writing `/qubes-firewall/<ip>/` and `/mapped-ip/<ip>`** when the legitimate owner of a legacy duplicate IP boots! (2) `qubes/vm/mix/net.py:815-824`: setting `vm.features["net.fake-ip"] = ""` (unset) or `"not-an-ip"` via `QubesAdminAPI` crashes with uncaught `ipaddress.AddressValueError` (not `QubesValueError`). (3) `qubes/vm/mix/net.py:93-95`: `_setter_netvm()` sets `cand_ip6 = None` when `property_is_default("ip6")` is `True`, allowing online duplicate IPv6 assignment (`fd09:24ef:4179::a89:3`) on `vm.netvm = netvm`. (4) Conflicts with `patches/qubes-core-admin.patch` `[PATCH 3/4]`. |
| 10 | `11317c-qubes-core-admin-duplicate-ip-firewall-r43.patch` | `qubes-core-admin` (`release4.3`) | PASS | N/A | **BLOCKED** | `qubes/vm/mix/net.py:93-95,597-612,623-632,651-661,818-827`: identical `on_pre_spawn` missing-firewall/power-state bug, uncaught `AddressValueError` on `net.fake-ip`, and default-`ip6` reconnect collision bypass. |
| 11 | `11320-qubes-core-agent-linux-nft-uplink-forward-main.patch` | `qubes-core-agent-linux` (`main`) | PASS | PASS (`qubes-core-agent-linux-firewall-leaks.patch` both orders) | **PASS** | Clean `nft -c -f` on `network/qubes-ipv4.nft` & `network/qubes-ipv6.nft`; verified in `ip netns` that `iifgroup 0 -> group 1 / tun0`, `iifgroup 2 -> tun0 / group 1`, `custom-forward`, and `related,established` replies work while unsolicited `iifgroup 1 -> tun0 / group 0` is dropped. |
| 12 | `11320-qubes-core-agent-linux-nft-uplink-forward-r43.patch` | `qubes-core-agent-linux` (`release4.3`) | PASS | PASS (`qubes-core-agent-linux-firewall-leaks.patch` both orders) | **PASS** | Identical to `main`; passes `nft -c -f` and `ip netns` packet tests. |
| 13 | `11321-qubes-core-agent-linux-conntrack-tightening-main.patch` | `qubes-core-agent-linux` (`main`) | PASS | PASS (`qubes-core-agent-linux-firewall-leaks.patch` both orders) | **BLOCKED** | (1) `qubesagent/firewall.py:320-332,354-361`: `conntrack_get_connections()` now collects non-TCP/UDP protocols (`sctp`, `dccp`, `udplite`), and `NftablesWorker.prepare_rules()` (`586-592`) restricts `specialtarget=dns` / `dstports` without `proto` strictly to `tcp` and `udp`, yet `is_blocked()` matches `dstports` and `specialtarget == 'dns'` without requiring `con_proto in ('tcp', 'udp')` when `rule.get('proto')` is absent — so `is_blocked([{'specialtarget': 'dns', 'action': 'accept'}, {'action': 'drop'}], ('sctp', '1.1.1.1', '53'), {})` returns `False` and leaves newly forbidden SCTP/DCCP/UDPLite `:53` tunnels alive in conntrack. (2) `qubesagent/firewall.py:358`: `con_dst not in dns_servers` compares raw strings rather than `ipaddress.ip_address`, falsely dropping active IPv6 DNS flows (`is_blocked(...) == True`) if `/etc/resolv.conf` contains an uncompressed IPv6 address (`2001:0db8:0:0:0:0:0:1`) while `conntrack -L` emits RFC 5952 compressed `2001:db8::1`. (NAT reply tuple handling at `258-267` and `conntrack -D --icmp-type/--icmpv6-type` were verified sound.) |
| 14 | `11321-qubes-core-agent-linux-conntrack-tightening-r43.patch` | `qubes-core-agent-linux` (`release4.3`) | PASS | PASS (`qubes-core-agent-linux-firewall-leaks.patch` both orders) | **BLOCKED** | `qubesagent/firewall.py:320-332,354-361`: identical `sctp`/`dccp`/`udplite` `:53` eviction bypass on `specialtarget=dns` and uncompressed IPv6 `dns_servers` string mismatch. |
| 15 | `h12-04-qubes-core-agent-linux-ipv6-l4proto-main.patch` | `qubes-core-agent-linux` (`main`) | PASS | PASS (`qubes-core-agent-linux-firewall-leaks.patch` both orders) | **PASS** | `qubesagent/firewall.py:547-549` maps `rule['proto'] == 'icmp'` to `'icmpv6'` before emitting `meta l4proto icmpv6`; verified with `nft --debug=netlink -c -f -` (`[ meta load l4proto => reg 1 ]` for `tcp`, `udp`, `icmpv6`) and `ip netns` IPv6 extension-header bypass tests. |
| 16 | `h12-04-qubes-core-agent-linux-ipv6-l4proto-r43.patch` | `qubes-core-agent-linux` (`release4.3`) | PASS | PASS (`qubes-core-agent-linux-firewall-leaks.patch` both orders) | **PASS** | Identical to `main`; passes `nft -c` and `ip netns` IPv6 extension-header tests. |
| 17 | `11324-qubes-desktop-linux-common-appicons-main.patch` | `qubes-desktop-linux-common` (`main`) | PASS | N/A | **PASS** | `qubesappmenus/__init__.py:566-567`: blocks all `/` traversal (`../`, absolute paths) and empty `menu-items` entries (`24 passed`). Non-blocking commit-message note: message claims `"."` and `".."` are skipped, whereas code maps them to `"..png"` / `"...png"` inside `dstdir` (cannot escape `dstdir`). |
| 18 | `11324-qubes-desktop-linux-common-appicons-r43.patch` | `qubes-desktop-linux-common` (`release4.3`) | PASS | N/A | **PASS** | `qubesappmenus/__init__.py:541-542`: identical to `main` (`16 passed`); same non-blocking commit-message wording note. |
| 19 | `h08-01-qubes-core-admin-client-qvm-template-main.patch` | `qubes-core-admin-client` (`main`) | PASS (standalone + `11317b`) | N/A | **PASS** | Enforces `enabled=` and `--repoid`/`--enablerepo`/`--disablerepo` consistently across `qrexec_repoquery()`, `download()`, and `install()` while preserving `@commandline` local RPMs (`124 passed, 2 skipped, 15 subtests passed`). |
| 20 | `h08-01-qubes-core-admin-client-qvm-template-r43.patch` | `qubes-core-admin-client` (`release4.3`) | PASS (standalone + `11317b`) | N/A | **PASS** | Identical logic on `release4.3` (`116 passed, 2 skipped, 15 subtests passed`). |
| 21 | `h02-qubes-core-qrexec-policy-main.patch` | `qubes-core-qrexec` (`main`) | PASS | PASS (`11331a-qubes-core-qrexec-daemon-safety-main.patch` both orders) | **BLOCKED** | (1) **FAIL-OPEN BYPASS** at `qrexec/policy/parser.py:651-662,703-710`: `DispVMTemplate.match()` and `DispVMTag.match()` check `dom.get("template") if "template" in dom else dom.get("default_dispvm")`, **but `qubes-core-admin`'s `SystemInfoCache.get_system_info()` (`qubes/api/internal.py:123-168`) never emits `"template"` in `system_info["domains"]`!** On real `system_info`, any `DispVM` whose DVM template has `default_dispvm=None` (e.g. `whonix-ws-17-dvm`) or a different `default_dispvm` (`disp5678.default_dispvm = fedora-dvm`) **bypasses `@dispvm:whonix-ws-17-dvm` Source deny rules -> `AllowResolution`**, and `@dispvm:@tag:<tag>` fails open when a tag is added to the DVM template after DispVM creation. (2) **CRASH** at `qrexec/tools/qrexec_policy_exec.py:109-125`: for non-dom0 `guivm`, `icon_domains_set = {self.request.source}` inserts raw `"uuid:<uuid>"` into `params["icons"]` (and omits the source VM's name when `template_for_dispvms=False`), causing `qrexec-policy-agent` (`qrexec/tools/qrexec_policy_agent.py:94`) `sanitize_domain_name("uuid:...", assert_sanitized=True)` to crash with `ValueError('Input string was expected to be sanitized, but was not.')`. |
| 22 | `h02-qubes-core-qrexec-policy-r43.patch` | `qubes-core-qrexec` (`release4.3`) | PASS | PASS (`11331a-qubes-core-qrexec-daemon-safety-r43.patch` both orders) | **BLOCKED** | `qrexec/policy/parser.py:649-660,701-708` and `qrexec/tools/qrexec_policy_exec.py:109-125`: identical real-`system_info` fail-open bypass on `@dispvm:<tpl>` / `@dispvm:@tag:<tag>` Source deny rules and `uuid:` source crash in `AgentAskResolution`. |
| 23 | `h07-qubes-app-u2f-ctap-main.patch` | `qubes-app-u2f` (`main`) | PASS | N/A | **BLOCKED** | (1) `qubesctap/ctap2.py:472-485`: `(0 & ~self._ALLOWED_PERMISSIONS) != 0` accepts `ClientPIN(permissions=0)` (invalid per CTAP 2.1 §6.5.5.7 `CTAP2_ERR_INVALID_PARAMETER`) and allows `GET_TOKEN_USING_PIN`/`GET_TOKEN_USING_UV` without mandatory `permissions` (or `GET_TOKEN_USING_PIN_LEGACY` with `permissions`). (2) `qubesctap/protocol.py:422-423`: despite claiming to *"Stop caching raw_ok bytes in CborResponseWrapper.from_bytes() so unknown CBOR keys from sys-usb are stripped"*, it still passes `raw_ok=cbor.encode(filtered)` using shallow `{k: decoded[k] for k in decoded if k in obj}`, smuggling arbitrary unknown nested CBOR keys from `sys-usb` inside `Info[4]`, `ClientPINResponse[1]`, and `AssertionResponse[1]/[4]`. |

---

## Detailed Counterexample Proofs & Remediation Guidance

### 1. `#11318` & `#11319` (`qubes-core-admin` Firewall Expiration & DispVM Persistence)

1. **`asyncio` Event Loop Crash (`11318` `qubes/firewall.py:562` / `642`; `11319` `qubes/firewall.py:480` -> `562` / `608`):**
   - In Python 3.14 (PEP 734) and in any Python 3.12/3.13 thread without `asyncio.set_event_loop(...)`, `asyncio.get_event_loop()` raises `RuntimeError` when no loop is running.
   - Outside a chroot, `VMMConnection.__init__` (`qubes/app.py:164-168`) defaults `offline_mode` to `False`.
   - In `11318`, `Firewall.save()` still calls `loop = asyncio.get_event_loop()` unguarded.
   - In `11319`, `_schedule_expire()` catches `RuntimeError`, **but `_on_expire_timer()` calls `self.save()`**, which hits the unguarded `asyncio.get_event_loop()` whenever `firewall.xml` has one expired rule and one still-future `expire=` rule:
     ```text
     Test 1 (no event loop + past & future expire): CRASHED with RuntimeError: There is no current event loop in thread 'MainThread'.
     Test 1b (Firewall.save() with no event loop): CRASHED with RuntimeError: There is no current event loop in thread 'MainThread'.
     ```
2. **Malformed `firewall.xml` Aborts `qubesd` Startup (`11319` `qubes/vm/mix/net.py:334` / `337`):**
   - `on_domain_load_firewall_expire()` catches `OSError` and `XMLSyntaxError`, then evaluates `self.firewall.rules` (`Firewall.load()`) **outside** `try/except`. Valid XML with a corrupt property (e.g. `<property name="expire">not_an_int</property>`) raises an uncaught `ValueError: bad expiration time` during `domain-load`, aborting `Qubes()` startup for all VMs.
3. **Standalone `11319` Untracked Timer Leak & Duplicate Timers (`qubes/firewall.py:480, 486, 560-566`):**
   - Without `11318`, `Firewall.save()` does not store `self._expire_timer` or cancel prior timers:
     ```text
     After save() in 11319 standalone, _expire_timer = None
     11319 standalone post-remove loop_excs: ["property 'name' have no default"]
     ```
   - **Fix:** Replace the inline `loop.call_later(...)` block inside `Firewall.save()` with `self._schedule_expire()` (guarded by `get_running_loop()` -> `get_event_loop()` inside `try/except RuntimeError`), remove redundant `_expire_rules()` or make `_expire_rules` an alias for `_on_expire_timer`, catch `(ValueError, qubes.exc.QubesException)` with `self.log.warning(...)` in `on_domain_load_firewall_expire()`, and reject symlinks/non-regular files (`os.path.islink` / `stat.S_ISREG`) before reading `firewall.xml`.

---

### 2. `#11317a`, `#11317b`, `#11317c` (`qubes-core-admin` & `qubes-core-admin-client`)

1. **`11317a` Detached `@qubes.ext.handler` Decorator (`qubes/ext/admin.py:81-86, 133` on `main`; `77-82, 129` on `release4.3`):**
   - Placing `@staticmethod def _is_disallowed_created_vm_tag` immediately beneath `@qubes.ext.handler("admin-permission:admin.vm.feature.Set", "admin-permission:admin.vm.feature.Remove")` stripped `on_feature_set_or_remove` of its handler registration!
   - Verified with upstream `pytest qubes/tests/api_admin.py -k feature` (which Wave 1 skipped, running only `qubes/tests/ext_admin.py`):
     ```text
     FAILED qubes/tests/api_admin.py::TC_00_VMs::test_303_feature_prohibited
     CRITICAL BUG 1: vm1 set PROHIBITED_FEATURE 'deferred-netvm-original'! vm1.features = {'deferred-netvm-original': 'evil'}
     CRITICAL BUG 2: untrusted disp1234 set tag-created-vm-with='backup-restore-in-progress'! disp1234.features = {'tag-created-vm-with': 'backup-restore-in-progress'}
     ```
   - In addition, `11317a` fails `git am` against `patches/qubes-core-admin.patch` (`[PATCH 4/4]`) and leaves `admin.vm.tag.Set +backup-restore-mgmt` allowed for `@tag:backup-restore-mgmt` on `@tag:backup-restore-in-progress` qubes:
     ```text
     Test 4 (11317a admin.vm.tag.Set +backup-restore-mgmt by restore DispVM): ALLOWED! victim.tags = ['audiovm-dom0', 'backup-restore-in-progress', 'backup-restore-mgmt', 'guivm-dom0']
     ```
2. **`11317b` `create_dispvm()` Partial-Failure Self-Wedge (`qubesadmin/backup/dispvm.py:223-229, 303-308`):**
   - Checks (a), (b), and (c) from `RESTORE_V3_REVIEW_BLOCKERS_2026-12-02.md` were verified passing when `create_dispvm()` completes.
   - However, when `add_new_vm('DispVM', 'disp-backup-restore', ...)` succeeds (`auto_cleanup=False`) and `self.dispvm.auto_cleanup = True` fails (`QubesDaemonAccessError` or transient error), `_remove_dispvm(self.dispvm)` refuses to delete `disp-backup-restore` (`Qube 'disp-backup-restore' is not a temporary auto-cleanup DisposableVM`), permanently wedging all future restores:
     ```text
     11317b partial create_dispvm failure: rc1 = 1 disp-backup-restore in domains? True
       Leftover disp-backup-restore: auto_cleanup = False tags = {'audiovm-dom0', 'created-by-admin-mgmt', 'guivm-dom0'}
       Subsequent restore with FIXED policy: rc2 = 1 (WEDGED!)
     ```
   - Also strip `anon-gateway`, `anon-vm`, and `whonix-*` (unless matching legitimate template/gateway expectations or blocked in `AdminExtension.on_tag_set_or_remove` for `backup-restore-mgmt`) and include a real benign backup archive test per Blocker 4.
3. **`11317c` Pre-Spawn Missing Firewall, `net.fake-ip` `AddressValueError`, and Default-`ip6` Collision (`qubes/vm/mix/net.py`):**
   - **Pre-spawn firewall skip (`593-608, 619-628, 647-657`):** When `vm1` (`_power_state == "Transient"`) fires `domain-pre-spawn` before `_update_libvirt_domain()` (`libvirt_domain is None`), `vm1.is_halted()` resets `vm1._power_state = "Halted"` (`qubes/vm/qubesvm.py:2878`) and returns `True`; if a halted duplicate-IP `vm2` exists in `qubes.xml`, `_conflicting_firewall_owner` returns `vm2`, skipping QubesDB firewall writes for `vm1`:
     ```text
     Refusing to overwrite /mapped-ip/10.137.0.210 for vm1: address is owned by vm2
     Refusing to overwrite /qubes-firewall/10.137.0.210/ for vm1: address is owned by vm2
     Test 3d: after v1_d.on_pre_spawn(), v1_d._power_state = Halted
     Test 3d: QubesDB firewall keys written for starting vm1: {}
     ```
   - **`net.fake-ip` crash (`815-824`):**
     ```text
     Test 3e payload=b'': UNCAUGHT DAEMON CRASH AddressValueError: Address cannot be empty
     Test 3e payload=b'not-an-ip': UNCAUGHT DAEMON CRASH AddressValueError: Expected 4 octets in 'not-an-ip'
     ```
   - **IPv6 reconnect collision (`93-95`):**
     ```text
     Test 3c (IPv6 default collision on reconnect): BYPASSED! vm1.ip6=fd09:24ef:4179::a89:3 == vm2.ip6=fd09:24ef:4179::a89:3 on test-net!
     ```

---

### 3. `#11320`, `#11321`, `H12-04` (`qubes-core-agent-linux`)

- **`11320` & `h12-04`: PASS** (both standalone, sequential, and combined in either order with `patches/qubes-core-agent-linux-firewall-leaks.patch`; verified with `nft -c -f`, `nft --debug=netlink -c`, and all 17 `ip netns` packet tests).
- **`11321`: BLOCKED (`qubesagent/firewall.py:320-332, 354-361`):**
  - NAT reply tuple parsing (`258-267`) and `conntrack -D` for `icmp`, `icmpv6`, `gre`, `sctp`, `[OFFLOAD]` were verified working in real `ip netns`.
  - However, in `is_blocked()`:
    1. When `rule` has `dstports` or `specialtarget == 'dns'` without `rule.get('proto')`, `NftablesWorker.prepare_rules()` (`586-592`) only emits `tcp` and `udp` rules, whereas `is_blocked()` does not check `con_proto in ('tcp', 'udp')`, returning `False` for `('sctp', '1.1.1.1', '53')` and failing to evict newly blocked SCTP/DCCP/UDPLite `:53` flows.
    2. `con_dst not in dns_servers` (`358`) compares unnormalized strings instead of `ipaddress.ip_address` objects, falsely treating active IPv6 DNS flows (`2001:db8::1`) as blocked (`True`) when `/etc/resolv.conf` uses uncompressed notation (`2001:0db8:0000:0000:0000:0000:0000:0001`).

---

### 4. `#11324`, `H08-01`, `H02`, `H07`

- **`11324` (`main` & `r43`): PASS** (non-blocking commit-message note: `"."` and `".."` become `"..png"` / `"...png"` inside `dstdir` rather than being skipped, which still stays strictly inside `dstdir`).
- **`h08-01` (`main` & `r43`): PASS** (`124 passed` on `main`, `116 passed` on `release4.3`).
- **`h02` (`main` & `r43`): BLOCKED:**
  1. `qrexec/policy/parser.py:651-662, 703-710`: relies on `dom.get("template")` in `system_info["domains"]`, which `qubes-core-admin` (`qubes/api/internal.py:123-168`) **does not emit**! Against real `SystemInfoCache.get_system_info(app)`:
     ```text
     Real system_info['domains']['disp1234'] keys: ['default_dispvm', 'guivm', 'icon', 'internal', 'label', 'name', 'power_state', 'relayvm', 'tags', 'template_for_dispvms', 'transport_rpc', 'type', 'uuid']
       disp1234 default_dispvm = None
     H02-03 FAIL-OPEN BUG: disp1234 (template=whonix-ws-17-dvm) bypassed '@dispvm:whonix-ws-17-dvm deny' -> AllowResolution!
     H02-03 FAIL-OPEN BUG: disp5678 (template=whonix-ws-17-dvm) bypassed '@dispvm:whonix-ws-17-dvm deny' -> AllowResolution!
     H02-03 @dispvm:@tag:late-tag FAIL-OPEN BUG: disp1234 bypassed deny -> AllowResolution!
     ```
     Fixing H02-03 end-to-end requires exporting `"template"` (for `DispVM`) in `qubes-core-admin` `SystemInfoCache.get_system_info()` (plus invalidating on `property-set:template` / `property-reset:template`).
  2. `qrexec/tools/qrexec_policy_exec.py:109-125`: `icon_domains_set = {self.request.source}` fails to normalize `"uuid:<uuid>"` via `parser.uuid_to_name(domains, self.request.source)`, omitting `'src-vm'` from `icons` and passing `'uuid:<uuid>'` to `qrexec-policy-agent`, where `sanitize_domain_name(..., assert_sanitized=True)` crashes with `ValueError('Input string was expected to be sanitized, but was not.')`.
- **`h07` (`main`): BLOCKED:**
  1. `qubesctap/ctap2.py:472-485`: accepts `ClientPIN(permissions=0)` (`(0 & ~0x03) == 0`) and fails to enforce `permissions is not None` on `GET_TOKEN_USING_PIN` (`0x09`) / `GET_TOKEN_USING_UV` (`0x06`) or `permissions is None` on `GET_TOKEN_USING_PIN_LEGACY` (`0x05`).
  2. `qubesctap/protocol.py:422-423`: still caches `raw_ok=cbor.encode(filtered)` with shallow `{k: decoded[k] for k in decoded if k in obj}`, preserving smuggled nested CBOR keys inside `Info[4]`, `ClientPINResponse[1]`, and `AssertionResponse[1]/[4]`.
