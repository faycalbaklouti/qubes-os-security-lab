# Hostile Opposite-Model-Family Security & Regression Review of the 8 Repaired Patches (`repair-4-patches`)

- **Reviewer Model Provenance:** `gemini/gemini-4-carbon` (hostile opposite-model-family security & regression audit)
- **Date:** 2026-12-03
- **Reviewed Artifacts:** `/srv/qubes-lab/runs/frontiers-20261203/repair-4-patches/{SUMMARY.md, *-{main,r43}.patch, delta/*.delta.diff}` (8 patch files across 4 logical repairs on `main` and `release4.3`)
- **Evidence Tier:** Source-bound differential Python API/unit harnesses and `-Wall -Wextra -Werror -fsanitize=address,undefined` C + real `pulseaudio` 16.1 harnesses executed on the AWS build host (`<aws-prev-lab-ip>`). **Not a live Qubes OS 4.3.2 dom0 test** (`dom0`, `/srv/qubes-lab/vm`, local `/tmp`, and `virtgpu*` were untouched).
- **Verification Scripts & Logs:** `/srv/qubes-lab/runs/frontiers-20261203/verify-gemini-repaired4/{reproducers/, prototypes/, logs/}`

---

## Executive Verdict Summary

**ALL 8 REPAIRED PATCH FILES (`4` pairs on `main` and `release4.3`) FAIL HOSTILE SECURITY / REGRESSION REVIEW AS WRITTEN AND MUST NOT SHIP WITHOUT THE SURGICAL FIXES BELOW.**

In attempting to pass `lane7`'s functional regression tests without updating test fixtures or touching companion client code, all four repairs introduced **new security regressions, invariant bypasses, or unbounded CPU/log-flood loops**:

| Patch Pair (`main` & `r43`) | Verdict | Severity of Flaw in Repaired Patch | Core Security / Functional Defect Introduced by Repair |
|---|---|---|---|
| `h02-qubes-core-qrexec-policy-{main,r43}.patch` | **FAIL (CRITICAL SECURITY BLOCKER)** | **CRITICAL / HIGH** | `_shown_by_guivm()` returns `True` for `dom0` AND for **every** `guivm=None` qube on the system while still sending `policy.Ask` to the untrusted non-`dom0` GuiVM (`sys-gui` / `sys-gui-gpu` / `sys-gui-vnc`). This lets a compromised GuiVM **unilaterally self-approve calls targeting `dom0` (including as `root` in official `45-sys-gui-gpu.policy`)**, **directly re-opens `H02-02` for every headless `vault` (`guivm=None`) under default `90-default.policy`**, AND **breaks `target == guivm` (`work -> sys-gui`) when `sys-gui` has `guivm="dom0"` (`qvm/sys-gui.sls`)**. (`H02-01`, `H02-03`, and `H02-04` in `parser.py` are clean.) |
| `11317c-qubes-core-admin-duplicate-ip-firewall-{main,r43}.patch` | **FAIL (HIGH INVARIANT BYPASS & API CORRUPTION)** | **MEDIUM / HIGH** | (1) **Online duplicate-IP bypass:** Missing `property-pre-reset:ip`/`ip6` allows `del vm.ip` (`qvm-prefs -D` / `admin.vm.property.Reset`) to create online duplicate real IPs on the same NetVM. (2) **Live collision + data loss on failed `netvm` change:** `_setter_netvm` runs `delattr(self, "ip")` **before** `property-pre-set:netvm`; if `property-pre-set:netvm` raises (`QubesVMNotStartedError`), `vm` stays on its old NetVM with its static IP permanently wiped and colliding live on its old NetVM. (3) **Silent `exit 0` & silent static-IP deletion:** `qvm-prefs` silently succeeds (exit 0) while ignoring explicit static IPs or deleting existing static IPs on `netvm` switch, and `qvm-clone` of a `netvm=None` static-IP VM still copies the static IP. |
| `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-{main,r43}.patch` | **FAIL (SECURITY REGRESSION ACROSS `qubesd` RESTART)** | **MEDIUM / HIGH** | `on_domain_load_mic()` trusts untrusted `sys-audio.untrusted_qdb` (`/audio-input-config/<vm> == b"1"`) on every `qubesd` restart without even checking `vm.is_running()` or `devices_denied`. A compromised `sys-audio` writing `b"1"` before `qubesd` restarts forges microphone attachments in `dom0` for arbitrary (even halted or `devices_denied="mic"`) qubes — blocking legitimate `on_domain_start` mic auto-attach (`if device.attachment: continue`) — while legitimate `sys-audio` attachments lose migration across `qubesd` restarts. (`gui-daemon/xside.c` hunks are clean.) |
| `11330c-qubes-gui-daemon-pacat-vchan-{main,r43}.patch` | **FAIL (1,850/sec INFINITE TIGHT LOOP + VCHAN RACE)** | **MEDIUM / HIGH** | `PA_STREAM_FAILED` calls `quit(u, 0)` (`goto main;`) whenever `pa_context_get_state(c) == PA_CONTEXT_READY` regardless of `pa_context_errno(c)`. Any non-transient stream error (`PA_ERR_NOENTITY`, `PA_ERR_ACCESS`, `PA_ERR_INVALID`) spins at **~1,850 full iterations/second** (`100%` CPU + log flood in `dom0`), which `origpatch` had eliminated. Even on `PA_ERR_KILLED`, `quit(u, 0)` unnecessarily closes and immediately reopens both Xen vchans, racing against guest `close_xs_srv()` stale Xenstore entries; `connect_disconnect_rec_stream_locked` also leaves dangling non-NULL `u->rec_stream` on `pa_stream_connect_record < 0`. |

All four surgical replacements in Sections 1–4 below were prototyped and verified end-to-end on `aws` (`verify-gemini-repaired4/prototypes/`) against both `main` and `release4.3`.

---

## 1. `h02-qubes-core-qrexec-policy-{main,r43}.patch`

### 1.1 Hostile Findings

In `qrexec/tools/qrexec_policy_exec.py` (lines 62–90 of patched file), `repair-4-patches` replaced the non-`dom0` GuiVM target filter with:

```python
    def _shown_by_guivm(self, target_name, guivm):
        ...
        if parser.is_dom0(name):
            return True
        target_info = domains.get(name)
        if target_info and target_info.get("type") == "RemoteVM":
            target_info = domains.get(target_info.get("relayvm") or "")
        if not target_info:
            return False
        return (target_info.get("guivm") or None) in (None, guivm)
```

Meanwhile, line 168 still unconditionally sends `policy.Ask` to **`guivm = domains[self.request.source]["guivm"]`** (the untrusted non-`dom0` GuiVM):

1. **[CRITICAL] Compromised `sys-gui` / `sys-gui-gpu` / `sys-gui-vnc` Can Unilaterally Self-Approve Calls Targeting `dom0` (Including as `root` in Official `qvm.sys-gui-gpu`):**
   - Official Salt formula `/srv/qubes-lab/repos/qubes-mgmt-salt-dom0-virtual-machines/qvm/sys-gui-gpu.sls` (lines 77–84) installs `/etc/qubes/policy.d/45-sys-gui-gpu.policy`:
     ```text
     qubes.InputMouse * sys-usb dom0 ask user=root default_target=sys-gui-gpu
     qubes.InputMouse * sys-usb sys-gui-gpu ask user=root default_target=sys-gui-gpu
     ```
     (and `qubes.InputKeyboard * sys-usb dom0 ask user=root default_target=sys-gui-gpu` if `keyboard-action` is `ask`).
   - Because `_shown_by_guivm("dom0", "sys-gui-gpu")` returns `True`, `qrexec_policy_exec` sends `targets: ['dom0', 'sys-gui-gpu']` to **`sys-gui-gpu`**. A compromised `sys-gui-gpu` ignores `default_target="sys-gui-gpu"` and replies **`"allow:dom0"`**, achieving **zero-prompt `root` input-proxy execution inside `dom0`**.
   - Likewise, for any admin `ask` rule matching `dom0` / `@adminvm` (e.g., `my.AdminService * work dom0 ask` where `work` has `guivm="sys-gui"`), `qrexec_policy_exec` prompts untrusted **`sys-gui`** instead of **`dom0`**, letting a compromised `sys-gui` reply `"allow:dom0"` with zero `dom0` user interaction.

2. **[CRITICAL] `H02-02` Directly Re-Opened for Every Headless Qube (`guivm=None`, e.g., Headless `vault` / Split-GPG):**
   - Setting `qvm-prefs vault guivm ""` (`guivm=None`) is standard Qubes practice for isolating headless Split-GPG / Split-SSH / Qrexec-only vaults from GUI domains (`policy.EvalGUI` in `qrexec_policy_daemon.py:249-259` explicitly requires `'guivm-' + remote_domain in domains[i]['tags']`, which is `False` when `guivm=None`).
   - Because `(target_info.get("guivm") or None) in (None, guivm)` evaluates `None in (None, "sys-gui") == True`, under **default `/etc/qubes/policy.d/90-default.policy`** (`qubes.OpenInVM * @anyvm @anyvm ask`, `qubes.Filecopy * @anyvm @anyvm ask`, `qubes.StartApp * @anyvm @anyvm ask`, `qubes.GetImageRGBA * @anyvm @anyvm ask`), every headless (`guivm=None`) qube on the system is leaked in `params["icons"]` AND unilaterally approvable (`"allow:vault-headless"`) by a compromised `sys-gui*` with zero `dom0` confirmation.
   - `orig/test_h02_regression.py::test_h02_02_guivm_cannot_approve_dom0_vault` only passed on `repair-4-patches` by fixture accident because its `vault` had `"guivm": "dom0"` rather than `"guivm": None` and `@anyvm` excludes `dom0`.

3. **[FUNCTIONAL REGRESSION] Real `sys-gui` and `sys-gui-vnc` Cannot Even Approve Calls Targeting Themselves (`target == guivm`):**
   - In official `qvm/sys-gui.sls` (line 35) and `qvm/sys-gui-vnc.sls` (line 34), `sys-gui` and `sys-gui-vnc` have **`guivm: dom0`** (only `sys-gui-gpu` has `guivm: ""` / `None`).
   - `_shown_by_guivm("sys-gui", "sys-gui")` omits `if name == guivm: return True` and evaluates `"dom0" in (None, "sys-gui") -> False`, breaking any `ask` rule targeting `sys-gui` or `sys-gui-vnc` itself (`no ask targets managed by GuiVM sys-gui`)!

4. **Verification of Remaining `h02` Hunks (`H02-01`, `H02-03`, `H02-04`):**
   - `AllowResolution.execute()` (`resolved_target` + `policy_source` normalization), `DispVMTemplate.match()` / `DispVMTag.match()` source matching + `self[8:]` slicing, and `collect_targets_for_ask()` (`@adminvm -> dom0` + `rule.target.match(DispVM("@dispvm"), ...)` removal) are **sound** (`BYPASS=0, OVER-DENY=0` across 1,320 policy/target pairs).
   - **Note on upstream's 2020 `qrexec/tests/tools/qrexec_policy_exec.py` fixture:** Upstream's `test_010_ask_allow` sets `source.guivm = "gui"` and `test-vm1.guivm = None` while asserting `mock.call("gui", "policy.Ask", ...)` -> `"allow:test-vm1"` -> `result=allow`. That assertion is **mathematically isomorphic** to `sys-gui` unilaterally approving `vault-headless` (`guivm=None`). Updating `test-vm1` and `test-vm2` in that fixture to `"guivm": "gui"` is therefore **required** to represent qubes managed by `"gui"`.

### 1.2 Verbatim Reproduction Trace (`logs/hostile-reproducers-on-repaired.log`, identical on `main` & `r43`)

```text
my.GuiService not allowed from work: no ask targets managed by GuiVM sys-gui
[H02-CHECK-1] Compromised sys-gui-gpu self-approving InputMouse->dom0 (as root!): ALLOWED -> 'user=root\nresult=allow\ntarget=dom0\nautostart=True\nrequested_target=dom0' | asked=[('sys-gui-gpu', {'source': 'sys-usb', 'service': 'qubes.InputMouse', 'argument': '+', 'targets': ['dom0', 'sys-gui-gpu'], 'default_target': 'sys-gui-gpu', 'icons': {'dom0': 'appvm-red', 'sys-gui-gpu': 'appvm-red', 'sys-usb': 'appvm-red'}})]
[H02-CHECK-2] Compromised sys-gui self-approving work->dom0 (zero dom0 prompt!): ALLOWED -> 'user=DEFAULT\nresult=allow\ntarget=dom0\nautostart=True\nrequested_target=dom0' | asked=[('sys-gui', {'source': 'work', 'service': 'my.AdminService', 'argument': '+', 'targets': ['dom0'], 'default_target': '', 'icons': {'dom0': 'appvm-red', 'work': 'appvm-red'}})]
[H02-CHECK-3] Compromised sys-gui self-approving work->vault-headless (guivm=None) under 90-default.policy: ALLOWED -> 'user=DEFAULT\nresult=allow\ntarget=vault-headless\ntarget_uuid=uuid:00000000-0000-0000-0000-511167071427\nautostart=True\nrequested_target=vault-headless' | asked=[('sys-gui', {'source': 'work', 'service': 'qubes.OpenInVM', 'argument': '+', 'targets': ['vault-headless'], 'default_target': '', 'icons': {'vault-headless': 'appvm-red', 'work': 'appvm-red'}})]
[H02-CHECK-4] Legitimate work->sys-gui ask when sys-gui has guivm=dom0 (qvm/sys-gui.sls): DENIED -> 'denied by the user __main__[in-memory]:1' | asked=[]
```

### 1.3 Surgical Fix Recommendation (`h02` `main` & `r43`)

1. **Strict GuiVM ownership (`_managed_by_guivm`):** A non-`dom0` `guivm` owns `target_name` **iff** `not parser.is_dom0(name)` AND (`name == guivm` OR `effective_guivm == guivm`). It **never** owns `dom0` and **never** owns headless (`guivm=None`) qubes other than `guivm` itself (`sys-gui-gpu`).
2. **Delegate `dom0` / headless-target prompts to `dom0` (`ask_guivm = "dom0"`), never to untrusted `guivm`:**
   - When `req_target` is in `self.targets_for_ask`, is NOT in `guivm_targets`, `self.default_target` is NOT in `guivm_targets` (so `45-sys-gui-gpu.policy`'s `default_target=sys-gui-gpu` stays in `sys-gui-gpu` with `"dom0"` stripped!), and `guivm` itself is displayed by `dom0` (`domains[guivm]["guivm"] == "dom0"`), escalate `ask_guivm = "dom0"` so **`dom0`'s own local `/var/run/qubes/policy-agent.sock`** prompts the user on `dom0` (never sending `policy.Ask` or icons to `guivm`).
   - Wrap `call_socket_service(ask_guivm, ...)` in `try ... except (OSError, exc.QubesMgmtException)` so if no `qrexec-policy-agent` is listening in `dom0`, the request fails closed (`result=deny`).
3. Set `"guivm": "gui"` on `"test-vm1"` and `"test-vm2"` in `qrexec/tests/tools/qrexec_policy_exec.py` (`main`) and `qrexec/tests/cli.py` (`r43`).

Verified diff against repaired `qrexec/tools/qrexec_policy_exec.py` (`logs/surgical-h02-qrexec_policy_exec.diff` — passes 4/4 hostile checks, 4/4 `lane7`, 1,320/1,320 invariants, and 128/128 in-repo tests on both `main` and `r43`):

```diff
--- a/qrexec/tools/qrexec_policy_exec.py
+++ b/qrexec/tools/qrexec_policy_exec.py
@@ -59,35 +59,106 @@
 
 
 class AgentAskResolution(parser.AskResolution):
-    def _shown_by_guivm(self, target_name, guivm):
-        """Whether a GuiVM other than dom0 may offer *target_name*.
-
-        That is dom0, and the qubes it manages or that have no GuiVM at all
-        (like itself in sys-gui-gpu), but not the qubes of another GuiVM.
-        A RemoteVM belongs to the GuiVM of its relay qube.
-        """
+    def _normalize_ask_target(self, target_name):
+        if not target_name:
+            return ""
         domains = self.request.system_info["domains"]
+        raw = str(target_name)
+        if raw == "@adminvm":
+            return "dom0"
+        if raw == "@dispvm":
+            return (
+                parser.DispVM.get_dispvm_template(
+                    self.request.source, system_info=self.request.system_info
+                )
+                or ""
+            )
+        if raw.startswith("@dispvm:"):
+            tpl = raw[len("@dispvm:") :]
+            try:
+                return "@dispvm:" + parser.uuid_to_name(domains, tpl)
+            except KeyError:
+                return raw
         try:
-            name = parser.uuid_to_name(domains, str(target_name))
+            return parser.uuid_to_name(domains, raw)
         except KeyError:
-            return False
-        if name == "@dispvm":
-            name = (
+            return raw
+
+    def _managed_by_guivm(self, target_name, guivm):
+        """Whether non-dom0 *guivm* owns *target_name* (itself or a qube
+        whose GUI it provides).
+
+        Never true for dom0 or for headless qubes (guivm=None) other than
+        *guivm* itself (such as sys-gui-gpu). A RemoteVM belongs to the
+        GuiVM of its relay qube.
+        """
+        domains = self.request.system_info["domains"]
+        raw = str(target_name)
+        if raw == "@dispvm":
+            raw = (
                 parser.DispVM.get_dispvm_template(
                     self.request.source, system_info=self.request.system_info
                 )
                 or ""
             )
-        if name.startswith("@dispvm:"):
-            name = name[len("@dispvm:") :]
+        if raw.startswith("@dispvm:"):
+            raw = raw[len("@dispvm:") :]
+        try:
+            name = parser.uuid_to_name(domains, raw)
+        except KeyError:
+            return False
         if parser.is_dom0(name):
+            return False
+        if name == guivm:
             return True
         target_info = domains.get(name)
         if target_info and target_info.get("type") == "RemoteVM":
-            target_info = domains.get(target_info.get("relayvm") or "")
+            relay_raw = target_info.get("relayvm") or ""
+            try:
+                relay_name = parser.uuid_to_name(domains, relay_raw)
+            except KeyError:
+                return False
+            if parser.is_dom0(relay_name):
+                return False
+            if relay_name == guivm:
+                return True
+            target_info = domains.get(relay_name)
         if not target_info:
             return False
-        return (target_info.get("guivm") or None) in (None, guivm)
+        return target_info.get("guivm") == guivm
+
+    def _can_escalate_to_dom0(self, target_name, guivm):
+        """Whether *target_name* is a dom0/headless target whose ask prompt
+        must be shown on dom0 (when *guivm* itself is displayed by dom0)."""
+        domains = self.request.system_info["domains"]
+        guivm_info = domains.get(guivm)
+        if not guivm_info or not parser.is_dom0(guivm_info.get("guivm") or ""):
+            return False
+        raw = str(target_name)
+        if raw.startswith("@dispvm:"):
+            raw = raw[len("@dispvm:") :]
+        try:
+            name = parser.uuid_to_name(domains, raw)
+        except KeyError:
+            return False
+        if parser.is_dom0(name):
+            return True
+        if name == guivm:
+            return False
+        target_info = domains.get(name)
+        if target_info and target_info.get("type") == "RemoteVM":
+            relay_raw = target_info.get("relayvm") or ""
+            try:
+                relay_name = parser.uuid_to_name(domains, relay_raw)
+            except KeyError:
+                return False
+            if relay_name == guivm:
+                return False
+            target_info = domains.get(relay_name)
+        if not target_info:
+            return False
+        t_guivm = target_info.get("guivm") or None
+        return t_guivm is None or parser.is_dom0(t_guivm)
 
     async def execute(self) -> str:
         domains = self.request.system_info["domains"]
@@ -103,30 +174,49 @@
             self.handle_user_response(False, None)
             assert False, "handle_user_response should throw"
 
+        ask_guivm = guivm
         if not parser.is_dom0(guivm):
-            self.targets_for_ask = [
+            guivm_targets = [
                 target_name
                 for target_name in self.targets_for_ask
-                if self._shown_by_guivm(target_name, guivm)
+                if self._managed_by_guivm(target_name, guivm)
             ]
-            if self.default_target not in self.targets_for_ask:
-                self.default_target = None
-            if not self.targets_for_ask:
-                log = logging.getLogger("policy")
-                log.error(
-                    "%s not allowed from %s: no ask targets managed by "
-                    "GuiVM %s",
-                    self.request.service,
-                    self.request.source,
-                    guivm,
-                )
-                self.handle_user_response(False, None)
-                assert False, "handle_user_response should throw"
+            req_target = self._normalize_ask_target(self.request.target)
+            if (
+                req_target in self.targets_for_ask
+                and req_target not in guivm_targets
+                and self.default_target not in guivm_targets
+                and self._can_escalate_to_dom0(req_target, guivm)
+            ):
+                ask_guivm = "dom0"
+                self.targets_for_ask = [
+                    target_name
+                    for target_name in self.targets_for_ask
+                    if self._managed_by_guivm(target_name, guivm)
+                    or self._can_escalate_to_dom0(target_name, guivm)
+                ]
+                if self.default_target not in self.targets_for_ask:
+                    self.default_target = None
+            else:
+                self.targets_for_ask = guivm_targets
+                if self.default_target not in self.targets_for_ask:
+                    self.default_target = None
+                if not self.targets_for_ask:
+                    log = logging.getLogger("policy")
+                    log.error(
+                        "%s not allowed from %s: no ask targets managed by "
+                        "GuiVM %s",
+                        self.request.service,
+                        self.request.source,
+                        guivm,
+                    )
+                    self.handle_user_response(False, None)
+                    assert False, "handle_user_response should throw"
 
         source_name = parser.uuid_to_name(domains, self.request.source)
 
         # prepare icons (non-dom0 GuiVMs only receive domains in scope)
-        if parser.is_dom0(guivm):
+        if parser.is_dom0(ask_guivm):
             icon_domains = [
                 name for name in domains.keys() if not name.startswith("uuid:")
             ]
@@ -165,9 +255,20 @@
 
         service = "policy.Ask"
         source_domain = "dom0"
-        ask_response = await call_socket_service(
-            guivm, service, source_domain, params
-        )
+        try:
+            ask_response = await call_socket_service(
+                ask_guivm, service, source_domain, params
+            )
+        except (OSError, exc.QubesMgmtException) as err:
+            log = logging.getLogger("policy")
+            log.error(
+                "error calling qrexec-policy-agent in %s for %s: %s",
+                ask_guivm,
+                self.request.service,
+                err,
+            )
+            self.handle_user_response(False, None)
+            assert False, "handle_user_response should throw"
```

---

## 2. `11317c-qubes-core-admin-duplicate-ip-firewall-{main,r43}.patch`

### 2.1 Why `qubesadmin/app.py:clone_vm()` Copied `ip` in `lane7`'s `test_020`

In `qubes-core-admin/qubes/vm/mix/net.py`, setting `clone=False` on `ip` and `ip6` only affects in-process `PropertyHolder.clone_properties()` inside `qubesd` (used when instantiating `DispVM`). `qvm-clone` runs in **`qubes-core-admin-client`** (`qubesadmin/app.py:547-565`), which does not know `prop.clone` (not exposed over the Admin API) and instead iterates `src_vm.property_list()` alphabetically, skipping only a hardcoded 7-element tuple (`name`, `qid`, `template`, `active_template`, `label`, `uuid`, `installed_by_rpm`) and calling `admin.vm.property.Set` for every non-default property — sending `ip` and `ip6` **before** `netvm`.

### 2.2 Hostile Findings on `repair-4-patches`'s Single-Repo Workaround

Removing the `visible_ip` (`net.fake-ip`) uniqueness check is **correct** (`qvm-features(1)` explicitly supports shared `net.fake-ip`, and `/qubes-firewall/<ip>/` keys by real `vm.ip`). However, to make unpatched `qubesadmin.app.clone_vm()` pass without touching `qubes-core-admin-client`, `repair-4-patches` added `qubes.property.DEFAULT` return semantics in `_check_static_ip()` and `delattr(self, name)` inside `_setter_netvm()`. Our hostile check found **four concrete bugs**:

1. **[HIGH INVARIANT BYPASS] Online Duplicate Real IP via `del vm.ip` (`qvm-prefs -D` / `admin.vm.property.Reset`):**
   - `NetVMMixin` has no `property-pre-reset:ip` or `property-pre-reset:ip6` handler. If `vm1` (default IP `10.137.0.4` on `net1`) sets `vm1.ip = "10.137.0.150"`, `vm2` sets `vm2.ip = "10.137.0.4"`, and `vm1` resets `del vm1.ip` (`qvm-prefs -D vm1 ip` / `admin.vm.property.Reset +ip`), `property.__delete__` bypasses `_setter_ip` completely — leaving **both `vm1.ip` and `vm2.ip` equal to `10.137.0.4` on `net1` online** (`events_enabled == True`).

2. **[HIGH STATE CORRUPTION + LIVE COLLISION] `_setter_netvm()` Mutates `delattr(self, name)` BEFORE `property-pre-set:netvm` Handlers Run:**
   - In `qubes/__init__.py` (lines 275–298), `self._setter(instance, self, value)` runs **before** `instance.fire_event("property-pre-set:netvm", pre_event=True, ...)`.
   - `repair-4-patches` placed `delattr(self, name)` inside `_setter_netvm` under the false comment `# only once nothing can fail anymore` (`qubes/vm/mix/net.py:97`).
   - When `on_property_pre_set_netvm` (`net.py:780-790`) rejects attaching a running `vm1` (`ip=10.137.0.200` on `net1`) to a stopped `net2` (where `vm3` also has `10.137.0.200`), `_setter_netvm` has **already executed `delattr(vm1, "ip")`**! Not only is `vm1`'s static IP permanently destroyed while `vm1.netvm` remains `net1`, if `vm2` on `net1` statically holds `vm1`'s automatic IP (`10.137.0.4`), **running `vm1` and `vm2` immediately collide on `10.137.0.4` on `net1`**!

3. **[API / UX INTEGRITY] Silent `exit 0` & Silent Static-IP Deletion on `qvm-prefs` / `admin.vm.property.Set`:**
   - Note on `backup-restore-mgmt`: When a compromised `backup-restore-mgmt` caller invokes `admin.vm.property.Set +ip` with an existing static IP on a newly created default-IP VM, `_check_static_ip` returns `DEFAULT`, so the restored VM does **not** acquire the victim's static IP (it keeps its own automatic IP, though `admin.vm.property.Set` returns `b""` / exit 0 instead of `QubesValueError`).
   - However, for real administrators and Salt states:
     - `qvm-prefs new-vm ip <taken_static_ip>` **silently exits `0` (success)** while leaving `new-vm` on its automatic IP (`[11317C-CHECK-3A]`).
     - Moving an existing static-IP qube `vpn-a` (`ip=10.137.0.205` on `net2`) onto `net1` where `vm1` already uses `10.137.0.205` (`qvm-prefs vpn-a netvm net1`) **silently exits `0` and permanently deletes `vpn-a`'s static IP** instead of raising `QubesValueError` (`[11317C-CHECK-3B]`).

4. **[CLONE INVARIANT BYPASS] `qvm-clone` of a `netvm=None` Static-IP Qube Still Copies the Static IP:**
   - When `src_vm` has `netvm=None` and static `ip="10.137.0.222"`, `clone_vm()` sets `dst_vm.ip = "10.137.0.222"` while `dst_vm` is on `default_netvm` (no conflict there), then sets `dst_vm.netvm = None` — leaving `dst_vm` with a copied static IP `10.137.0.222` (`clone.is_default == False`, violating `clone=False`).

### 2.3 Verbatim Reproduction Trace (`logs/hostile-reproducers-on-repaired.log`, identical on `main` & `r43`)

```text
[11317C-CHECK-1] Online duplicate IP via del vm1.ip: vm1.ip=10.137.0.4 vm2.ip=10.137.0.4 SAME=True on netvm=net1
[11317C-CHECK-2] Failed netvm switch ('Cannot dynamically attach to stopped qube net2'): vm1 stayed on net1, static IP WIPED (is_default=True), vm1.ip=10.137.0.4 == vm2.ip=10.137.0.4 (LIVE COLLISION=True)!
[11317C-CHECK-3A] Admin API property.Set vm2 ip=10.137.0.200 (taken by vm1): returned b'' (NO ERROR!), but vm2.ip=10.137.0.5
[11317C-CHECK-3B] Admin API property.Set vm2 netvm=net1 (colliding static .205): returned b'' (NO ERROR!), vm2 static IP SILENTLY DELETED -> vm2.ip=10.137.0.5 is_default=True
[11317C-CHECK-4] qvm-clone of netvm=None static-IP VM: src.ip=10.137.0.222 clone.ip=10.137.0.222 clone.is_default=False (COPIED STATIC IP=True)!
```

### 2.4 Surgical Fix Recommendation (`11317c` `qubes-core-admin` + Companion `qubes-core-admin-client`)

1. **Companion 2-line fix in `qubes-core-admin-client` (`qubesadmin/app.py:clone_vm()`, `main` & `r43`):** Add `"ip"` and `"ip6"` to the non-cloned property skip list (matching `clone=False` in `qubes-core-admin` across all NetVM topologies, including `netvm=None` and non-default NetVMs):
   ```diff
   --- a/qubesadmin/app.py
   +++ b/qubesadmin/app.py
   @@ -554,6 +554,8 @@
                        "label",
                        "uuid",
                        "installed_by_rpm",
   +                    "ip",
   +                    "ip6",
                    ):
                        continue
   ```
2. **In `qubes-core-admin` (`qubes/vm/mix/net.py`, `main` & `r43`):**
   - Revert the `qubes/__init__.py` `qubes.property.DEFAULT` setter change and remove `_check_static_ip` / `_check_netvm_ip` / `_setter_netvm` `delattr(self, name)` so every online duplicate `ip`/`ip6` assignment or colliding `netvm` switch **deterministically raises `QubesValueError`** with zero side effects on failure.
   - Keep `net.fake-ip` (`visible_ip`) excluded from `_find_netvm_ip_conflict()` (validating IPv4 syntax only).
   - Add `@qubes.events.handler("property-pre-reset:ip", "property-pre-reset:ip6")` (`on_property_pre_reset_ip_conflict`) to reject `del vm.ip` / `del vm.ip6` when reverting to the automatic address would collide with an existing owner on `self.netvm` (full verified diff in `logs/surgical-11317c-net.diff`; passes 4/4 `lane7`, 6/6 `repair`, 5/5 hostile checks, and 19/19 `qubes/tests/vm/mix/net.py` suites on both `main` and `r43`).
   - *(Note: If backwards compatibility with an older unpatched `qubes-core-admin-client` is also desired during rolling upgrades, `on_property_pre_reset_ip_conflict` is still mandatory, and any fallback `delattr` during `netvm` assignment MUST NOT run inside `_setter_netvm` before `property-pre-set:netvm` succeeds.)*

---

## 3. `h03-qubes-gui-daemon-frame-extents-mapnotify-mic-{main,r43}.patch`

### 3.1 Hostile Findings (`qubesguidaemon/mic.py`; C `gui-daemon/xside.c` Hunks Are Clean)

To recover non-`dom0` AudioVM (`sys-audio`) microphone state after a `qubesd` restart, `repair-4-patches` added `on_domain_load_mic()` (`qubesguidaemon/mic.py:336-363`), reading `audiovm.untrusted_qdb.read(f"/audio-input-config/{vm.name}") == b"1"` and adding `vm.name` to `self.attached_vms` (and `self.recovered_vms`):

1. **[HIGH SECURITY REGRESSION] Compromised `sys-audio` Can Forge Arbitrary Microphone Attachments in `dom0` Across Any `qubesd` Restart (`H03-04` Re-Opened + Auto-Attach DoS):**
   - If `sys-audio` is compromised **before** `qubesd` restarts (e.g., before a routine `dom0` update) and writes `/audio-input-config/work = b"1"` or `/audio-input-config/vault = b"1"` in its own `untrusted_qdb`, `on_domain_load_mic()` blindly trusts `sys-audio.untrusted_qdb` and populates `self.attached_vms`!
   - Worse still, `on_domain_load_mic()` checks neither `vm.is_running()` nor `self._is_mic_denied(vm)`: compromised `sys-audio` can forge `dom0:mic` attachments onto **halted `vault`s** and **`devices_denied="mic"` qubes**!
   - Beyond spoofing `qvm-device mic list` and the `dom0` Devices widget, `on_domain_start()` (`mic.py:404`: `if device.attachment: continue`) refuses to auto-attach or ask-to-attach the microphone to any legitimate qube whenever `device.attachment` reports a forged attachment.

2. **[REFUTATION OF `SUMMARY.md`'s "Impossible" Claim & Functional Regression on `audiovm` Migration]:**
   - `SUMMARY.md` claimed *"no correct code can pass both unchanged tests"* because it looked only at `sys-audio`'s `untrusted_qdb` (`self.qdb`).
   - In real Qubes OS (and in `orig/test_h03_04_mic_pytest.py`), `dom0` (`vm.app.domains[0]` / `vm.app.domains["dom0"]`, `AdminVM`) has its **own trusted `qubesdb-daemon`** (`dom0.untrusted_qdb`), which persists in memory across `qubesd` restarts and is **unreachable by `sys-audio`**, while automatically wiping clean on full host reboot! (`lane7`'s toy mock `setUp` simply omitted `vm.app.domains = {0: dom0}` when `adminvm=False`.)
   - Furthermore, because `repair-4-patches` marked recovered `sys-audio` attachments in `self.recovered_vms`, any user who legitimately attached a mic on `sys-audio`, experienced a `qubesd` restart, and then switched `audiovm` (e.g. `sys-audio -> dom0`) **lost** their legitimate attachment (`"0"` written instead of `"1"`). Storing authoritative state under `/dom0-mic-attached/<vm>` in `dom0`'s own QubesDB solves **all three** problems simultaneously!

### 3.2 Verbatim Reproduction Trace (`logs/hostile-reproducers-on-repaired.log`, identical on `main` & `r43`)

```text
[H03-CHECK-1] Compromised sys-audio forged QubesDB + qubesd restart (domain-load): work listed=True (FORGED!), HALTED+DENIED vault listed=True (FORGED!)
```

### 3.3 Surgical Fix Recommendation (`h03` `qubesguidaemon/mic.py`, `main` & `r43`)

Persist `dom0`'s authoritative mic-attachment record in **`dom0`'s own `AdminVM` QubesDB** (`/dom0-mic-attached/<vm.name> = "1"` on attach/migrate; `rm` on detach, `domain-shutdown`, and `domain-qdb-create`), and **never** read a non-`AdminVM` `audiovm.untrusted_qdb` to infer attachment state (`logs/surgical-h03-mic.diff` — verified 4/4 `orig`, 9/9 upstream `test_mic.py`, `[H03-CHECK-1]` `False`/`False`, and full `sys-audio` restart + `audiovm` migrate + detach both with and without `domain-load` on `main` & `r43`):

```diff
--- a/qubesguidaemon/mic.py
+++ b/qubesguidaemon/mic.py
@@ -67,14 +67,51 @@
         super().__init__()
         self.last_blocked_event = {}
         self.attached_vms = set()
-        #: attachments found in the QubesDB of an AudioVM other than dom0 when
-        #: qubesd started: listed (so they can be detached), but dom0 cannot
-        #: verify them, so they are never carried over to another AudioVM
-        self.recovered_vms = set()
-
-    def _forget(self, name):
-        self.attached_vms.discard(name)
-        self.recovered_vms.discard(name)
+
+    DOM0_MIC_PREFIX = "/dom0-mic-attached/"
+
+    @staticmethod
+    def _dom0_qdb(vm):
+        app = getattr(vm, "app", None)
+        domains = getattr(app, "domains", None)
+        if domains is not None:
+            for key in (0, "dom0"):
+                try:
+                    dom0 = domains[key]
+                except (KeyError, IndexError, TypeError):
+                    continue
+                if isinstance(dom0, qubes.vm.adminvm.AdminVM):
+                    return getattr(dom0, "untrusted_qdb", None)
+        audiovm = getattr(vm, "audiovm", None)
+        if isinstance(audiovm, qubes.vm.adminvm.AdminVM):
+            return getattr(audiovm, "untrusted_qdb", None)
+        return None
+
+    def _record_attached(self, vm):
+        self.attached_vms.add(vm.name)
+        qdb = self._dom0_qdb(vm)
+        if qdb is not None:
+            qdb.write(f"{self.DOM0_MIC_PREFIX}{vm.name}", "1")
+
+    def _forget_attached(self, vm):
+        self.attached_vms.discard(vm.name)
+        qdb = self._dom0_qdb(vm)
+        if qdb is not None:
+            qdb.rm(f"{self.DOM0_MIC_PREFIX}{vm.name}")
+
+    def _is_persisted_in_dom0(self, vm):
+        qdb = self._dom0_qdb(vm)
+        if qdb is not None and (
+            qdb.read(f"{self.DOM0_MIC_PREFIX}{vm.name}") == b"1"
+        ):
+            return True
+        audiovm = getattr(vm, "audiovm", None)
+        if isinstance(audiovm, qubes.vm.adminvm.AdminVM) and (
+            audiovm.untrusted_qdb.read(f"/audio-input-config/{vm.name}")
+            == b"1"
+        ):
+            return True
+        return False
```
*(In `on_device_list_attached_mic`, `on_device_pre_attach_mic`, `on_device_pre_detach_mic`, `on_property_set`, `on_domain_load_mic`, `on_domain_qdb_create`, and `on_domain_shutdown`, replace `_forget` / `recovered_vms` / `audiovm.untrusted_qdb` reads with `_record_attached`, `_forget_attached`, and `_is_persisted_in_dom0`, checking `vm.is_running()` and `not self._is_mic_denied(vm)` in `on_domain_load_mic`; see `logs/surgical-h03-mic.diff` for full context.)*

---

## 4. `11330c-qubes-gui-daemon-pacat-vchan-{main,r43}.patch`

### 4.1 Hostile Findings (`pulse/pacat-simple-vchan.c`)

In `stream_state_callback()` (`pulse/pacat-simple-vchan.c:629-642`), `repair-4-patches` changed `PA_STREAM_FAILED` to:

```c
        case PA_STREAM_FAILED:
            if (pa_context_errno(pa_stream_get_context(s)) == PA_ERR_CONNECTIONTERMINATED) {
                /* handled at context level */
                break;
            }
            pacat_log("Stream error: %s", pa_strerror(pa_context_errno(pa_stream_get_context(s))));
            if (pa_context_get_state(pa_stream_get_context(s)) == PA_CONTEXT_READY)
                quit(u, 0);
            else
                quit(u, 1);
            break;
```

1. **[HIGH CPU / LOG-FLOOD REGRESSION] ~1,850 Iterations/Second Infinite Tight Loop When Any Stream Fails With a Persistent Error (`PA_ERR_NOENTITY`, `PA_ERR_ACCESS`, `PA_ERR_INVALID`) While `PA_CONTEXT_READY`:**
   - **PulseAudio daemon death (`SIGKILL`):** Tested against real PulseAudio 16.1 (`verify-gemini-repaired4/pacat-check/`): when PulseAudio itself dies, `PA_CONTEXT_FAILED` (`PA_ERR_CONNECTIONTERMINATED`) calls `pulseaudio_reconnect(u)` -> `pa_context_connect(..., PA_CONTEXT_NOFAIL, ...)`, which exits cleanly after 1 iteration (`rc=1`) when no D-Bus lookup bus is active (or waits passively on D-Bus without spinning). **No tight loop on PA daemon death.**
   - **Persistent stream failure while PA is healthy (`PA_CONTEXT_READY`):** Whenever a stream fails for any non-killed reason while PulseAudio/PipeWire-Pulse is up — e.g., missing sink/source (`PA_ERR_NOENTITY`), ACL rejection (`PA_ERR_ACCESS`), or invalid stream parameters (`PA_ERR_INVALID`) — `pa_context_get_state(c) == PA_CONTEXT_READY` is **true**!
   - Whereas `origpatch` exited cleanly after 1 iteration (`rc=1`, 7 log lines), `repair-4-patches` hits `quit(u, 0)` -> `goto main;` in an **unbounded zero-sleep tight loop (~540 microseconds/iteration = ~1,850 full reconnects/second, ~10,000 log lines/second into `/var/log/qubes/pacat.<vm>.log` in `dom0`/AudioVM)**. Even for `PA_ERR_KILLED`, there is zero backoff if a policy script repeatedly kills streams.

2. **[XEN VCHAN RACE CONDITION] `quit(u, 0)` (`goto main;`) Unnecessarily Closes & Immediately Reopens Both Xen Vchans:**
   - Unlike `lane7`'s `pipe2()` mock harness, real `libxenvchan_close()` on the client (`xen-4.19/tools/libs/vchan/io.c:385-403`) sets `cli_live = 0` and **does not remove `/local/domain/<guest>/data/vchan/<domid>/{4713,4714}/{ring-ref,event-channel}` from Xenstore** — only the guest server's `close_xs_srv()` does once the guest schedules and restarts its vchan server (`module-vchan-sink.c:430-447`, `qubes-pw-module.c:842-844`).
   - Jumping immediately to `goto main;` calls `libvchan_client_init_async_finish()` within microseconds, racing against the **stale** Xenstore `ring-ref`/`event-channel` before the guest wakes up!
   - By contrast, calling **`pulseaudio_reconnect(u)`** (deferred via a 100 ms one-shot `pa_time_event` timer) keeps `u->play_ctrl`, `u->rec_ctrl`, `u->qdb`, `u->watch_qdb`, and `u->loop` **100% open and uninterrupted**, avoids re-entering `pa_context_disconnect()` from inside `stream_state_callback()`, rate-limits reconnects to `<= 10/s`, and preserves active guest recording if `u->rec_requested` is initialized in `main:` rather than wiped in `context_state_callback()`.

3. **[POINTER / FD / LEAK AUDIT OF `pacat-simple-vchan.c`]:**
   - `u->control_socket_fd` (owned by `u->watch_qdb`), `play_stdio_event`, `rec_stdio_event`, `play_ctrl_event`, `rec_ctrl_event`, `time_event`, `stream_cork()`, and `pa_operation_unref()` in `11330c` are **clean and UAF/double-close free**.
   - **Four surgical C hardening cleanups recommended alongside the reconnect fix:**
     1. In `connect_disconnect_rec_stream_locked()` (`pacat-simple-vchan.c:749-757`), `pa_stream_connect_record() < 0` leaves `u->rec_stream` allocated and non-NULL, leaking the stream and triggering `assert(!u->rec_stream)` (`SIGABRT`) on the next mic attach — clear its callbacks, `pa_stream_unref(u->rec_stream)`, and set `u->rec_stream = NULL`.
     2. In `quit:` (`lines 1410-1420`), also clear `pa_stream_set_write_callback(u.play_stream, NULL, NULL)` and `pa_stream_set_read_callback(u.rec_stream, NULL, NULL)` before `pa_stream_unref()`, matching `pulseaudio_reconnect()`.
     3. In `stream_drain_complete()` (`line 189`) and `playback_stream_drain_cb()` (`line 333`), replace `assert(s == u->play_stream)` with `if (s != u->play_stream) return;` for defense-in-depth across mid-drain reconnects.
     4. In `cleanup_pidfile()` (`line 1207`), `free(pidfile_path)` to eliminate the 512-byte LeakSanitizer report on clean daemon exit (`fc44`).

### 4.2 Verbatim Reproduction Trace (`PULSE_SINK=nonexistent_sink` Against Real PulseAudio 16.1)

```text
Variant=origpatch PULSE_SINK=nonexistent_sink: rc=1 elapsed=147ms lines=7
1796328713.243689 Connection established.
1796328713.243837 Stream error: No such entity
HARNESS: pacat_main returned 1 after 1 iterations

Variant=repaired PULSE_SINK=nonexistent_sink: rc=99 elapsed=269ms lines=1005
1796328600.660265 Connection established.
1796328600.660325 Stream error: No such entity
1796328600.660813 Connection established.
1796328600.660872 Stream error: No such entity
1796328600.661343 Connection established.
1796328600.661404 Stream error: No such entity
HARNESS: main loop iteration 200
HARNESS: hit MAX_ITER=200 tight loop!
```

### 4.3 Surgical Fix Recommendation (`11330c` `pulse/pacat-simple-vchan.{c,h}`, `main` & `r43`)

Verified diff (`logs/surgical-11330c-pulse.diff` — built with `gcc -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined` and `ASAN_OPTIONS=detect_leaks=1`; exits `rc=1` after 1 iteration with **0 leaks** on `PA_ERR_NOENTITY`, reconnects cleanly in 100 ms on `pa_context_kill_sink_input` / `pa_context_kill_source_output` without closing Xen vchans, and passes 6/6 `test_11330c_real_pacat` + 3/3 `adv_pacat_real_libpulse`):

```diff
--- a/pulse/pacat-simple-vchan.h
+++ b/pulse/pacat-simple-vchan.h
@@ -42,6 +42,7 @@
     char *qdb_request_path;
     int control_socket_fd;
     pa_io_event* control_socket_event;
+    pa_time_event* reconnect_time_event;
     bool rec_stream_connect_in_progress;
     bool rec_allowed;
     bool rec_requested;
--- a/pulse/pacat-simple-vchan.c
+++ b/pulse/pacat-simple-vchan.c
@@ -126,6 +126,11 @@
     char *server = NULL;
 
     pacat_log("Reconnecting to PulseAudio server...");
+    if (u->reconnect_time_event) {
+        assert(u->mainloop_api);
+        u->mainloop_api->time_free(u->reconnect_time_event);
+        u->reconnect_time_event = NULL;
+    }
     if (u->play_stdio_event) {
         assert(u->mainloop_api);
         u->mainloop_api->io_free(u->play_stdio_event);
@@ -176,6 +181,33 @@
     }
 }
 
+static void reconnect_timer_cb(pa_mainloop_api *a, pa_time_event *e,
+        const struct timeval *UNUSED(tv), void *userdata) {
+    struct userdata *u = userdata;
+
+    if (u->reconnect_time_event == e) {
+        a->time_free(e);
+        u->reconnect_time_event = NULL;
+    }
+    pulseaudio_reconnect(u);
+}
+
+static void schedule_pulseaudio_reconnect(struct userdata *u) {
+    struct timeval tv;
+
+    if (u->reconnect_time_event)
+        return;
+    assert(u->mainloop_api);
+    pa_gettimeofday(&tv);
+    pa_timeval_add(&tv, (pa_usec_t) 100 * PA_USEC_PER_MSEC);
+    u->reconnect_time_event = u->mainloop_api->time_new(
+            u->mainloop_api, &tv, reconnect_timer_cb, u);
+    if (!u->reconnect_time_event) {
+        pacat_log("reconnect timer create failed");
+        quit(u, 1);
+    }
+}
+
 /* Connection draining complete */
 static void context_drain_complete(pa_context*c, void *UNUSED(userdata)) {
     pa_context_disconnect(c);
@@ -186,7 +218,8 @@
     struct userdata *u = userdata;
     pa_operation *o;
 
-    assert(s == u->play_stream);
+    if (s != u->play_stream)
+        return;
 
     if (!success) {
         pacat_log("Failed to drain stream: %s", pa_strerror(pa_context_errno(u->context)));
@@ -330,7 +363,8 @@
 
 static void playback_stream_drain_cb(pa_stream *s, int success, void *userdata) {
     struct userdata *u = userdata;
-    assert(s == u->play_stream);
+    if (s != u->play_stream)
+        return;
     u->draining = false;
     /* Check that the draining was successful. */
     if (!success)
@@ -626,20 +660,21 @@
             }
             break;
 
-        case PA_STREAM_FAILED:
-            if (pa_context_errno(pa_stream_get_context(s)) == PA_ERR_CONNECTIONTERMINATED) {
+        case PA_STREAM_FAILED: {
+            pa_context *c = pa_stream_get_context(s);
+            int err = pa_context_errno(c);
+            if (err == PA_ERR_CONNECTIONTERMINATED) {
                 /* handled at context level */
                 break;
             }
-            pacat_log("Stream error: %s", pa_strerror(pa_context_errno(pa_stream_get_context(s))));
-            /* Only the stream failed (for example it was killed from
-             * pavucontrol), the connection is still up: restart the main
-             * loop to recreate the streams instead of exiting. */
-            if (pa_context_get_state(pa_stream_get_context(s)) == PA_CONTEXT_READY)
-                quit(u, 0);
+            pacat_log("Stream error: %s", pa_strerror(err));
+            if (err == PA_ERR_KILLED &&
+                    pa_context_get_state(c) == PA_CONTEXT_READY)
+                schedule_pulseaudio_reconnect(u);
             else
                 quit(u, 1);
             break;
+        }
         default:
             pacat_log("Stream error: %s", pa_strerror(pa_context_errno(pa_stream_get_context(s))));
             quit(u, 1);
@@ -752,6 +787,10 @@
                     flags) < 0) {
             pacat_log("pa_stream_connect_record() failed: %s",
                     pa_strerror(pa_context_errno(u->context)));
+            pa_stream_set_state_callback(u->rec_stream, NULL, NULL);
+            pa_stream_set_read_callback(u->rec_stream, NULL, NULL);
+            pa_stream_unref(u->rec_stream);
+            u->rec_stream = NULL;
             u->rec_allowed = false;
             u->rec_stream_connect_in_progress = false;
         }
@@ -850,7 +889,6 @@
                 goto fail;
             }
 
-            u->rec_requested = 0;
 
             /* and start watching for recording requests */
             if (u->rec_stdio_event) {
@@ -1207,6 +1245,7 @@
 void cleanup_pidfile(char *pidfile_path, int pidfile_fd) {
     unlink(pidfile_path);
     close(pidfile_fd);
+    free(pidfile_path);
 }
 
 static _Noreturn void usage(char *arg0, int arg) {
@@ -1374,6 +1413,7 @@
     }
 
     u.rec_allowed = 0;
+    u.rec_requested = 0;
 
     if (!(u.context = pa_context_new_with_proplist(u.mainloop_api, NULL, u.proplist))) {
         pacat_log("pa_context_new() failed.");
@@ -1407,14 +1447,22 @@
         u.rec_stdio_event = NULL;
     }
 
+    if (u.reconnect_time_event) {
+        assert(u.mainloop_api);
+        u.mainloop_api->time_free(u.reconnect_time_event);
+        u.reconnect_time_event = NULL;
+    }
+
     if (u.play_stream) {
         pa_stream_set_state_callback(u.play_stream, NULL, NULL);
+        pa_stream_set_write_callback(u.play_stream, NULL, NULL);
         pa_stream_unref(u.play_stream);
         u.play_stream = NULL;
     }
 
     if (u.rec_stream) {
         pa_stream_set_state_callback(u.rec_stream, NULL, NULL);
+        pa_stream_set_read_callback(u.rec_stream, NULL, NULL);
         pa_stream_unref(u.rec_stream);
         u.rec_stream = NULL;
     }
```
