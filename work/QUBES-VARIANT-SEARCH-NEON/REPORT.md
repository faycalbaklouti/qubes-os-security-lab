# Variant Search Report: Qubes OS R4.4 and R4.3 (`qsb_yes` Ranks 1-18)

## Scope and Method

Every `qsb_eligible == yes` lead (ranks 1-18) from `work/QUBES-QSB-RANK-NEON/QSB-RANKED.tsv` was variant-searched across the full indexed R4.4 (`3,545` function records across `14` repos) and R4.3 delta (`2,197` function records across `11` repos) function index via `work/qubeswave/qubesidx.py` (`Qwen/Qwen3-Embedding-0.6B`, `23,672` call-graph edges).

For each of the 18 leads we executed:
- Two semantic `query` searches on both `--tree r44` and `--tree r43` (`-k 15` each)
- Function-level `similar` searches from the defective function(s) into both `r44` and `r43` (`-k 15` each)
- Call-graph `callers` and `callees` queries on the defective primitives/helpers
- Direct line-level inspection of top non-self candidates in `{r44,r43}/` and mechanical cross-checks across both source trees
- Deduplication against `work/qubeswave/ALL-LEADS.tsv` (`572` rows), `work/qubeswave/history.tsv` (`635` rows), `work/qubeswave/qsc-r44G-missed-defects.tsv`, and `work/qubeswave/qsc-r43D-missed-defects.tsv`

## Headline Result

- Leads searched: `18/18` (`qsb_yes` ranks 1-18)
- `VARIANTS.tsv` rows: `48` (`11` `new-variant`, `17` `already-tracked`, `20` `safe`)
- New QSB-eligible isolation breaks found: **`0`** (all `11` new variants are non-QSB legacy, opt-in, deferred-template, or functional/reliability bugs, confirming strong coverage of QSB-grade defects across the 18 source leads)

## Summary of New Variants (`11`)

| # | Source Lead | Candidate `file:line` | R4.4 | R4.3 | QSB | Failing Invariant |
|---|---|---|---|---|---|---|
| 1 | `Q44-G-0145-01` | `qubes-core-admin/qubes/ext/r3compatibility.py:103` | no | yes | no | Legacy R4.3 iptables generator places `RELATED,ESTABLISHED -j ACCEPT` before `-i vif+ -o vif+ -j DROP` and per-VM rules |
| 2 | `Q44-G-0145-01` | `qubes-core-agent-linux/network/iptables:37; qubes-core-agent-linux/network/ip6tables-enabled:37` | yes | yes | no | Legacy iptables/ip6tables rulesets place `RELATED,ESTABLISHED -j ACCEPT` before `QBS-FORWARD` and `-i vif+ -o vif+ -j DROP` |
| 3 | `Q44-G-0169-02` | `qubes-core-admin/qubes/storage/file.py:293` | yes | yes | no | `FileVolume.is_outdated()` always returns `False` (`r44:293`, `r43:305`), so preloaded disposables on opt-in `file` pools never refresh on template updates |
| 4 | `Q43-D-0087-03` | `qubes-core-admin/qubes/vm/templatevm.py:164` | yes | yes | no | `TemplateVM.on_property_set_child()` omits all `property-reset:*` events and `virt_mode`, failing to notify child dvm-templates to refresh preloads |
| 5 | `Q44-G-0114-03` | `qubes-core-admin/qubes/qmemman/systemstate.py:99` | yes | no | no | R4.4 `SystemState.save_mem()` compares `int` `info[0]["domid"]` against `str` `domid` (always `False`) and indexes `info["maxmem_kb"]` on a `list` (`TypeError`) |
| 6 | `Q44-G-0132-06` | `qubes-core-admin/qubes/vm/dispvm.py:417` | yes | no | no | `DispVM.__init__()` uses non-recursive `template.features.get("ephemeral-storage", False)`, and `_update_ephemeral_storage()` mixes `active=True` (`:506`) with `active=False` (`:509`) |
| 7 | `Q44-G-0132-06` | `qubes-core-admin/qubes/vm/templatevm.py:49` | yes | no | no | `TemplateVM.appvms` checks `vm.template is self` instead of `get_active_template(vm)`, so `on_template_domain_shutdown()` misses running dvm-templates with deferred template changes |
| 8 | `Q44-G-0132-06` | `qubes-core-admin/qubes/vm/qubesvm.py:335` | yes | no | no | `_default_kernelopts()` reads `self.template.kernelopts` instead of `get_active_template(self).kernelopts`, mismatching kernelopts against active template's kernel and rootfs |
| 9 | `Q44-G-0132-06` | `qubes-core-admin/qubes/ext/gui.py:190` | yes | yes | no | `GUI.on_domain_qdb_create()` (`:190`/`r43:160`) and `GUI.on_domain_start()` (`:226`/`r43:202`) use non-recursive `vm.features.get("gui", True)`, hanging `qubes.WaitForSession` on headless `gui=0` TemplateVMs |
| 10 | `Q44-G-0136-01` | `qubes-core-admin/qubes/vm/qubesvm.py:1583` | yes | no | no | All four `QubesVM.start()` cleanup blocks (`:1583,:1624,:1678,:1727`) catch `except Exception` (missing `asyncio.CancelledError`) and `:1740` clears `startup_task` outside `finally`, leaving `_power_state="Transient"`, active storage, and leaked `qmemman_client` when `cancel_start()` cancels startup |
| 11 | `Q44-G-0136-01` | `qubes-core-admin/qubes/vm/qubesvm.py:1646` | yes | yes | no | `QubesVM.start()` block 2 (`r44:1641-1684`, `r43:1496-1537`) stops storage and sets `_power_state="Halted"` without calling `libvirt_domain.destroy()` if an error occurs after `createWithFlags(VIR_DOMAIN_START_PAUSED)` |

---

## Detailed Analysis of New Variants

### NV-1: `qubes-core-admin/qubes/ext/r3compatibility.py:103` (from Rank 2 `Q44-G-0145-01`)
- **Affected:** `r44=no` (`write_iptables_qubesdb_entry` removed in R4.4), `r43=yes` (`qubes-core-admin/qubes/ext/r3compatibility.py:102-108`)
- **Failing invariant:** `write_iptables_qubesdb_entry()` writes `-A FORWARD -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT` at `:103` immediately before `-A FORWARD -i vif+ -o vif+ -j DROP` (`:107`) and before per-VM `/qubes-iptables-domainrules/<xid>` rules (`:111-167`). This is the exact iptables twin of `Q44-G-0145-01`: on an R4.3 NetVM using legacy iptables rules (`qubes-firewall` feature unset/0), a compromised AppVM can send forged ICMP errors referencing a sibling AppVM's established connection directly across `vif+ -> vif+`, bypassing inter-qube isolation and per-VM rules.
- **QSB assessment:** `no` -- default R4.3 NetVMs (`sys-firewall`, `sys-net`) advertise `qubes-firewall=1` and use nftables; legacy iptables compatibility is non-default and was removed in R4.4. Not covered by `Q43-D-0061-01` (timestamp leak at `:85`) or `Q43-D-0061-02` (QDB overflow at `:84`).

### NV-2: `qubes-core-agent-linux/network/iptables:37` and `qubes-core-agent-linux/network/ip6tables-enabled:37` (from Rank 2 `Q44-G-0145-01`)
- **Affected:** `r44=yes`, `r43=yes` (files identical in both trees)
- **Failing invariant:** Both legacy static rulesets place `-A FORWARD -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT` at line 37 ahead of `-A FORWARD -j QBS-FORWARD` (line 38) and `-A FORWARD -i vif+ -o vif+ -j DROP` (line 39).
- **QSB assessment:** `no` -- `qubes-core-agent-linux/network/qubes-iptables` invokes `nft -f /etc/qubes/qubes-{ipv4,ipv6}.nft` rather than `iptables-restore`, so these legacy files are dormant unless manually loaded by a custom setup.

### NV-3: `qubes-core-admin/qubes/storage/file.py:293` (from Rank 8 `Q44-G-0169-02`)
- **Affected:** `r44=yes` (`:293`), `r43=yes` (`:305`)
- **Failing invariant:** `FileVolume.is_outdated()` returns a hardcoded `False` (`return False  # avoid spamming the log with NotImplementedError`) without checking source/template volume freshness (unlike `ReflinkVolume.is_outdated()` at `reflink.py:245`, which checks `os.stat()`). Because `DispVM.is_preload_outdated()` (`dispvm.py:621-624`/`r43:464-467`) relies on `vol.is_outdated()`, preloaded disposables backed by a `file` storage pool never detect updated TemplateVM/DVMTemplate `root` or `private` volumes and continue serving stale images after updates.
- **QSB assessment:** `no` -- requires the opt-in `file` storage pool driver (default Qubes 4.3/4.4 uses LVM-thin).

### NV-4: `qubes-core-admin/qubes/vm/templatevm.py:164` (from Rank 9 `Q43-D-0087-03`)
- **Affected:** `r44=yes`, `r43=yes` (identical at `templatevm.py:164-188`)
- **Failing invariant:** `TemplateVM.on_property_set_child()` only registers handlers for `property-set:*` on 9 inherited properties (`default_user`, `kernel`, `kernelopts`, `vcpus`, `memory`, `maxmem`, `qrexec_timeout`, `shutdown_timeout`, `management_dispvm`). It omits all corresponding `property-reset:*` events and omits `property-set:virt_mode` / `property-reset:virt_mode` entirely (even though `_default_virt_mode()` at `qubesvm.py:261-268` inherits from template). Resetting any of those properties back to default on a TemplateVM or changing its `virt_mode` never fires `property-reset:<name>` on derived AppVMs or disposable templates, so `DVMTemplateMixin.on_dvmtemplate_property_changed()` never runs to refresh waiting preloaded disposables.
- **QSB assessment:** `no` -- requires admin action resetting a TemplateVM property or switching `virt_mode` while preloaded disposables wait (and compounds the dynamic-`getattr` miss in `Q43-D-0087-03`).

### NV-5: `qubes-core-admin/qubes/qmemman/systemstate.py:99` (from Rank 15 `Q44-G-0114-03`)
- **Affected:** `r44=yes`, `r43=no` (added in R4.4 for reboot memory reservation)
- **Failing invariant:** `qmemmand.py:236` calls `system_state.save_mem(domid=data_args[1])` with a string `domid` (e.g. `"5"`). Inside `SystemState.save_mem()` (`systemstate.py:98-104`), `info = self.xc.domain_getinfo(int(domid), 1)` returns a list of dicts whose `info[0]["domid"]` is an `int`. Line 99 tests `if not info or info[0]["domid"] != domid:`, which compares `int != str` and is always `True`, causing `save_mem()` to always log `"domain was removed before saving memory"` and return `False`. Even if `int(domid)` were used, line 102 computes `mem_size = info["maxmem_kb"] * 1024`, indexing a `list` with a `str` (`TypeError`).
- **QSB assessment:** `no` -- functional/reliability defect in R4.4 reboot memory reservation; does not break cross-qube isolation.

### NV-6: `qubes-core-admin/qubes/vm/dispvm.py:417` (and `:506,:509`) (from Rank 17 `Q44-G-0132-06`)
- **Affected:** `r44=yes`, `r43=no` (`ephemeral-storage` and deferred templates are R4.4-only)
- **Failing invariant:** Two closely linked defects in R4.4 `ephemeral-storage` handling:
  1. `DispVM.__init__()` at `:417` checks non-recursive `if template.features.get("ephemeral-storage", False):` instead of `template.features.check_with_template("ephemeral-storage", False)` (exact sibling of `:616` in `Q44-G-0132-06`), omitting `_set_ephemeral_storage_config()` at creation when `ephemeral-storage` is set on the `TemplateVM` (later patched up for fresh boots by `_update_ephemeral_storage()` at `start()`).
  2. `_update_ephemeral_storage()` checks `self.features.check_with_template("ephemeral-storage", False)` with default `active=True` at `:506`, but checks `self.features.check_with_template("supported-feature.ephemeral-storage", False, active=False)` at `:509`. If a halted named DispVM is still bound to an active `old-tpl` root volume lacking ephemeral-storage support while its running dvm-template has a deferred switch to a supporting `new-tpl`, `:509` follows `template` (`new-tpl`), passes the support guard, and boots the disposable with ephemeral-storage layout on the unsupported `old-tpl` rootfs.
- **QSB assessment:** `no` -- `:417` is recovered on fresh `start()`, and the `:506`/`:509` mismatch requires a halted named DispVM + running dvm-template with a deferred template switch across an unsupported/supported TemplateVM pair.

### NV-7: `qubes-core-admin/qubes/vm/templatevm.py:49` (from Rank 17 `Q44-G-0132-06`)
- **Affected:** `r44=yes`, `r43=no` (deferred templates introduced in R4.4)
- **Failing invariant:** `TemplateVM.appvms` (`templatevm.py:49`) yields VMs matching `vm.template is self` instead of checking `get_active_template(vm)` (unlike `VMCollection.get_vms_based_on()` at `app.py:860` and `DVMTemplateMixin.dispvms` at `dvmtemplate.py:62`). When a running dvm-template has a deferred template switch (`active_template = old-tpl`, `template = new-tpl`) and `old-tpl` receives security updates and shuts down, `old-tpl.on_template_domain_shutdown()` (`templatevm.py:112-123`) iterates `self.appvms`, completely misses the dvm-template, and fails to refresh its waiting preloaded disposables still running on `old-tpl`.
- **QSB assessment:** `no` -- requires an active running dvm-template with a pending deferred template switch at the time `old-tpl` shuts down.

### NV-8: `qubes-core-admin/qubes/vm/qubesvm.py:335` (from Rank 17 `Q44-G-0132-06`)
- **Affected:** `r44=yes`, `r43=no` (deferred templates introduced in R4.4)
- **Failing invariant:** `_default_kernelopts()` (`qubesvm.py:335`) returns `self.template.kernelopts` instead of `get_active_template(self).kernelopts`, whereas sibling default helpers `_default_virt_mode()` (`:265`) and `default_with_template()` (`:281`, used by `kernel`, `maxmem`, `qrexec_timeout`, etc.) resolve `get_active_template(self)`. A VM or disposable whose template has a deferred switch therefore pairs the deferred template's `kernelopts` with the active template's `kernel` and `root` volume.
- **QSB assessment:** `no` -- requires a running VM/dvm-template with a deferred template switch and differing `kernelopts`.

### NV-9: `qubes-core-admin/qubes/ext/gui.py:190` (and `:226`) (from Rank 17 `Q44-G-0132-06`)
- **Affected:** `r44=yes` (`:190,:226`), `r43=yes` (`:160,:202`)
- **Failing invariant:** `GUI.on_domain_qdb_create()` and `GUI.on_domain_start()` evaluate `gui = bool(guivm and vm.features.get("gui", True))` using non-recursive `features.get()` instead of `check_with_template("gui", True)` (unlike `DispVM.on_domain_started_dispvm()` at `dispvm.py:717`, which uses `self.features.check_with_template("gui", False)`). Because `core_features.py:94,221-225` records `gui=0` on headless TemplateVMs, AppVMs/DispVMs derived from a `gui=0` TemplateVM inherit `/qubes-gui-enabled = "True"` in QubesDB. Inside the guest, `qubes.WaitForSession` (`r44` `qubes-core-qrexec/qubes-rpc-base/qubes.WaitForSession:7`; `r43` `qubes-core-agent-linux/qubes-rpc/qubes.WaitForSession:4`) sees `/qubes-gui-enabled == "True"` and loops indefinitely waiting for `/var/run/qubes/qrexec-server.$user.sock`.
- **QSB assessment:** `no` -- functional hang on headless `gui=0` templates without an isolation break.

### NV-10: `qubes-core-admin/qubes/vm/qubesvm.py:1583` (`:1583,:1624,:1678,:1727,:1740`) (from Rank 18 `Q44-G-0136-01`)
- **Affected:** `r44=yes`, `r43=no` (`cancel_start()` and `startup_task` were added in R4.4)
- **Failing invariant:** `QubesVM.cancel_start()` (`:1524`, called by `shutdown()` at `:2033`, `kill()` at `:2117`, and `_domain_stopped_coro()` at `:1944`) cancels `self.startup_task` with `asyncio.CancelledError` (`BaseException`, not `Exception`). All four cleanup handlers in `QubesVM.start()` (`:1583`, `:1624`, `:1678`, `:1727`) catch only `except Exception as exc:`, and `self.startup_task = None` (`:1740`) sits outside any `finally:` block. Cancelling startup before `createWithFlags` (e.g., while awaiting `netvm.start()`, `request_mem()`, `storage.start()`, or `domain-pre-spawn`) skips `notify_failed_startup()`, leaves `self._power_state = "Transient"` instead of `"Halted"`, skips `self.storage.stop()`, and (in block 1, `:1618-1623`) skips `qmemman_client.close()`. When triggered from `QubesVM.shutdown()` (`:2033`), the subsequent `if self.is_halted():` check (`:2035`) sees `"Transient"` (`False`) and runs `xl shutdown -F` on a nonexistent domain. Cancelling via `shutdown()` after `resume()` skips `:1727` teardown and restores `_power_state = "Transient"` if the guest ignores ACPI shutdown.
- **QSB assessment:** `no` -- admin-triggered `shutdown()`/`kill()` cancellation during startup causing state corruption and resource leaks (graceful `shutdown()` on an uncooperative guest already times out and requires `qvm-kill`).

### NV-11: `qubes-core-admin/qubes/vm/qubesvm.py:1646` (`r44:1641-1684`, `r43:1496-1537`) (from Rank 18 `Q44-G-0136-01`)
- **Affected:** `r44=yes` (`:1641-1684`), `r43=yes` (`:1496-1537`)
- **Failing invariant:** In `QubesVM.start()` block 2, `self.libvirt_domain.createWithFlags(libvirt.VIR_DOMAIN_START_PAUSED)` is followed inside the same `try` block by `self.create_xs_entries(self.libvirt_domain.ID())` (`r44:1646`), `change_libvirt_state` exit (`r44:1640`), and `property-reset:{xid,stubdom_xid,start_time}` (`r44:1652-1656`, `r43:1501-1505`). If any exception occurs after `createWithFlags` succeeds, the `except libvirt.libvirtError` / `except Exception` handlers call `self.storage.stop()` and (in R4.4) set `self._power_state = "Halted"` without calling `self.libvirt_domain.destroy()`, leaking a paused Xen domain backed by stopped storage.
- **QSB assessment:** `no` -- guest vCPUs are still paused (`VIR_DOMAIN_START_PAUSED`) so this is not guest-triggerable; reliability/cleanup bug only.

---

## Per-Lead Search Log (Ranks 1-18)

### Rank 1: `Q43-D-0006-02` (`qubes-gui-daemon/gui-daemon/xside.c:2995` / `restack_windows`)
- **Queries run:** `query(r44,r43)` `"XQueryTree enumerate windows restack screen locker or window list"` & `"unbounded guest window creation limit check in gui daemon or icon updater"`; `similar(r44,r43)` `xside.c:restack_windows`, `xside.c:handle_create`; `callers(r44,r43)` `XQueryTree`, `restack_windows`, `XCreateWindow`; `callees(r44)` `restack_windows`.
- **Top hits inspected:**
  - `qubes-gui-daemon/window-icon-updater/icon-receiver:199` (`safe`): only other `QueryTree(root)` call in either tree; guarded by `if not client_list:`, unreachable under default Xfwm4 where `_NET_CLIENT_LIST` is populated (`:196` bug already in `Q44-G-0022-04`).
  - `qubes-gui-daemon/gui-daemon/xside.c:3746` (`should_keep_on_top`), `:3780` (`restack_windows`), `:3249` (`handle_create`), `:3313` (`check_window_references`) (`already-tracked`: `Q44-G-0011-03`, `Q44-G-0011-04`, `Q44-G-0012-03`, `Q44-G-0010-03`, `Q44-G-0010-04`, `Q44-G-0012-01`, `Q44-G-0004-01`).

### Rank 2: `Q44-G-0145-01` (`qubes-ipv4.nft:26`, `qubes-ipv6.nft:32`, `firewall.py:661`)
- **Queries run:** `query(r44,r43)` `"nftables iptables ct state related established accept before drop or firewall chain"` & `"firewall forward input prerouting chain icmp conntrack drop vif isolation"`; `similar(r44->r44,r43)` `qubes-ipv4.nft:<nft-ruleset>`, `firewall.py:NftablesWorker.init`; `callers(r44,r43)` `run_nft`; `callees(r44)` `NftablesWorker.init`.
- **Top hits inspected:**
  - `qubes-core-admin/qubes/ext/r3compatibility.py:103` (**`new-variant`**, R4.3-only, non-QSB): see NV-1.
  - `qubes-core-agent-linux/network/iptables:37` & `network/ip6tables-enabled:37` (**`new-variant`**, R4.4 & R4.3 dormant legacy files, non-QSB): see NV-2.
  - `qubes-core-agent-linux/network/qubes-ipv4.nft:15` & `qubes-ipv6.nft:20` (`input` chains, `safe`): IPv4 drops vif UDP/68 at `:14` before `:15` and accepts all vif ICMP at `:16`; IPv6 `_icmpv6` drops only `nd-router-advert` and `nd-redirect` which Linux `nf_conntrack_icmpv6` never marks `RELATED`.
  - `qubes-core-agent-linux/network/qubes-antispoof.nft:11` & `qubes-ipv6-disabled.nft:9` (`safe`): priority raw antispoof runs before conntrack; `qubes-ipv6-disabled.nft` drops all forwarded packets (`qubes-iptables` loading bug already in `Q44-G-0145-02`).

### Rank 3: `Q43-D-0034-01` (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:698`)
- **Queries run:** `query(r44,r43)` `"temporary qrexec policy file allow service across untrusted VM RPC call"` & `"attach device run_service_for_stdio without timeout holding lock or policy"`; `similar(r44,r43)` `core3ext.py:USBDeviceExtension.on_device_attach_usb`; `callers(r44,r43)` `allow_usb_service`, `run_service_for_stdio`; `callees(r44)` `on_device_attach_usb`.
- **Top hits inspected:**
  - `qubes-core-admin/qubes/ext/pci.py:516` (`r43:506`) (`already-tracked`: `Q44-G-0111-01`, `Q43-D-0060-01`).
  - `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:752` (`r43:786`) (`already-tracked`: `Q44-G-0076-04`).
  - `qubes-core-admin/qubes/ext/audio.py:109` (`safe` wrt temporary-policy invariant): no other component writes temporary `/run/qubes/policy.d` or `/etc/qubes-rpc/policy` files across guest RPCs; `set_stubdom_audiovm_domid()` redirects stdio to `DEVNULL` and runs via `ensure_future`. All remaining `run_service_for_stdio` callers (`admin.py:_load_backup_profile`, `storage/__init__.py:resize`, `dispvm.py:wait_operational_preload`, `net.py:apply_deferred_netvm`, `qubesvm.py:suspend/resume`, `qubesappmenusext`, `mic.py`) are already tracked in `ALL-LEADS.tsv`.

### Rank 4: `Q44-G-0141-05` (`qubes/vm/mix/net.py:397`, `qubes/vm/qubesvm.py:1830`)
- **Queries run:** `query(r44,r43)` `"deferred change while VM paused applied on domain-unpaused or domain-resumed"` & `"unpause resume libvirt domain before firing event or detaching device network"`; `similar(r44,r43)` `net.py:apply_deferred_netvm`, `qubesvm.py:unpause`; `callers(r44,r43)` `apply_deferred_netvm`, `unpause`; `callees(r44)` `apply_deferred_netvm`.
- **Top hits inspected:**
  - `qubes-core-admin/qubes/vm/dispvm.py:1113` (`r43:911`, `DispVM.use_preload` / `get_preload`) (`already-tracked`: `Q44-G-0133-02`, `Q43-D-0080-01`).
  - `qubes-core-admin/qubes/vm/qubesvm.py:2207` (`r43:1794`, `QubesVM.resume`) (`safe`): for `Suspended` VMs `is_paused()` is `False` so `netvm` changes detach immediately without deferral; for `Paused` VMs it calls `unpause()` (the source lead).
  - `qubes-core-admin/qubes/vm/appvm.py:79` (`apply_deferred_template`, R4.4) (`already-tracked`: gated on `is_halted()`, defects tracked in `Q44-G-0131-02/03/04`).

### Rank 5: `Q43-D-0088-01` (`qubes/vm/mix/net.py:407`)
- **Queries run:** `query(r44,r43)` `"skip detach revoke cleanup or firewall update when is_fully_usable or qrexec not running"` & `"check is_fully_usable or is_qrexec_running before security state transition"`; `similar(r44,r43)` `net.py:on_domain_unpaused_net`; `callers(r44,r43)` `is_fully_usable`, `is_qrexec_running`; `callees(r44)` `on_domain_unpaused_net`.
- **Top hits inspected:**
  - `qubes-core-admin/qubes/vm/dispvm.py:856` (`r43:681`, `DispVM.on_domain_unpaused`) (`already-tracked`: `Q44-G-0133-02` covers skipping `use_preload()` on `!is_fully_usable()`).
  - `qubes-core-admin/qubes/vm/qubesvm.py:1907` (`on_libvirt_domain_resumed`, `r43:2489` `get_power_state`) and `:2308` (`run_service`) (`safe`): only maps state to `"Transient"` or checks qrexec transport readiness; does not skip revocation or detachment.

### Rank 6: `Q44-G-0013-02` (`qubes-gui-daemon/gui-daemon/xside.c:5420`)
- **Queries run:** `query(r44,r43)` `"signal handler flag reload_requested checked outside busy vchan event loop starvation"` & `"force_on_screen clamp window coordinates monitor layout root_width override_redirect"`; `similar(r44->r44,r43)` `xside.c:force_on_screen`, `xside.c:reload`, `xside.c:main`; `callers(r44,r43)` `force_on_screen`, `reload`; `callees(r44)` `reload`.
- **Top hits inspected:**
  - `qubes-core-qrexec/daemon/qrexec-daemon.c:1799` (`r43:1806`) (`already-tracked`: `Q44-G-0032-01`, `Q43-D-0019-01`, `Q43-D-0019-02`; same pattern in `db-daemon.c:541` tracked in `Q44-G-0057-01` and `pacat-simple-vchan.c:454` in `Q44-G-0017-02`).
  - `qubes-core-agent-linux/qubesagent/firewall.py:364` (`safe`): `reload_requested` is checked at the top of every single-watch iteration with no inner drain loop.
  - `qubes-gui-daemon/screen-layout-handler/watch-screen-layout-changes.c:73` (`safe`): `XPending` drains only trusted dom0 `RRScreenChangeNotifyMask` events. Note also `xside.c:2190` (`r43:1936`) typo `(y < 0 && w + h <= 0)` fails safe by clamping rather than bypassing `force_on_screen()`.

### Rank 7: `Q44-G-0147-03` (`qubes-core-agent-linux/network/vif-route-qubes:224`)
- **Queries run:** `query(r44,r43)` `"delete nft element ip route neighbour or firewall rule on vif offline teardown race"` & `"cleanup remove shared IP or element without checking if still in use by another interface"`; `similar(r44->r44,r43)` `vif-route-qubes:<script-main>`; `callers(r44)` `conntrack_purge`; `callees(r44)` `vif-route-qubes:<script-main>`.
- **Top hits inspected:**
  - `qubes-core-agent-linux/qubesagent/firewall.py:466` (`NftablesWorker.update_connected_ips`, `safe`): atomically flushes and rebuilds prerouting/postrouting IP sets from dom0's authoritative `/connected-ips` (`visible_ip` issue already tracked in `Q44-G-0141-03`/`Q43-D-0088-04`).
  - `qubes-core-agent-linux/network/vif-qubes-nat.sh:48` and `vif-route-qubes:246` (`safe`): netns is keyed by `${vif}-nat` and `ip route del` is scoped to `dev "$vif"`, avoiding cross-vif deletion.

### Rank 8: `Q44-G-0169-02` (`qubes-app-linux-split-gpg2/splitgpg2/__init__.py:424`)
- **Queries run:** `query(r44,r43)` `"check directory st_mtime cache freshness skip rebuild reload keyring or config"` & `"gpg keyring subkey private-keys copy or cache refresh check"`; `similar(r44->r44,r43)` `splitgpg2/__init__.py:GpgServer.load_config`; `callers(r44)` `setup_subkey_keyring`, `load_config`; `callees(r44)` `load_config`.
- **Top hits inspected:**
  - `qubes-core-admin/qubes/storage/file.py:293` (`r43:305`) (**`new-variant`**, R4.4 & R4.3, non-QSB): see NV-3.
  - `qubes-core-admin/qubes/storage/reflink.py:194,:245` (`r43:199,:250`) (`safe`): stats flat image files via `st_mtime_ns` + `st_size`; `splitgpg2` timer (`:624`) tracked in `VAR-03` and `split-gpg` v1 timers in `Q44-G-0164-01`/`02`.

### Rank 9: `Q43-D-0087-03` (`dvmtemplate.py:723`, `dispvm.py:449`, `qubesvm.py:1413`)
- **Queries run:** `query(r44,r43)` `"prohibit-start check bypassed when starting or unpausing preloaded or paused VM"` & `"preload disposable outdated check inherited property default_netvm kernelopts features"`; `similar(r44,r43)` `dispvm.py:is_preload_outdated`, `dvmtemplate.py:request_preload`; `callers(r44,r43)` `is_preload_outdated`, `request_preload`; `callees(r44)` `is_preload_outdated`.
- **Top hits inspected:**
  - `qubes-core-admin/qubes/vm/templatevm.py:164` (**`new-variant`**, R4.4 & R4.3, non-QSB): see NV-4.
  - `qubes-core-admin/qubes/ext/backup_restore.py:33` (`safe`): blocks `domain-pre-start` for `backup-restore-in-progress`; restored VMs start Halted (`Q44-G-0140-01`/`Q43-D-0087-01` already track preload creation during restore).
  - `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:171` (`already-tracked`: `Q44-G-0140-04`, `Q44-G-0132-05`, `Q43-D-0079-03`).

### Rank 10: `Q44-G-0101-03` (`qubes-core-admin/qubes-rpc/qubes.GetDate:49`)
- **Queries run:** `query(r44,r43)` `"dom0 qubes-rpc script passthrough run_service stdout directly from another VM without validation"` & `"qubes.GetDate or clockvm or proxy service forwarding untrusted VM output"`; `similar(r44->r44,r43)` `qubes.GetDate:main`; `callers(r44,r43)` `run_service`; `callees(r44)` `qubes.GetDate:main`.
- **Top hits inspected:**
  - `qubes-core-admin/qvm-tools/qvm-sync-clock:44` & `qubes-core-agent-linux/qubes-rpc/qubes-sync-clock:28` (`safe` against unbounded passthrough): both cap reads at 36 bytes and enforce strict ASCII ISO-8601 regex checks (date-rollback issue tracked in `Q44-G-0142-02`).
  - All other dom0 `qubes-rpc/*` scripts (`qubes.FeaturesRequest`, `qubes.NotifyTools`, `qubes.NotifyUpdates` discard output; `admin.vm.Console`, `admin.vm.volume.Import`, `qubes.ConnectTCP`, `qubes.GetRandomizedTime` already tracked in `Q44-G-0101-01/04/05/06`) (`safe`).

### Rank 11: `Q43-D-0036-01` (`qubes-vmm-xen-stubdom-linux/qemu/patches/power_mgmt.patch:64`)
- **Queries run:** `query(r44,r43)` `"xen_pt PCI config register emu_mask ro_mask guest write passthrough hardware power management MSI"` & `"stubdom qemu patch pci passthrough permissive register write emulation"`; `similar(r44,r43)` `power_mgmt.patch:<patch:qemu/hw/xen/xen_pt_config_init.c>`; `callers(r44,r43)` `xen_pt_word_reg_write`.
- **Top hits inspected:**
  - `qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch:51` (`already-tracked`: `Q44-G-0083-03`; IGD patches `0016`/`0017` tracked in `Q44-G-0084-01`, `Q44-G-0084-02`, `Q43-D-0035-02`).
  - `qemu/patches/0006-*` (`:50`), `0007-*` (`:28`), `0008-*`, `0020-*`, `0002-*`, and `linux/patches/pci_op-cleanup.patch` (`safe`): restrict `/dev/mem` / hide MSI-X cap / round BAR sizes / fix BDF mapping without exposing raw hardware PCI config register writes.

### Rank 12: `Q44-G-0039-01+Q44-G-0040-01` (`libqrexec/process_io.c:404`, `remote.c:131`)
- **Queries run:** `query(r44,r43)` `"MSG_DATA_EXIT_CODE remote exit status truncation modulo 256 or negative sentinel return"` & `"qrexec_process_io return exit code waitpid remote_status local_status"`; `similar(r44->r44,r43)` `remote.c:handle_remote_data_v2`, `process_io.c:qrexec_process_io`; `callers(r44,r43)` `qrexec_process_io`, `handle_remote_data_v2`; `callees(r44)` `handle_remote_data_v2`.
- **Top hits inspected:**
  - `qubes-core-qrexec/daemon/qrexec-daemon-common.c:495` (`select_loop` -> dom0 `qrexec-client`) & `agent/qrexec-agent-data.c:410` (`handle_data_client` -> `qrexec-client-vm`) (`already-tracked`: both propagate `qrexec_process_io()`'s unvalidated `remote_status`; fixed at root cause in `Q44-G-0039-01+Q44-G-0040-01`).
  - `qubes-linux-utils/qrexec-lib/pack.c:102` (`wait_for_result`, `safe`): checks `hdr.error_code != 0` on full 32-bit field and exits with fixed `exit(1)` via `call_error_handler()` (`:32`), preventing mod-256 truncation to exit `0`.

### Rank 13: `Q43-D-0077-02` (`qubes-core-admin/qubes/vm/__init__.py:88`)
- **Queries run:** `query(r44,r43)` `"validate VM name reserved dom0 Domain-0 default none -dm case sensitive check"` & `"validate domain name label backup restore tag or qrexec target reserved string"`; `similar(r44,r43)` `qubes/vm/__init__.py:validate_name`; `callers(r44,r43)` `validate_name`; `callees(r44)` `validate_name`.
- **Top hits inspected:**
  - `qubes-linux-utils/qrexec-lib/qube-name.c:50` (`already-tracked`: case-sensitive `memcmp()` for `-dm`/`none`/`default`/`Domain-0` explicitly noted in `Q43-D-0077-02`).
  - `qubes-core-qrexec/qrexec/policy/parser.py:247` (`is_dom0`) & `daemon/qrexec-daemon-common.c:54` (`target_refers_to_dom0`) (`safe`): match only exact canonical lowercase `dom0`, `@adminvm`, and zero UUID.

### Rank 14: `Q43-D-0061-01` (`qubes-core-admin/qubes/ext/r3compatibility.py:85`)
- **Queries run:** `query(r44,r43)` `"write dom0 local timestamp timezone datetime.now ctime to guest QubesDB or anon-timezone"` & `"qubes-timezone anon-timezone clock time leaked to VM untrusted_qdb"`; `similar(r43->r43,r44)` `r3compatibility.py:write_iptables_qubesdb_entry`; `callers(r43,r44)` `write_iptables_qubesdb_entry`, `write_services`; `callees(r43)` `write_iptables_qubesdb_entry`.
- **Top hits inspected:**
  - `qubes-core-admin/qubes/ext/windows.py:59` (`already-tracked`: sets `timezone=localtime` via `FeaturesRequest` without checking `anon-timezone`, already covered in `Q44-G-0113-03`).
  - `qubes-core-admin/qubes/vm/qubesvm.py:3317` (`r43:2821`) & `qubes/api/misc.py:179` (`r43:148`) (`safe`): `/qubes-timezone` enforces `not check_with_template("anon-timezone", False)`; `misc.py` writes only to dom0-side features.

### Rank 15: `Q44-G-0114-03` (`qubes/qmemman/algo.py:104`, `systemstate.py:198`)
- **Queries run:** `query(r44,r43)` `"qmemman balloon balance calculate memory target mem_actual mem_used unclamped negative"` & `"domain_setmaxmem domain_set_target_mem xenstore target memory calculation"`; `similar(r44,r43)` `algo.py:balloon`, `systemstate.py:mem_set`; `callers(r44,r43)` `mem_set`, `balloon`, `do_balloon`; `callees(r44)` `algo.py:balloon`.
- **Top hits inspected:**
  - `qubes-core-admin/qubes/qmemman/systemstate.py:99` (`SystemState.save_mem`, **`new-variant`**, R4.4-only, non-QSB): see NV-5.
  - `qubes-core-admin/qubes/qmemman/systemstate.py:612` (`r43:538`, `do_balance` fallback) (`already-tracked`: `Q44-G-0115-02`, `Q43-D-0063-01`; `balance_when_low_on_mem` in `Q44-G-0114-02`, `Q43-D-0062-02`).
  - `qubes-core-admin/qubes/qmemman/systemstate.py:281` (`inhibit_balloon_up`) & `:447` (`do_balloon_dom`) (`safe` wrt unclamped negative target: uses existing `dom.mem_actual` or `pref_mem()` floored at `MIN_PREFMEM`; R4.3 `None`-division tracked in `Q43-D-0063-06`).

### Rank 16: `Q44-G-0150-01` (`qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c:232`)
- **Queries run:** `query(r44,r43)` `"flock mount MS_BIND umount2 MNT_DETACH chroot incoming directory race condition"` & `"openat realpath is_mounted chroot unpack untrusted files from peer VM"`; `similar(r44,r43)` `qfile-unpacker.c:main`, `qfile-unpacker.c:is_mounted`; `callers(r44,r43)` `is_mounted`, `do_unpack_ext`, `flock`, `umount2`, `chroot`; `callees(r44)` `qfile-unpacker.c:main`.
- **Top hits inspected:**
  - `qubes-core-agent-linux/vm-systemd/bind-dirs.sh:85` (`already-tracked`: `Q43-D-0096-01`, `Q43-D-0096-02`, `Q43-D-0096-03`; R4.3 `qfile-unpacker.c` tracked in `Q43-D-0093-03`; R4.4 SUID unmount in `Q44-G-0150-02`).
  - `qubes-core-qrexec/qrexec/policy/admin.py:170`, `policy.RegisterArgument:84`, `not-script.c:67`, `xside.c:get_boot_lock`/`inter_appviewer_lock`, `pacat-simple-vchan.c:863`, `shmoverride.c:547` (`safe`): `qfile-unpacker.c` is the sole `chroot`/`umount2` caller; other `flock` callers do not race mount/unmount transitions.

### Rank 17: `Q44-G-0132-06` (`qubes-core-admin/qubes/vm/dispvm.py:615`)
- **Queries run:** `query(r44,r43)` `"features.get instead of check_with_template for ephemeral-storage or inherited security feature"` & `"get_active_template deferred template volume outdated or feature inheritance check"`; `similar(r44->r44,r43)` `dispvm.py:is_preload_outdated`; `callers(r44,r43)` `get_active_template`, `has_ephemeral_storage`, `check_with_template`; `callees(r44)` `is_preload_outdated`.
- **Top hits inspected:**
  - `qubes-core-admin/qubes/vm/dispvm.py:417` (`:506,:509`) (**`new-variant`**, R4.4-only, non-QSB): see NV-6.
  - `qubes-core-admin/qubes/vm/templatevm.py:49` (**`new-variant`**, R4.4-only, non-QSB): see NV-7.
  - `qubes-core-admin/qubes/vm/qubesvm.py:335` (**`new-variant`**, R4.4-only, non-QSB): see NV-8.
  - `qubes-core-admin/qubes/ext/gui.py:190` (`:226`, `r43:160,:202`) (**`new-variant`**, R4.4 & R4.3, non-QSB): see NV-9.
  - `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:357` (`already-tracked`: `Q44-G-0140-03`).

### Rank 18: `Q44-G-0136-01` (`qubes-core-admin/qubes/vm/qubesvm.py:1732`)
- **Queries run:** `query(r44,r43)` `"async_shield cancel_start startup_task self cancel before kill destroy domain"` & `"exception handler during VM start cleanup destroy domain or cancel task"`; `similar(r44,r43)` `qubesvm.py:QubesVM.start`, `qubesvm.py:QubesVM.kill`; `callers(r44,r43)` `async_shield`, `cancel_start`, `kill`; `callees(r44)` `QubesVM.kill`.
- **Top hits inspected:**
  - `qubes-core-admin/qubes/vm/qubesvm.py:1583` (`:1583,:1624,:1678,:1727,:1740`) (**`new-variant`**, R4.4-only, non-QSB): see NV-10.
  - `qubes-core-admin/qubes/vm/qubesvm.py:1646` (`r44:1641-1684`, `r43:1496-1537`) (**`new-variant`**, R4.4 & R4.3, non-QSB): see NV-11.
  - `qubes-core-admin/qubes/vm/dispvm.py:1215` (`already-tracked`: `Q44-G-0133-01`, `Q44-G-0133-03`; `qubes/utils.py:604` `async_shield` tracked in `Q44-G-0100-01`).
