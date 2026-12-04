# Hostile Security & Regression Verification of Final v2 Patches (`repair-4-patches`)

- **Reviewer Model Provenance:** `gemini/gemini-4-carbon`
- **Date:** 2026-12-03
- **Workspace:** `/srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini-4p/`
- **Reviewed Patches (`/srv/qubes-lab/runs/frontiers-20261203/repair-4-patches/`):**
  1. `11317c-qubes-core-admin-duplicate-ip-firewall-{main,r43}.patch`
  2. `11317d-qubes-core-admin-client-clone-skip-ip-{main,r43}.patch`
  3. `h02-qubes-core-qrexec-policy-{main,r43}.patch`
  4. `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-{main,r43}.patch`
  5. `11330c-qubes-gui-daemon-pacat-vchan-{main,r43}.patch`
- **Evidence Tier:** Source-bound differential Python API/unit tests against real `qubes-core-admin` / `qubes-core-admin-client` / `qubes-core-qrexec` / `qubes-gui-daemon` trees, plus C harnesses compiled with `gcc -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined` (`ASAN_OPTIONS=detect_leaks=1`) against a real `pulseaudio` 16.1 server on the AWS host (`<aws-prev-lab-ip>`). **Not a live Qubes OS 4.3.2 dom0 test.** `/srv/qubes-lab/repos/` and `/srv/qubes-lab/tracker/` were not modified.
- **Single-Command Reproducer:** `/srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini-4p/run_all_reproducers.sh` (verbatim output in `logs/reproducers.log`).

---

## 1. `git am --whitespace=error` & Patch Hygiene Check

**PASS (`10/10` patch files, plus combined `h03` + `11330c` in both orders on `main` and `release4.3`).**

| Patch File | Target Repo & Ref | Base Commit -> Patched Commit | `git am --whitespace=error` |
|---|---|---|---|
| `11317c-qubes-core-admin-duplicate-ip-firewall-main.patch` | `qubes-core-admin` (`origin/main`) | `afb194637fe5 -> 64a1fd8b9684` | **PASS** |
| `11317c-qubes-core-admin-duplicate-ip-firewall-r43.patch` | `qubes-core-admin` (`origin/release4.3`) | `16d5a7333423 -> 17c4d12c37b1` | **PASS** |
| `11317d-qubes-core-admin-client-clone-skip-ip-main.patch` | `qubes-core-admin-client` (`origin/main`) | `5b0fa8514bfe -> 50d3476ca57e` | **PASS** |
| `11317d-qubes-core-admin-client-clone-skip-ip-r43.patch` | `qubes-core-admin-client` (`origin/release4.3`) | `57a4b6c6baff -> fb73fc4e3e86` | **PASS** |
| `h02-qubes-core-qrexec-policy-main.patch` | `qubes-core-qrexec` (`origin/main`) | `662cbf08f743 -> f3748c8000c8` | **PASS** |
| `h02-qubes-core-qrexec-policy-r43.patch` | `qubes-core-qrexec` (`origin/release4.3`) | `205db68abd6d -> 4001a3c5e626` | **PASS** |
| `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-main.patch` | `qubes-gui-daemon` (`origin/main`) | `9d1dc9648e7f -> 40c1da4cb6aa` | **PASS** |
| `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-r43.patch` | `qubes-gui-daemon` (`origin/release4.3`) | `1fec627cf125 -> 11fab21c131d` | **PASS** |
| `11330c-qubes-gui-daemon-pacat-vchan-main.patch` | `qubes-gui-daemon` (`origin/main`) | `9d1dc9648e7f -> b38ea3e4562b` | **PASS** |
| `11330c-qubes-gui-daemon-pacat-vchan-r43.patch` | `qubes-gui-daemon` (`origin/release4.3`) | `1fec627cf125 -> 9f48767ac3f7` | **PASS** |

All four `v1` defects previously identified in `verify-gemini-repaired4` remain fixed in `v2`. However, hostile edge-case testing against the `v2` state machines broke **4 of the 5 patch pairs** (`11330c`, `h03`, `h02`, and `11317c`); **`11317d` PASSES**.

---

## 2. Per-Patch Verdict Summary

| Patch Pair (`main` & `r43`) | Verdict | Severity | Summary of Real Bug Reproduced on `aws` |
|---|---|---|---|
| `11317d-qubes-core-admin-client-clone-skip-ip-{main,r43}.patch` | **PASS** | None | Cleanly skips `ip` and `ip6` in `qubesadmin/app.py:clone_vm()`; passes 28/28 `TC_10_QubesBase` tests and full `QubesAdminAPI` clone integration across all NetVM topologies. |
| `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-{main,r43}.patch` | **FAIL** | **HIGH (Security Regression)** | **Silent microphone re-attachment after explicit detach** (regression vs `base`, `origpatch`, and `v1`): `_is_persisted_in_dom0(vm)` falls back to reading `dom0.untrusted_qdb["/audio-input-config/<vm>"] == b"1"`, which neither `on_property_set` (`dom0 -> sys-audio`) nor `_forget_attached` clears. Attaching mic on `dom0` -> switching `audiovm` to `sys-audio` -> **explicitly detaching mic** -> switching `audiovm` back to `dom0` silently re-attaches and re-enables live host mic capture into `<vm>`. Also resurrects halted `dom0`-AudioVM qubes into `self.attached_vms` via `on_device_list_attached_mic()`, blocking `on_domain_start` auto-attach for other qubes (`gui-daemon/xside.c` hunks are clean). |
| `11330c-qubes-gui-daemon-pacat-vchan-{main,r43}.patch` | **FAIL** | **HIGH (Daemon Exit + `SIGABRT` Crash)** | During the new 100 ms `schedule_pulseaudio_reconnect()` window after `rec_stream` fails with `PA_ERR_KILLED`, `u->rec_stream` stays non-NULL in `PA_STREAM_FAILED` and `u->rec_stdio_event` stays active: (1) **any** guest command on `rec_ctrl` (even routine playback `QUBES_PA_SINK_CORK_CMD`) calls `send_rec_data()`, where unsigned `pa_stream_readable_size(s)` returns `(size_t)-1` (`> 0`!) -> `pa_stream_peek() < 0` -> **`quit(u, 1)` daemon exit** (regression vs `base` & `v1`); (2) QubesDB mic toggle `1 -> 0 -> 1` in that window fails `pa_stream_disconnect()` without clearing `u->rec_stream` and aborts on **`Assertion '!u->rec_stream' failed` (`SIGABRT`, `rc=134`)**; (3) `play_stream` `PA_ERR_KILLED` with unread `play_ctrl` data spins `vchan_play_callback` ~24,000 times in 100 ms. |
| `h02-qubes-core-qrexec-policy-{main,r43}.patch` | **FAIL** | **MEDIUM (Functional Regression; Security PASS)** | Security of `delta/vs-gemini/` is **sound** (non-headless `dom0`-displayed qubes are denied rather than escalated to `dom0`, and calls where `guivm` owns neither target nor `default_target` are denied). However, `_restrict_to_guivm()` checks `req_target in self.targets_for_ask` using only `self.request.target`: when a `sys-gui`-managed qube invokes Split-GPG with default `QUBES_GPG_DOMAIN=@default` under official Qubes Global Config `50-config-splitgpg` (`qubes.Gpg * work @default ask default_target=headless-vault`) or any `@default ask target=dom0` redirect rule (`parser.py:test_074`), `req_target == "@default"` is not in `targets_for_ask`, **skipping `dom0` escalation and hard-denying** a call that `base` allowed and that direct `target=headless-vault` escalates to `dom0`. |
| `11317c-qubes-core-admin-duplicate-ip-firewall-{main,r43}.patch` | **FAIL** | **MEDIUM (IPv6 Setter Bug + 3 Online Duplicate-IP Paths)** | (1) Direct bug in `_setter_netvm` (`net.py:102-104`): checks `self.features.check_with_template("ipv6", ...)` whereas `_default_ip6` (`net.py:62`) checks `check_with_netvm("ipv6", False)` (never `template`); when `tpl.features["ipv6"] == ""` and `net2.features["ipv6"] == "1"`, `vm_a.netvm = net2` bypasses conflict detection and creates `vm_a.ip6 == vm_b.ip6`. (2) `add_new_vm` (`qvm-create` / `qvm-clone`) assigns `qid` whose automatic IP is already statically used by halted `vm1` (`action=drop`); if the new VM (`action=accept`) starts first, it claims `/qubes-firewall/<ip>/` and blocks `vm1` from starting. (3) `app.default_netvm = net1` and (4) `net3.features["ipv6"] = "1"` also create online duplicate IPs without conflict checks. |

---

## 3. Detailed Findings, Exact Reproducers & Surgical Fixes

### 3.1 `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-{main,r43}.patch` — **FAIL**

#### Root Cause (`qubesguidaemon/mic.py` lines 96–113, 148–166, 283–324)
In `v2`, `_is_persisted_in_dom0(self, vm)` checks `/dom0-mic-attached/{vm.name} == b"1"` and then falls back to:
```python
        audiovm = getattr(vm, "audiovm", None)
        if isinstance(audiovm, qubes.vm.adminvm.AdminVM) and (
            audiovm.untrusted_qdb.read(f"/audio-input-config/{vm.name}") == b"1"
        ):
            return True
```
1. **Silent Microphone Re-Attachment After Explicit Detach (`[h03-3A]`, Security Regression vs `base`, `origpatch`, and `v1`):**
   - Step 1: `work` starts with default `audiovm = dom0` (`AdminVM`). User attaches mic -> `dom0.untrusted_qdb["/audio-input-config/work"] = b"1"` and `dom0.untrusted_qdb["/dom0-mic-attached/work"] = b"1"`.
   - Step 2: User switches `work.audiovm = sys_audio` -> `on_property_set` migrates mic to `sys_audio`, leaving stale `/audio-input-config/work = b"1"` in `dom0.untrusted_qdb`.
   - Step 3: User **explicitly detaches** the microphone (`qvm-device mic detach work dom0:mic`) -> `sys_audio` gets `b"0"`, `/dom0-mic-attached/work` is deleted, and `device-list-attached:mic` is empty (`[]`).
   - Step 4: User switches `work.audiovm = dom0` (or resets `del work.audiovm`). Because `property-set:audiovm` / `property-reset:audiovm` is a **post-set** event, `work.audiovm` is **already `dom0`** when `on_property_set` runs. `self._is_persisted_in_dom0(work)` inspects `work.audiovm` (`dom0`), reads the stale `/audio-input-config/work == b"1"` from Step 1, sets `is_attached = True`, writes `/dom0-mic-attached/work = "1"`, and keeps `/audio-input-config/work = "1"` — **silently re-attaching and enabling live host microphone capture into `work` without user consent** (`base`, `origpatch`, and `v1` all wrote `b"0"` and kept the mic detached).
2. **Halted-VM Mic Resurrection Blocking Auto-Attach (`[h03-3B]`):**
   - When `work` (`audiovm = dom0`) attaches mic and shuts down, `on_domain_shutdown` calls `_forget_attached(work)` (deleting `/dom0-mic-attached/work`, but leaving `/audio-input-config/work == b"1"` in `dom0` QubesDB until `work`'s next `domain-qdb-create`). Even after a `qubesd` restart where `on_domain_load_mic` sees `not work.is_running()` and calls `_forget_attached(work)`, calling `on_device_list_attached_mic(work)` while `work` is halted does not check `vm.is_running()` and hits `_is_persisted_in_dom0(work)` -> resurrects `"work"` into `self.attached_vms` and reports `dom0:mic` attached to halted `work` (which also causes `on_domain_start` line 426 `if device.attachment: continue` to skip mic auto-attach for other starting qubes).

#### Exact Reproducer & Verbatim Output (`test_hostile_h03.py`, identical on `main` & `r43`)
```bash
TEST_TMP=/srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini-4p/tmp \
PYTHONPATH=/srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini-4p/trees/h03-qubes-gui-daemon-frame-extents-mapnotify-mic-main:/srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini-4p/trees/11317c-qubes-core-admin-duplicate-ip-firewall-main \
/srv/qubes-lab/runs/frontiers-20261203/repair-4-patches/venv-main/bin/python \
/srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini-4p/test_hostile_h03.py
```
```text
[h03-3A REAL Qubes store] After explicit detach (listed=False), setting work.audiovm=dom0 -> SILENTLY RE-ATTACHED=True! dom0_qdb['/audio-input-config/work']=b'1', dom0_qdb['/dom0-mic-attached/work']=b'1'
[h03-3B REAL Qubes store] HALTED work after domain-shutdown + qubesd restart: listed=True, resurrected_into_attached_vms=True, dom0_qdb_config=b'1'
```
*(Differential against `BASE`: `SILENTLY RE-ATTACHED=False! dom0_qdb['/audio-input-config/work']=b'0'`.)*

#### Surgical Fix
- In `_is_persisted_in_dom0(self, vm)`, check **only** `qdb is not None and qdb.read(f"{self.DOM0_MIC_PREFIX}{vm.name}") == b"1"` (drop the `/audio-input-config/` fallback; `_dom0_qdb(vm)` already falls back to `audiovm.untrusted_qdb` when `audiovm` is `AdminVM`), and remove the `oldvalue.untrusted_qdb.read("/audio-input-config/...")` fallback in `on_property_set` (or clear `/audio-input-config/{vm.name}` in `dom0` QubesDB inside `_forget_attached` and when migrating away from `AdminVM`).
- In `on_device_list_attached_mic`, return early when `hasattr(vm, "is_running") and not vm.is_running()`.

---

### 3.2 `11330c-qubes-gui-daemon-pacat-vchan-{main,r43}.patch` — **FAIL**

#### Root Cause (`pulse/pacat-simple-vchan.c` lines 195–209, 435–445, 663–677, 797–803)
When `PA_STREAM_FAILED` fires with `err == PA_ERR_KILLED && pa_context_get_state(c) == PA_CONTEXT_READY`, `schedule_pulseaudio_reconnect(u)` arms a 100 ms timer **without** tearing down the failed stream or pausing vchan I/O events:
1. **`[11330c / rec_cmd_in_window]` Daemon Exits `rc=1` on Any `rec_ctrl` Command in the 100 ms Window:**
   When `rec_stream` is killed (`PA_ERR_KILLED`), `u->rec_stream` remains non-NULL in state `PA_STREAM_FAILED` and `u->rec_stdio_event` remains active. Any guest control command arriving on `rec_ctrl` within 100 ms (including routine playback `QUBES_PA_SINK_CORK_CMD` / `QUBES_PA_SINK_UNCORK_CMD`) runs `vchan_rec_callback()` -> `send_rec_data(u->rec_stream, u, false)`. In `<pulse/stream.h>`, `pa_stream_readable_size()` returns unsigned **`size_t`**, returning **`(size_t)-1` (`SIZE_MAX`)** on error (`PA_STREAM_FAILED`). Thus `if (pa_stream_readable_size(s) <= 0)` at line 438 is **`false`**, falling into `pa_stream_peek(s, ...) < 0` -> `pacat_log("pa_stream_peek failed"); quit(u, 1)` — killing `pacat-simple-vchan` instead of reconnecting (`BASE` and `V1` stayed alive and reconnected).
2. **`[11330c / qdb_toggle_in_window]` `SIGABRT` (`Assertion '!u->rec_stream' failed`) on QubesDB Mic Toggle `1 -> 0 -> 1` in the 100 ms Window:**
   While `u->rec_stream` is in `PA_STREAM_FAILED`, `connect_disconnect_rec_stream_locked(u, false, 0)` calls `pa_stream_disconnect(u->rec_stream)` (lines 798–802), which returns `-PA_ERR_KILLED < 0` and sets `u->rec_stream_connect_in_progress = false` **without** unreffing or nulling `u->rec_stream`. A subsequent `new_rec_allowed = 1` hits `assert(!u->rec_stream)` at line 766 (`SIGABRT`, `rc=134`).
3. **`[11330c / play_spin_in_window]` Tight Callback Spin (~20k–24k calls / 100 ms) When `play_stream` Fails With Unread `play_ctrl` Data:**
   Because `u->play_stdio_event` is not freed on `PA_STREAM_FAILED`, unread data on a level-triggered `play_ctrl` fd spins `vchan_play_callback` until `pulseaudio_reconnect()` runs 100 ms later (and if `play_ctrl` hits EOF in that window, `start_drain()` calls `pa_stream_drain()` on the failed stream and exits `1`).

#### Exact Reproducer & Verbatim Output (`test_hostile_11330c.c`, identical on `main` & `r43`)
```bash
/srv/qubes-lab/runs/frontiers-20261203/verify-final-gemini-4p/run_all_reproducers.sh
```
```text
[11330c main / rec_cmd_in_window] -> DIED(rc=1)
1796337198.799240 Stream error: Entity killed
HARNESS: injecting QUBES_PA_SINK_CORK_CMD on rec_ctrl during 100ms reconnect window!
1796337198.817467 pa_stream_peek failed
HARNESS: pacat_main returned 1

[11330c main / qdb_toggle_in_window] -> DIED(rc=134)
1796337202.670805 Stream error: Entity killed
HARNESS: toggling QubesDB mic 1->0->1 during 100ms reconnect window!
1796337202.687558 pa_stream_disconnect() failed: Entity killed
test_hostile_11330c_main: .../pulse/pacat-simple-vchan.c:766: connect_disconnect_rec_stream_locked: Assertion `!u->rec_stream' failed.

[11330c main / play_spin_in_window] -> ALIVE
HARNESS: play_cb_spins during 100ms reconnect window = 19861
```

#### Surgical Fix
1. Tear down `play_stdio_event`, `rec_stdio_event`, `play_stream`, `rec_stream`, and `context` (and reset `draining = false`, `rec_stream_connect_in_progress = false`) **immediately** inside `schedule_pulseaudio_reconnect(u)` before starting the 100 ms timer, so no dead `PA_STREAM_FAILED` streams or vchan I/O watches remain active during the 100 ms backoff.
2. In `send_rec_data()`, check `pa_stream_get_state(s) != PA_STREAM_READY` and `size_t readable = pa_stream_readable_size(s); if (readable == 0 || readable == (size_t)-1) return;`.
3. In `connect_disconnect_rec_stream_locked()` (`else if (u->rec_stream)`), when `pa_stream_disconnect(u->rec_stream) < 0`, clear callbacks on `u->rec_stream`, `pa_stream_unref(u->rec_stream)`, and set `u->rec_stream = NULL`.

---

### 3.3 `h02-qubes-core-qrexec-policy-{main,r43}.patch` — **FAIL (Functional Regression; Security Invariants PASS)**

#### Security Verification of `delta/vs-gemini/`
- Verified **PASS** on all security invariants: non-headless `dom0`-displayed qubes (`guivm="dom0"`, e.g. `vault`) are strictly denied rather than escalated to `dom0`; calls where `guivm` owns neither the target nor `default_target` are strictly denied rather than offering other qubes; `sys-gui-gpu` `InputMouse` (`default_target=sys-gui-gpu`) strips `dom0` and offers only `sys-gui-gpu`.

#### Functional Regression (`qrexec/tools/qrexec_policy_exec.py` lines 131–156)
In `_restrict_to_guivm(self, guivm)`:
```python
        req_target = self._normalize_ask_target(self.request.target)
        if (
            req_target in self.targets_for_ask
            and req_target not in targets
            and self.default_target not in targets
        ):
            if not self._can_escalate_to_dom0(req_target, guivm):
                ...
```
1. **`[h02-2A]` Official Qubes Global Config (`50-config-splitgpg`) + `qubes-gpg-client` (`@default`) Broken on `sys-gui` / `sys-gui-vnc`:**
   - Official `qubes-desktop-linux-manager` (`qubes_config/global_config/global_config.py:424-447` + `policy_rules.py:RuleTargeted`) writes Split-GPG `ask` rules as:
     ```text
     qubes.Gpg * work @default ask default_target=headless-vault
     qubes.Gpg * work headless-vault ask
     ```
   - Official `qubes-app-linux-split-gpg` (`qubes-gpg.sh:11: export QUBES_GPG_DOMAIN=@default`) and `qubes-app-linux-split-gpg2` (`split-gpg2-client:14: SPLIT_GPG2_SERVER_DOMAIN="@default"`) invoke `qubes.Gpg` / `qubes.Gpg2` with target **`@default`**.
   - Because `req_target` is `"@default"`, `req_target in self.targets_for_ask` (`"@default" in ["headless-vault"]`) is **`False`**. `_restrict_to_guivm` skips `_can_escalate_to_dom0`, sets `self.targets_for_ask = []`, and **hard-denies** (`qubes.Gpg not allowed from work: no ask targets managed by GuiVM sys-gui`), even though direct `target="headless-vault"` escalates to `dom0` and succeeds!
2. **`[h02-2B]` `@default ask target=dom0` Redirect Rules (`qrexec/tests/policy/parser.py:2020`) Broken on `sys-gui` / `sys-gui-vnc`:**
   - Any rule with `action.target` redirect (e.g. `* * work @default ask target=dom0 default_target=dom0` or `my.AdminSvc * work other-vm ask target=dom0`) sets `self.targets_for_ask = ["dom0"]` while `req_target` is `"@default"` or `"other-vm"` (`not in self.targets_for_ask`), skipping `dom0` escalation and hard-denying.
   - *(Note: `[h02-2C-owned]` `ask target=uuid:<uuid>` and `[h02-2D]` `ask target=@dispvm` were verified to fail identically in unpatched upstream `base` `Ask.evaluate()` and are not regressions introduced by `h02`.)*

#### Exact Reproducer & Verbatim Output (`test_hostile_python.py h02`, identical on `main` & `r43`)
```text
[h02-2A] Split-GPG direct target='headless-vault': ALLOW calls=['dom0']
[h02-2A] Split-GPG default QUBES_GPG_DOMAIN='@default' (50-config-splitgpg): DENY (denied by the user __main__[in-memory]:1) calls=[]
[h02-2B] '@default ask target=dom0 default_target=dom0': DENY (denied by the user __main__[in-memory]:1) calls=[]
```

#### Surgical Fix
In `_restrict_to_guivm(self, guivm)`, compute the effective target to check when `self.rule.action.target` or `@default` + `self.default_target` is used:
```python
        action_target = getattr(self.rule.action, "target", None)
        if action_target is not None:
            eff_target = self._normalize_ask_target(action_target)
        elif self.request.target == "@default" and self.default_target:
            eff_target = self._normalize_ask_target(self.default_target)
        else:
            eff_target = self._normalize_ask_target(self.request.target)
```
Use `eff_target` in place of `req_target` (preserving `test_014` where `request.target == "@default"` and `default_target is None` offers `guivm`-owned targets on `guivm`, while still denying `default_target=dom0-vault` and escalating `default_target=headless-vault` / `target=dom0` to `dom0`).

---

### 3.4 `11317c-qubes-core-admin-duplicate-ip-firewall-{main,r43}.patch` — **FAIL**

*(Note: Active running qubes remain protected from `/qubes-firewall/<ip>/` overwrite by `on_pre_spawn` and `_conflicting_firewall_owner` in all cases below; however, all four cases violate `11317c`'s online uniqueness invariant on `events_enabled == True`, and Case 1A allows a newly created/cloned VM to claim a halted static-IP VM's firewall tree and block the owner from starting.)*

1. **`[11317c-1B]` Template vs NetVM `ipv6` Feature Mismatch in `_setter_netvm` (`qubes/vm/mix/net.py:102-104`):**
   - `_default_ip6` (`net.py:62`) checks `self.features.check_with_netvm("ipv6", False)` (which checks `self` -> `netvm` chain and **never** checks `template`).
   - `_setter_netvm` (`net.py:102-104`) instead checks `self.features.check_with_template("ipv6", value.features.check_with_netvm("ipv6", False))`.
   - When `tpl.features["ipv6"] = ""` and `net2.features["ipv6"] = "1"`, `_setter_netvm` evaluates `cand_ip6 = None` and allows `vm_a.netvm = net2` even though `vm_b` on `net2` already holds `net2.get_ip6_for_vm(vm_a)` — immediately creating `vm_a.ip6 == vm_b.ip6 == fd09:24ef:4179::a89:7` online!
2. **`[11317c-1A]` Squatting Next Unused `qid` Automatic IP + `add_new_vm` (`qvm-create` / `qvm-clone`):**
   - Setting `vm1.ip = 10.137.0.6` (where `qid=6` is unused) and calling `app.add_new_vm` (or `qvm-clone`) assigns `qid=6` to `vm_created`, giving both `vm1` and `vm_created` `10.137.0.6` on `net1`. When `vm_created` (`action=accept`) starts while `vm1` (`action=drop`) is halted, `vm_created` writes `action=accept` to `/qubes-firewall/10.137.0.6/0000` and blocks `vm1` from starting (`Cannot start vm1: IP 10.137.0.6 is already in use by running qube vm-created on net1`).
3. **`[11317c-1C]` `app.default_netvm` Change (`qubes-prefs default_netvm net1`):**
   - Changing `app.default_netvm` moves default-`netvm` VMs onto `net1` without calling `_setter_netvm` or `_find_netvm_ip_conflict`, creating `vm_c.ip == vm_d.ip == 10.137.0.220` on `net1`.
4. **`[11317c-1D]` Enabling `ipv6` Feature After Static `ip6` Assignment:**
   - Assigning `vm_f.ip6 = net3.get_ip6_for_vm(vm_e)` while IPv6 is disabled (`vm_e.ip6 is None`) and then setting `net3.features["ipv6"] = "1"` produces `vm_e.ip6 == vm_f.ip6 == fd09:24ef:4179::a89:c` on `net3`.

#### Verbatim Output (`test_hostile_python.py 11317`, identical on `main` & `r43`)
```text
[11317c-1A] After vm1.ip=10.137.0.6 + add_new_vm('vm-created'): vm1.ip=10.137.0.6, vm_created.ip=10.137.0.6, SAME_IP=True, SAME_NETVM=True
[11317c-1A-fw] vm_created started first -> /qubes-firewall/10.137.0.6/0000='action=accept'; owner vm1 start=BLOCKED (Cannot start vm1: IP 10.137.0.6 is already in use by running qube vm-created on net1)
[11317c-1B] tpl ipv6='' + net2 ipv6='1' -> vm_a.netvm=net2 allowed! vm_a.ip6=fd09:24ef:4179::a89:7, vm_b.ip6=fd09:24ef:4179::a89:7, SAME_IP6=True
[11317c-1C] After app.default_netvm=net1: vm_c.netvm=net1 ip=10.137.0.220, vm_d.netvm=net1 ip=10.137.0.220, SAME_IP=True
[11317c-1D] After net3.features['ipv6']='1': vm_e.ip6=fd09:24ef:4179::a89:c, vm_f.ip6=fd09:24ef:4179::a89:c, SAME_IP6=True
```

#### Surgical Fix
- Fix `[11317c-1B]` in `_setter_netvm` by replacing `self.features.check_with_template("ipv6", value.features.check_with_netvm("ipv6", False))` with `bool(self.features.get("ipv6", value.features.check_with_netvm("ipv6", False)))` to match `_default_ip6`.
- For `[11317c-1A/1C/1D]`: skip `qid`s in `get_new_unused_qid()` whose automatic IPv4/IPv6 address is already statically assigned on a NetVM (or validate in `add_new_vm`), validate `_find_netvm_ip_conflict` in `on_property_pre_set_default_netvm` (for VMs with `property_is_default("netvm")`), and validate `domain-feature-pre-set:ipv6` when enabling IPv6 would activate a colliding automatic `ip6` (or check against `other.get_ip6_for_vm` even while IPv6 is disabled).

---

### 3.5 `11317d-qubes-core-admin-client-clone-skip-ip-{main,r43}.patch` — **PASS**

- Applies cleanly with `git am --whitespace=error` on both `origin/main` and `origin/release4.3`.
- `qubesadmin.tests.app.TC_10_QubesBase` passes `28/28` on both `main` and `release4.3` (including `test_046_clone_skip_ip`).
- End-to-end `clone_vm()` against `QubesAdminAPI` skips `ip` and `ip6` across default NetVM, custom NetVM, `netvm=None`, and shared `net.fake-ip` configurations.
