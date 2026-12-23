# Security Findings — Q44-G-0044 (`qubes-core-qrexec/qrexec/policy/parser.py:1-889`)

This report documents 8 security leads across 7 functions in `qubes-core-qrexec/qrexec/policy/parser.py:1-889` (`r44`), including 3 newly discovered leads (2 default-configuration cross-qube existence oracles and 1 `@adminvm` policy-match canonicalization bypass) and 5 leads matching unfixed issues previously tracked in `ref/tracker/` (`ADV:16`, `ADV:20`, `QubesOS/qubes-core-qrexec#263`, `QubesOS/qubes-issues#11017`).

---

## LEAD Q44-G-0044-01 | qubes-core-qrexec/qrexec/policy/parser.py:431 | IntendedTarget.verify creates a default-config cross-qube domain-name and UUID existence oracle via @default allow rules

- **Trust boundary:** `guest -> dom0` (confidentiality break: compromised AppVM, DispVM, TemplateVM, NetVM, USBVM, or Whonix `@tag:anon-vm` qube learns whether arbitrary other qube names or UUIDs exist on the host, including `vault`, custom compartmentalized qubes, and hidden `internal=1` preloaded disposables).
- **Exact call chain:**
  1. Untrusted guest sends `MSG_TRIGGER_SERVICE3` (or `MSG_TRIGGER_SERVICE` / `MSG_TRIGGER_SERVICE4`) with guest-controlled `target_domain` and `service_name="qubes.Notifications"` (any qube) or `service_name="qubes.UpdatesProxy"` (any TemplateVM).
  2. `qubes-core-qrexec/daemon/qrexec-daemon.c:1495-1522` (`handle_message_from_agent`) -> `handle_execute_service` (`:1280`) -> `connect_daemon_socket` (`:1081`) -> `send_request_to_daemon` (`:1002-1021`) sends `source=<guest>`, `intended_target=<target_domain>`, `service_and_arg=<service_name>` to `/run/qubes/policy.sock`.
  3. `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:86-135` (`handle_client_connection`) -> `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:343-405` (`handle_request`) instantiates `parser.Request(...)` (`:387`).
  4. `qubes-core-qrexec/qrexec/policy/parser.py:1040` (`Request.__init__`) calls `IntendedTarget(target).verify(system_info=system_info)` -> `IntendedTarget.verify` (`parser.py:431-462`).
  5. `AbstractPolicy.evaluate` (`parser.py:1873`) -> `find_matching_rule` (`:1880`) -> `Rule.is_match` (`:1601`) evaluates `qubes.Notifications * @anyvm @default allow target=dom0` (`qubes-core-admin/qubes-rpc-policy/90-default.policy:68`) or `qubes.UpdatesProxy * @type:TemplateVM @default allow target=sys-net` / `@tag:whonix-updatevm @default allow target=sys-whonix` (`90-default.policy:74,78`).
- **Attacker control, vulnerable code, and failure mechanism:**
  The compromised guest fully controls `intended_target` (sanitized by `qrexec-daemon.c:861` to `[A-Za-z0-9_.\-@:]`, which allows any valid qube name or `uuid:<uuid>`).
  ```python
  # qubes-core-qrexec/qrexec/policy/parser.py:431-462
  class IntendedTarget(VMToken):
      # pylint: disable=missing-docstring
      def verify(self, *, system_info: FullSystemInfo) -> Optional[VMToken]:
          # for subclass it has to be overloaded
          # pylint: disable=unidiomatic-typecheck
          if type(self) != IntendedTarget:
              raise NotImplementedError()

          if self not in system_info["domains"]:
              logging.warning(
                  "qrexec: target %r does not exist, using @default instead",
                  str(self),
              )
              return DefaultVM(
                  "@default", filepath=self.filepath, lineno=self.lineno
              )

          return self
  ```
  `IntendedTarget.verify` rewrites every nonexistent domain name into `DefaultVM("@default")`, whereas every existing domain name (and every existing `"uuid:<uuid>"` key added by `qrexec/utils.py:169`) is kept as `IntendedTarget(self)`. When policy contains a `@default allow target=...` rule without a matching `@anyvm allow` fallback—as shipped by default for `qubes.Notifications` (`90-default.policy:68`, accessible to every qube including `@tag:anon-vm`) and `qubes.UpdatesProxy` (`90-default.policy:74,78`, accessible to every TemplateVM), as well as standard documented `@default allow target=` rules for `qubes.Gpg2` and `qubes.ConnectTCP`—the oracle is inverted and deterministic:
  - A nonexistent name is rewritten to `@default`, matches the `@default allow` rule, and is **allowed** (with `notify=False`, so no dom0 denial notification appears).
  - An existing qube name (or existing `uuid:<uuid>`) is NOT rewritten to `@default`, fails to match the `@default` rule, and fails closed with `AccessDenied` (`MSG_SERVICE_REFUSED` / `Request refused` to the caller).
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - **None beyond default Qubes OS 4.3 / 4.4.** `90-default.policy:68` (`qubes.Notifications * @anyvm @default allow target=dom0`) and `90-default.policy:74-79` (`qubes.UpdatesProxy`) are shipped by default in both `r43` and `r44`.
  - Unverified assumption: whether an installed `/etc/qubes-rpc/qubes.Notifications` handler in dom0 displays any UI toast on empty stdin when a miss is allowed (if absent in dom0, `exec_qubes_rpc2` exits 127 after vchan connect with zero UI popup; either way the caller observes `Request refused` vs connected vchan). On a hit (existing domain), `AccessDenied` defaults to `notify=True`, which emits a dom0 deny toast unless the caller has `guivm=None`, though the caller still learns existence immediately and can probe thousands of nonexistent guesses with zero deny notifications.
- **Decisive verification observation:**
  From a stock AppVM (and separately from a Whonix `@tag:anon-vm` AppVM and a TemplateVM), invoke `qubes.Notifications` (or `qubes.UpdatesProxy` from the TemplateVM) twice with stdin closed: once targeting a guaranteed-nonexistent name (e.g., `no-such-qube-xyz`) and once targeting an existing unrelated qube (e.g., `vault`, `dom0`, or an `internal=1` preloaded disposable). Observe that the nonexistent target is **allowed** by policy (no `MSG_SERVICE_REFUSED` / `"Request refused"`, policy daemon logs `allowed to dom0`), while the existing target is **denied** by policy (`MSG_SERVICE_REFUSED` / `"Request refused"`, policy daemon logs `denied: no matching rule found`).
- **Duplicate check:** **New.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. (Note: `QSB-099` confirms qube names are confidential under the Qubes OS threat model; `ADV:89` concerns a limited GuiVM seeing names via `admin.Events`, not `IntendedTarget.verify`.)
- **Comparison tree (`r43`):** **Yes, identical vulnerable code** at `r43` `qubes-core-qrexec/qrexec/policy/parser.py:420-451` and `r43` `qubes-core-admin/qubes-rpc-policy/90-default.policy:68,74-79`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:IntendedTarget.verify`: checked `_BaseTarget.expand` (`parser.py:397-404`, only expands policy tokens), `ActionType.actual_target` (`parser.py:1112-1122`, delegates to `IntendedTarget`), `DispVM.verify` (`:618-619`, pass-through), `DefaultVM.verify` (`:550-551`, pass-through), `AdminVM.verify` (`:501-502`, pass-through), and `DispVMTemplate.verify` (`:674-683`, **sibling variant -> LEAD Q44-G-0044-02**).
  - `qubesidx.py query "verify target domain exists default access denied oracle"`: checked `daemon/qrexec-daemon-common.c:target_refers_to_dom0` (`:54-66`, clean string helper), `qubes-core-admin/qubes/api/__init__.py:decode_vm` (`:142-163`, runs only after qrexec policy allows the call to dom0), and `qubes-core-qrexec/qrexec/policy/parser.py:DispVMTemplate.verify` (`LEAD Q44-G-0044-02`).
- **Confidence:** **high** — Every step from guest vchan message to `IntendedTarget.verify` and shipped `90-default.policy` was verified directly in source in both `r44` and `r43`.

---

## LEAD Q44-G-0044-02 | qubes-core-qrexec/qrexec/policy/parser.py:674 | DispVMTemplate.verify leaks disposable-template existence and template_for_dispvms status on default installs via qubes.GetDate

- **Trust boundary:** `guest -> dom0` (confidentiality break: any compromised non-`anon-vm` qube learns which qube names or UUIDs exist and have `template_for_dispvms=True` on a default Qubes OS installation).
- **Exact call chain:**
  1. Untrusted guest (any qube without tag `anon-vm`, e.g., `untrusted`, `personal`, `work`, `sys-net`, `sys-usb`, `disp*`) sends `MSG_TRIGGER_SERVICE3` with `target_domain="@dispvm:<guess>"` (or `"@dispvm:uuid:<guess>"`) and `service_name="qubes.GetDate"`.
  2. `qubes-core-qrexec/daemon/qrexec-daemon.c:1495-1522` (`sanitize_name(target_domain, "@:")` preserves `@` and `:`) -> `send_request_to_daemon` (`:1002-1021`).
  3. `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:86-135` -> `qrexec_policy_exec.py:387` (`handle_request`) -> `parser.Request.__init__` (`parser.py:1040`).
  4. `IntendedTarget("@dispvm:<guess>")` instantiates `DispVMTemplate` via `VMToken.__new__` (`parser.py:304-320`) and immediately calls `DispVMTemplate.verify` (`parser.py:674-683`) **before** any policy rule is evaluated.
  5. If `verify()` succeeds, `AbstractPolicy.evaluate` matches `qubes.GetDate * @anyvm @anyvm allow target=dom0` (`qubes-core-admin/qubes-rpc-policy/90-default.policy:35`), redirecting execution to `/etc/qubes-rpc/qubes.GetDate` in dom0.
- **Attacker control, vulnerable code, and failure mechanism:**
  The compromised guest controls `<guess>` in `intended_target="@dispvm:<guess>"` (or `"@dispvm:uuid:<guess>"`).
  ```python
  # qubes-core-qrexec/qrexec/policy/parser.py:674-683
  def verify(self, *, system_info: FullSystemInfo) -> "DispVMTemplate":
      _system_info = system_info["domains"]
      if (
          self.value not in _system_info
          or not _system_info[self.value]["template_for_dispvms"]
      ):
          raise AccessDenied(
              "not a template for dispvm: {}".format(self.value)
          )
      return self
  ```
  Unlike `IntendedTarget.verify` (which does not raise `AccessDenied` on nonexistent domains), `DispVMTemplate.verify` eagerly raises `AccessDenied` inside `Request.__init__` whenever `self.value` is absent from `system_info["domains"]` or has `template_for_dispvms == False`. Under default `90-default.policy:35` (`qubes.GetDate * @anyvm @anyvm allow target=dom0`), the target is redirected to `dom0` and never spawns a disposable, yet the eager `verify()` check still runs first:
  - If `<guess>` exists AND has `template_for_dispvms=True`, `verify()` passes, `@anyvm` matches, `qubes.GetDate` runs in dom0, and the guest receives the UTC timestamp with exit code `0` and **zero** dom0 notification.
  - If `<guess>` does not exist OR has `template_for_dispvms=False`, `verify()` raises `AccessDenied` before policy evaluation and the guest immediately receives `MSG_SERVICE_REFUSED` (`Request refused`).
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - **Default Qubes OS 4.3 / 4.4 configuration.** Only requires the calling qube not to carry tag `anon-vm` (Whonix qubes are denied `qubes.GetDate` by `90-default.policy:34`).
  - Note: negative probes (`AccessDenied`) have `notify=True` by default so each miss emits a dom0 deny toast while every hit is completely silent; combined with `LEAD Q44-G-0044-01` (which identifies existing qubes first), an attacker can probe only known-existing qube names or common disposable template names with minimal notifications.
- **Decisive verification observation:**
  From a stock AppVM (e.g. `untrusted`), run `qubes.GetDate` targeting `@dispvm:<existing-dvm-template>` (e.g. `@dispvm:default-dvm`), `@dispvm:<existing-non-dvm-qube>` (e.g. `@dispvm:vault`), and `@dispvm:<nonexistent>`. Observe that only the disposable template returns exit 0 with the UTC timestamp (and zero deny notification), whereas both the non-disposable qube and nonexistent name immediately fail with `Request refused` (`not a template for dispvm: ...` in dom0 policy logs).
- **Duplicate check:** **New.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`. (Note: `ADV:50` discusses `DispVM.get_dispvm_template` missing a `template_for_dispvms` check when dom0's own `default_dispvm` property is stale, which is a distinct robustness bug.)
- **Comparison tree (`r43`):** **Yes, identical vulnerable code** at `r43` `qubes-core-qrexec/qrexec/policy/parser.py:661-670` and `r43` `qubes-core-admin/qubes-rpc-policy/90-default.policy:34-35`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:DispVMTemplate.verify`: checked `DispVM.verify` (`:618-619`, clean pass-through), `IntendedTarget.verify` (`:431-462`, sibling oracle -> `LEAD Q44-G-0044-01`), `qubes-core-admin/qubes/vm/dispvm.py:_setter_template` (`:86-94`, admin-only property setter in qubesd).
  - `qubesidx.py query "template_for_dispvms verify access denied dispvm"`: checked `qubes-core-admin/qubes/vm/dispvm.py:DispVM.from_appvm` (`:962-996`) and `can_gen_disposable` (`:998-1017`), which run inside dom0 `qubesd` only after policy allows `admin.vm.CreateDisposable` (no pre-policy oracle).
- **Confidence:** **high** — Exact eager rejection path and shipped `qubes.GetDate` rule verified in both `r44` and `r43`.

---

## LEAD Q44-G-0044-03 | qubes-core-qrexec/qrexec/policy/parser.py:558 | TypeVM.match and TagVM.match fail to match @adminvm against dom0, bypassing @type:AdminVM and @tag:<dom0-tag> deny rules

- **Trust boundary:** `guest -> dom0` (policy bypass: compromised guest targeting `"@adminvm"` bypasses a `@type:AdminVM deny` or `@tag:<dom0-tag> deny` rule and falls through to a subsequent `* allow` or `* ask` rule that executes in `dom0`).
- **Exact call chain:**
  1. Compromised guest sends `MSG_TRIGGER_SERVICE3` with `target_domain="@adminvm"`.
  2. `qubes-core-qrexec/daemon/qrexec-daemon.c:1495-1522` -> `qrexec_policy_daemon.py:86-135` -> `qrexec_policy_exec.py:387` -> `parser.Request.__init__` (`parser.py:1040`).
  3. `IntendedTarget("@adminvm").verify(system_info=system_info)` returns `AdminVM("@adminvm")` (`parser.py:501-502`), keeping the string `"@adminvm"` rather than normalizing to `"dom0"`.
  4. `Rule.is_match` (`parser.py:1601`) invokes `TypeVM.match(AdminVM("@adminvm"), ...)` (`parser.py:558-566`) or `TagVM.match(AdminVM("@adminvm"), ...)` (`parser.py:582-590`).
  5. Both return `False` because `"@adminvm"` is not a key in `system_info["domains"]`. Evaluation falls through to any later `* allow` (or `* ask`) rule; `Allow.evaluate` (`parser.py:1236-1237`) then rewrites `target == "@adminvm"` to `"dom0"` and `AllowResolution.execute` (`:809-819`) returns `result=allow` / `target=dom0`.
- **Attacker control, vulnerable code, and failure mechanism:**
  The guest chooses which canonical alias of `dom0` to send (`"dom0"`, `"uuid:00000000-0000-0000-0000-000000000000"`, or `"@adminvm"`).
  ```python
  # qubes-core-qrexec/qrexec/policy/parser.py:558-566
  class TypeVM(Source, Target):
      # pylint: disable=missing-docstring,unused-argument
      PREFIX = "@type:"

      def match(
          self,
          other: str,
          *,
          system_info: FullSystemInfo,
          source: Optional[VMToken] = None,
      ) -> bool:
          info = system_info["domains"]
          return other in info and self.value == info[other]["type"]
  ```
  ```python
  # qubes-core-qrexec/qrexec/policy/parser.py:582-590
  class TagVM(Source, Target):
      # pylint: disable=missing-docstring,unused-argument
      PREFIX = "@tag:"

      def match(
          self,
          other: str,
          *,
          system_info: FullSystemInfo,
          source: Optional[VMToken] = None,
      ) -> bool:
          info = system_info["domains"]
          return other in info and self.value in info[other]["tags"]
  ```
  `system_info["domains"]` (populated by `qubes-core-admin/qubes/api/internal.py:122-167` and `qrexec/utils.py:165-171`) contains `"dom0"` and `"uuid:00000000-0000-0000-0000-000000000000"`, but NOT `"@adminvm"`. Meanwhile `TypeVM.expand` (`:568-575`) and `TagVM.expand` (`:592-599`) DO yield `"dom0"`, `VMToken.match` (`:368-369`) and `AdminVM.match` (`:516`) DO treat `"@adminvm"`, `"dom0"`, and `"uuid:0000..."` as equivalent, and `Allow.evaluate` (`:1236-1237`) resolves `"@adminvm"` to `"dom0"`. Consequently, a rule such as `Svc * src @type:AdminVM deny` or `Svc * src @tag:<dom0-tag> deny` above `Svc * src * allow` blocks `"dom0"` and `"uuid:0000..."` yet lets `"@adminvm"` bypass the deny rule and execute in `dom0`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - **Requires a custom administrator policy** that places `@type:AdminVM deny` or `@tag:<dom0-tag> deny` above a broader `* allow` (or `* ask`) rule; no shipped default policy in `r44` uses `@type:AdminVM` or a tag on `dom0`.
  - **Important caveat:** `qubes-core-qrexec/qrexec/tests/policy/parser.py:614-617` explicitly asserts `("@tag:dom0-tag", "@adminvm", False)` and `("@type:AdminVM", "@adminvm", False)` alongside `("@tag:dom0-tag", "dom0", True)` and `("@type:AdminVM", "dom0", True)`. It is not documented in `doc/multifile-policy.markdown` why `@adminvm` is exempted while `dom0` and `uuid:0000...` match, and `vim/test/qrexecpolicy.policy:65` uses `@type:AdminVM` in deny rules. Upstream maintainers should confirm whether this discrepancy is an unintended legacy artifact in the test or intentional.
- **Decisive verification observation:**
  Evaluate a two-line policy (`test.Svc * test-vm1 @type:AdminVM deny` followed by `test.Svc * test-vm1 * allow`, and the same with `@tag:dom0-tag`) against three requests from `test-vm1`: target `"dom0"`, target `"uuid:00000000-0000-0000-0000-000000000000"`, and target `"@adminvm"`. Observe that `"dom0"` and `"uuid:0000..."` raise `AccessDenied`, whereas `"@adminvm"` returns `AllowResolution` whose `.execute()` outputs `result=allow` and `target=dom0`.
- **Duplicate check:** **New.** Not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **Comparison tree (`r43`):** **Yes, identical vulnerable code** at `r43` `qubes-core-qrexec/qrexec/policy/parser.py:547-555` (`TypeVM.match`) and `571-579` (`TagVM.match`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:TypeVM.match` and `TagVM.match`: checked all sibling matchers in `parser.py` (`VMToken.match`, `AdminVM.match`, `AnyVM.match` all properly call `is_dom0()`; `DispVMTemplate.match` and `DispVMTag.match` do not match dom0) and `qubes-core-admin/qubes/utils.py:match_vm_name_with_special` (`:214-221`), which takes a `QubesVM` object directly (so `dom0` matches `@type:AdminVM` and `@tag:<dom0-tag>` consistently there).
  - `qubesidx.py query "adminvm dom0 type tag match system_info domains"`: checked `qrexec/utils.py:get_system_info` (`:151-176`) and `qubes-core-admin/qubes/api/internal.py:SystemInfoCache.get_system_info` (`:110-171`), confirming `"@adminvm"` is never inserted as a key in `system_info["domains"]`.
- **Confidence:** **medium** — The canonicalization mismatch and bypass of `@type:AdminVM deny` / `@tag:<dom0-tag> deny` before `* allow` are 100% verified in code, but the precondition requires a non-default policy and an existing unit test (`tests/policy/parser.py:614-615`) currently codifies the `False` return.

---

## LEAD Q44-G-0044-04 | qubes-core-qrexec/qrexec/policy/parser.py:862 | AllowResolution.execute interpolates untrusted request.target into RemoteVM transport service, bypassing ask and redirect policy across RemoteVMs

- **Trust boundary:** `cross-qube RPC` / `guest -> RemoteVM` (policy bypass: compromised local qube permitted to call one RemoteVM via `ask` or `allow target=` redirect diverts the relayed call to a different RemoteVM behind the same `relayvm`).
- **Exact call chain:**
  1. Compromised guest sends `MSG_TRIGGER_SERVICE3` with `target_domain="remote-high"` (another RemoteVM behind the same `relayvm`) for a service governed by an `ask` rule (e.g., stock `qubes.Filecopy * @anyvm @anyvm ask`, `qubes.OpenInVM`, `qubes.OpenURL`) or an `allow target=remote-low` redirect rule.
  2. `qrexec-daemon.c:1495-1522` -> `qrexec_policy_daemon.py:86-135` -> `qrexec_policy_exec.py:387-399` (`handle_request`) -> `Request.__init__` sets `request.target = IntendedTarget("remote-high")`.
  3. Either `Allow.evaluate` (`parser.py:1218`) redirects `self.target` to `"remote-low"`, or `AgentAskResolution.execute` (`qrexec_policy_exec.py:107`) -> `AskResolution.handle_user_response` (`parser.py:964`) -> `AllowResolution.from_ask_resolution` (`parser.py:780`) sets `self.target = "remote-low"` after user confirmation.
  4. `AllowResolution.execute` (`parser.py:853-872`) builds `service` using `request.target` (`"remote-high"`) instead of `self.target` (`"remote-low"`) and outputs `target=<relayvm>` and `service=<transport_rpc>+remote-high+<service><arg>`.
  5. `qrexec-daemon.c:1191-1274` invokes that `service` on `relayvm`, which forwards the call to `remote-high`.
- **Attacker control, vulnerable code, and failure mechanism:**
  The compromised guest controls `request.target` (`intended_target`).
  ```python
  # qubes-core-qrexec/qrexec/policy/parser.py:853-872
        # RemoteVM case
        if target_info.get("type") == "RemoteVM":
            if not target_info.get("relayvm"):
                raise AccessDenied(f"{self.target}: relayvm is not set")
            if not target_info.get("transport_rpc"):
                raise AccessDenied(f"{self.target}: transport RPC is not set")
            relayvm_name = target_info["relayvm"]
            relayvm_info = request.system_info["domains"][relayvm_name]
            transport_rpc = target_info["transport_rpc"]

            service = f"{transport_rpc}+{request.target}+{request.service}"
            service += f"{request.argument}"
            lines.extend(
                [
                    f"target={relayvm_name}",
                    f"target_uuid=uuid:{relayvm_info['uuid']}",
                    f"autostart={self.autostart}",
                    f"requested_target={request.target}",
                    f"service={service}",
                ]
            )
            if request.requested_source:
                lines.append(f"policy_source={request.source}")
            return "\n".join(lines)
  ```
  Line 862 embeds the unapproved caller-controlled `request.target` instead of the policy-resolved target name `uuid_to_name(request.system_info["domains"], self.target)`. Under `ask`, the dom0 prompt lists allowed targets without displaying `request.target`; when the user selects `remote-low`, the relay still receives `remote-high`. Under `allow target=remote-low`, the redirect is silently ignored by the relay transport argument. (If `self.target` is a `uuid:` redirect, resolving via `uuid_to_name` is also required because relays key `/remote/<name>` in QubesDB by name, per `qubes-core-admin/qubes/ext/relay.py:39`.)
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Opt-in RemoteVM configuration (default Qubes OS installs have no RemoteVMs): one `relayvm` serving at least two RemoteVMs where the caller hits an `ask` rule (default `qubes.Filecopy`/`qubes.OpenURL`/`qubes.OpenInVM`) or an `allow target=` redirect, and the remote host accepts the call to the substituted RemoteVM.
- **Decisive verification observation:**
  Evaluate `qubes.OpenInVM+` from `work` with `intended_target="remote-high"` under either `qubes.OpenInVM * work @anyvm allow target=remote-low` or `qubes.OpenInVM * work @anyvm ask` where the user selects `remote-low`. Observe that `AllowResolution.execute()` emits `target=<relayvm>` and `service=<transport_rpc>+remote-high+qubes.OpenInVM+` instead of `remote-low`.
- **Duplicate check:** **Already reported (still unfixed in `r44` and `r43`).** Open PR `QubesOS/qubes-core-qrexec#263` (`[open/sec:mid] policy: pass the resolved target to the RemoteVM transport`), tracked in `ADV:20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm` and `QubesOS/qubes-issues#10914`.
- **Comparison tree (`r43`):** **Yes, identical vulnerable code** at `r43` `qubes-core-qrexec/qrexec/policy/parser.py:837-857` (line 852).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:AllowResolution.execute`: checked `qrexec_policy_exec.py:LogAllowedResolution.execute`, `NotifyAllowedResolution.execute` (`:130-150`, uses `self.target`), `AgentAskResolution.execute` (`:62-126`), and `Allow.evaluate` (`parser.py:1207-1261`).
  - `qubesidx.py query "RemoteVM transport_rpc relayvm policy_source requested_source"`: checked `qubes-core-admin/qubes/ext/relay.py:Relay.on_domain_start` (`:34-42`), confirming relay writes `/remote/{domain.name}` to `untrusted_qdb` (name-keyed, not UUID-keyed), and `parser.py:Request.__init__` (`:1011-1067`, validates `requested_source` is a `RemoteVM` with `relayvm == source`).
- **Confidence:** **high** — Directly evident on line 862 and already live-verified in `ADV:20`.

---

## LEAD Q44-G-0044-05 | qubes-core-qrexec/qrexec/policy/parser.py:809 | AllowResolution.execute omits policy_source for dom0 targets, letting a RemoteVM execute default @anyvm dom0 services attributed to its relayvm

- **Trust boundary:** `cross-qube RPC / RemoteVM -> dom0` (identity spoofing across `RemoteVM -> relayvm` when invoking `dom0` RPCs; and `relayvm -> dom0` policy bypass when `relayvm` itself is denied a dom0 service allowed to its `RemoteVM`).
- **Exact call chain:**
  1. Honest `relayvm` relays an incoming call from `remote1` (`RemoteVM`) to `dom0` (or compromised `relayvm` invokes `qrexec-client-vm --source=remote1 dom0 <service>`), sending `MSG_TRIGGER_SERVICE4` with `source_domain="remote1"`, `target_domain="dom0"`.
  2. `qrexec-daemon.c:1525-1565` -> `send_request_to_daemon` (`:1011-1017`) sends `source=<relayvm>`, `requested_source=remote1`, `intended_target=dom0`, `service_and_arg=<service>`.
  3. `parser.Request.__init__` (`parser.py:1047-1064`) verifies `remote1` is a `RemoteVM` with `relayvm == <relayvm>` and sets `self.relayvm = <relayvm>`, `self.source = "remote1"`.
  4. Policy is evaluated with `request.source == "remote1"`. Shipped default rules such as `qubes.FeaturesRequest * @anyvm dom0 allow`, `qubes.NotifyTools * @anyvm dom0 allow`, `qubes.NotifyUpdates * @anyvm dom0 allow`, `qubes.SyncAppMenus * @anyvm dom0 allow` (`90-default.policy:24,27,42,64`), and `qubes.WindowIconUpdater * @anyvm dom0 allow` (`90-default-gui-daemon.policy:13`) match `remote1`.
  5. `AllowResolution.execute` (`parser.py:809-819`) takes the `if is_dom0(target):` early return **without** appending `policy_source={request.source}`.
  6. `qrexec-daemon.c:1196-1255` sees `policy_source == NULL`, falls back to `source_domain = remote_domain_name` (`<relayvm>`), and runs the dom0 RPC with `QREXEC_REMOTE_DOMAIN=<relayvm>`.
- **Attacker control, vulnerable code, and failure mechanism:**
  Compare `parser.py:809-819` against the DispVM (`:834-835`), RemoteVM (`:871-872`), and default (`:886-887`) branches of the same function:
  ```python
  # qubes-core-qrexec/qrexec/policy/parser.py:809-819
        # Adminvm/dom0 special case
        if is_dom0(target):
            lines.extend(
                [
                    f"user={self.user or 'DEFAULT'}",
                    "result=allow",
                    "target=dom0",
                    f"autostart={self.autostart}",
                    f"requested_target={request.target}",
                ]
            )
            return "\n".join(lines)
  ```
  All other branches append `if request.requested_source: lines.append(f"policy_source={request.source}")`, whereas the `is_dom0(target)` branch omits it. Because `qrexec-daemon.c:1196-1201` falls back to `remote_domain_name` (`relayvm`) when `policy_source` is absent:
  - A compromised `RemoteVM` whose honest relay forwards calls to `dom0` can invoke default `@anyvm dom0 allow` services (`qubes.FeaturesRequest`, `qubes.NotifyTools`, `qubes.NotifyUpdates`, `qubes.SyncAppMenus`, `qubes.WindowIconUpdater`) and have dom0 apply them to **`relayvm`** instead of `RemoteVM` (corrupting the relay qube's dom0 features, app menus, QWT state, or update flags).
  - Conversely, if an administrator explicitly denies `relayvm` from calling a dom0 service (such as `admin.*`, `policy.RegisterArgument`, or `policy.EvalGUI`) while allowing `remote1`, a compromised `relayvm` can pass `--source=remote1` to pass policy as `remote1` and have dom0 execute the service with `QREXEC_REMOTE_DOMAIN=<relayvm>`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Opt-in RemoteVM setup (no RemoteVMs exist in a default install). For the `RemoteVM -> relayvm` dom0-state-corruption path, requires a relay that forwards `RemoteVM` calls to `dom0` via `MSG_TRIGGER_SERVICE4` (note that `qubes-air`'s default policy denies RemoteVMs and relays from calling dom0, whereas stock `90-default.policy` allows `@anyvm dom0 allow` for the five services above).
- **Decisive verification observation:**
  Evaluate `qubes.FeaturesRequest+` (or `qubes.NotifyUpdates+`) with `source="sys-relay"`, `requested_source="remote1"`, `intended_target="dom0"` where `remote1` is a `RemoteVM` with `relayvm="sys-relay"`. Observe that `AllowResolution.execute()` omits `policy_source=remote1`, whereas the same call targeting a non-dom0 VM includes `policy_source=remote1`; verify `qrexec-daemon` then passes `QREXEC_REMOTE_DOMAIN=sys-relay` to the dom0 handler.
- **Duplicate check:** **Already reported in tracker (unsent upstream, still unfixed in `r44` and `r43`).** Recorded in `ADV:20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm` (`remotevm-dom0-policy-source-main.patch`). Notably, `ADV:20` rated this a non-security correctness bug by considering only a compromised relay; this audit identifies the additional `RemoteVM -> honest relayvm` dom0-state-corruption vector via default `@anyvm dom0 allow` rules and the `denied relayvm -> allowed RemoteVM` policy bypass.
- **Comparison tree (`r43`):** **Yes, identical vulnerable code** at `r43` `qubes-core-qrexec/qrexec/policy/parser.py:793-803`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:AllowResolution.execute` and `qubesidx.py query "RemoteVM transport_rpc relayvm policy_source requested_source"`: checked `qrexec-daemon.c:1196-1255` (`handle_execute_service_child` uses `policy_source` for `dom0` if present, confirming the missing emission in `parser.py:809-819` is the sole root cause) and `qrexec_policy_exec.py:320-340` (`get_result` deprecated CLI path does not handle `requested_source` at all).
- **Confidence:** **high** — Omission vs the three sibling branches at lines 834, 871, and 886 and consumption in `qrexec-daemon.c:1196-1255` are unambiguous.

---

## LEAD Q44-G-0044-06 | qubes-core-qrexec/qrexec/policy/parser.py:657 | DispVMTemplate.match omits [8:] prefix slice when matching @dispvm, bypassing @dispvm:uuid:<uuid> deny rules

- **Trust boundary:** `guest -> dom0` / `cross-qube RPC` (policy bypass: compromised guest whose `default_dispvm` is denied via `@dispvm:uuid:<uuid>` bypasses the deny rule by requesting `@dispvm`).
- **Exact call chain:**
  1. Compromised guest `work` (with `default_dispvm = dvm-tpl`, UUID `<u1>`) calls a service with `intended_target="@dispvm"`.
  2. `Request.__init__` (`parser.py:1040`) sets `request.target = DispVM("@dispvm")`.
  3. `Rule.is_match` (`parser.py:1601`) evaluates a deny rule `Svc * work @dispvm:uuid:<u1> deny` above a broader rule `Svc * work @dispvm allow` (or `@anyvm allow`), calling `DispVMTemplate.match(DispVM("@dispvm"), source="work", system_info=...)` (`parser.py:643-664`).
  4. Line 651 resolves `other_template = DispVMTemplate("@dispvm:dvm-tpl")`, then line 657 calls `match_strings(system_info["domains"], self, other_template)` **without** slicing `[8:]`.
  5. `match_strings` (`parser.py:231-244`) sees neither string starts with `"uuid:"`, falls back to string equality `"@dispvm:uuid:<u1>" == "@dispvm:dvm-tpl"`, and returns `False`.
  6. Evaluation falls through to `@dispvm allow`, which resolves `default_dispvm` to `@dispvm:dvm-tpl` and spawns a disposable from the denied template.
- **Attacker control, vulnerable code, and failure mechanism:**
  The compromised guest chooses `intended_target="@dispvm"` instead of `"@dispvm:dvm-tpl"`.
  ```python
  # qubes-core-qrexec/qrexec/policy/parser.py:643-664
    def match(
        self,
        other: str,
        *,
        system_info: FullSystemInfo,
        source: Optional[VMToken] = None,
    ) -> bool:
        assert self.startswith("@dispvm:"), f"missing prefix in {self!r}"
        if isinstance(other, DispVM) and source is not None:
            other_template = other.get_dispvm_template(
                source, system_info=system_info
            )
            if other_template is None:
                return False
            return match_strings(
                system_info["domains"],
                self,
                other_template,
            )
        if not isinstance(other, DispVMTemplate):
            return False  # not a disposable VM template
        return match_strings(system_info["domains"], self[8:], other[8:])
  ```
  Line 664 correctly strips the 8-byte `"@dispvm:"` prefix (`self[8:]`, `other[8:]`), while lines 657-661 pass `self` and `other_template` unstripped, breaking UUID matching completely whenever `other` is `DispVM`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires a custom UUID-based deny rule (`@dispvm:uuid:<uuid> deny`) above a fallback `@dispvm allow` / `@anyvm allow` rule (default Qubes policies use names/tags rather than UUIDs).
- **Decisive verification observation:**
  Evaluate `qubes.OpenURL+` from `work` (whose `default_dispvm` is `default-dvm` with UUID `<u1>`) under a two-rule policy: `qubes.OpenURL * work @dispvm:uuid:<u1> deny` followed by `qubes.OpenURL * work @dispvm allow`. Observe that `intended_target="@dispvm:default-dvm"` raises `AccessDenied`, while `intended_target="@dispvm"` returns `AllowResolution` targeting `@dispvm:default-dvm`.
- **Duplicate check:** **Already reported in tracker (unfixed in `r44` and `r43`).** Tracked in `ADV:20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm`.
- **Comparison tree (`r43`):** **Yes, identical vulnerable code** at `r43` `qubes-core-qrexec/qrexec/policy/parser.py:644-648`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:DispVMTemplate.match`: checked `DispVMTag.match` (`:690-712`, indexes `system_info["domains"][other.value]` cleanly using `.value` without prefix) and `VMToken.match` (`:358-370`, no `@dispvm:` prefix).
  - `qubesidx.py query "match_strings dispvm uuid prefix slice"`: checked `qrexec/utils.py:uuid_to_name` (`:143-148`, properly slices `[8:]` on `@dispvm:uuid:`) and `qubes-core-admin/qubes/api/__init__.py:decode_vm` (`:142-163`, properly checks `uuid:` prefix).
- **Confidence:** **high** — Direct contrast between line 657 and line 664; live-verified in `ADV:20`.

---

## LEAD Q44-G-0044-07 | qubes-core-qrexec/qrexec/policy/parser.py:639 | DispVMTemplate and DispVMTag inherit Source but never match plain-string request.source, silently failing open on source deny rules

- **Trust boundary:** `guest (DispVM) -> dom0 / peer qube` (policy bypass: a compromised disposable qube bypasses administrator `deny` rules written with the documented `@dispvm:<template>` or `@dispvm:@tag:<tag>` source syntax).
- **Exact call chain:**
  1. Administrator writes a deny rule using documented syntax (`doc/multifile-policy.markdown:43-44`), e.g. `Svc * @dispvm:untrusted-dvm vault deny` or `Svc * @dispvm:@tag:untrusted vault deny`, above a broader `@anyvm` allow/ask rule. `Rule.__init__` (`parser.py:1422`) accepts both via `Source(...)` because `DispVMTemplate` (`:639`) and `DispVMTag` (`:686`) inherit from `Source`.
  2. Compromised disposable `disp1234` (created from `untrusted-dvm`) invokes `Svc` targeting `vault`.
  3. `Rule.is_match_but_target` (`parser.py:1627`) calls `self.source.match(request.source, system_info=request.system_info)` where `request.source` is the plain `str` `"disp1234"`.
  4. `DispVMTemplate.match` (`:662`) and `DispVMTag.match` (`:702`) check `if not isinstance(other, DispVMTemplate): return False`, unconditionally returning `False` for every calling qube.
- **Attacker control, vulnerable code, and failure mechanism:**
  Any disposable qube automatically receives a plain string `request.source` (`"dispNNNN"`), which is never a `DispVMTemplate` instance.
  ```python
  # qubes-core-qrexec/qrexec/policy/parser.py:639,662-664
  class DispVMTemplate(Source, Target, Redirect, IntendedTarget):
      ...
          if not isinstance(other, DispVMTemplate):
              return False  # not a disposable VM template
          return match_strings(system_info["domains"], self[8:], other[8:])
  ```
  ```python
  # qubes-core-qrexec/qrexec/policy/parser.py:686,702-705
  class DispVMTag(Source, Target):
      ...
          if not isinstance(other, DispVMTemplate):
              # 1) original other may have been neither @dispvm:<name> nor @dispvm
              # 2) other.get_dispvm_template() may have been None
              return False
  ```
  Because both classes inherit `Source`, both runtime policy loading and `qubes-policy-lint` accept `@dispvm:<tpl>` and `@dispvm:@tag:<tag>` in the source column without warning or error, while `match()` always returns `False` so any deny rule using them silently fails open to later rules.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires a custom administrator policy using `@dispvm:<template>` or `@dispvm:@tag:<tag>` in the source column above a fallback `allow`/`ask` rule; no shipped default policy in `r44` uses these tokens as a source.
- **Decisive verification observation:**
  Evaluate a two-rule policy (`test.Svc * @dispvm:default-dvm test-vm1 deny` followed by `test.Svc * @anyvm test-vm1 allow`, and the same with `@dispvm:@tag:<tag>`) for a request originating from a DispVM (`disp1234`) whose template is `default-dvm`. Observe that `FilePolicy`/`StringPolicy` parses the rules without error, yet `policy.evaluate(request)` returns `AllowResolution` instead of `AccessDenied`.
- **Duplicate check:** **Already reported (unfixed in `r44` and `r43`).** Tracked in `ADV:20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm` and upstream `QubesOS/qubes-issues#11017` (where maintainers noted `@dispvm:` should warn/be disallowed in the source column).
- **Comparison tree (`r43`):** **Yes, identical vulnerable code** at `r43` `qubes-core-qrexec/qrexec/policy/parser.py:628,649` and `673,689`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:DispVMTag.match` and `DispVMTemplate.match`: checked `TagVM.match` (`:582-590`) and `TypeVM.match` (`:558-566`), which both operate on plain string `other` via `system_info["domains"]` and work in the source column; `DispVM` (`:602`) does not inherit `Source` (properly rejected at parse time).
  - `qubesidx.py query "adminvm dom0 type tag match system_info domains"`: confirmed `qubes-core-admin/qubes/api/internal.py:SystemInfoCache.get_system_info` (`:122-167`) does not even export a DispVM's parent template in `system_info`, confirming no other matcher handles `@dispvm:` sources.
- **Confidence:** **high** — Directly verified in code and confirmed live in `ADV:20` / `#11017`.

---

## LEAD Q44-G-0044-08 | qubes-core-qrexec/qrexec/policy/parser.py:802 | AllowResolution.execute loopback guard compares raw strings without uuid normalization, allowing self-targeted qrexec calls

- **Trust boundary:** `guest -> dom0` (`qrexec-daemon` loopback handling; primarily intra-VM impact unless self-loopback triggers a daemon/vchan error or slot/resource leak).
- **Exact call chain:**
  1. Compromised guest `work` (UUID `<u1>`) sends `MSG_TRIGGER_SERVICE3` with `target_domain="uuid:<u1>"` for any service allowed from `work` to `work` (e.g., an `@anyvm @anyvm allow` rule, or `allow target=uuid:<u1>`, or `relayvm` targeting a `RemoteVM` whose `relayvm` is itself).
  2. `Request.__init__` (`parser.py:1040`) verifies `"uuid:<u1>" in system_info["domains"]` -> keeps `IntendedTarget("uuid:<u1>")`.
  3. `Allow.evaluate` (`parser.py:1218-1255`) passes `target="uuid:<u1>"` to `AllowResolution`.
  4. `AllowResolution.execute` (`parser.py:802-803`) checks `if request.source == target:` (`"work" == "uuid:<u1>"` -> `False`), then outputs `result=allow`, `target=uuid:<u1>`, `target_uuid=uuid:<u1>`.
  5. Additionally, in the RemoteVM branch (`parser.py:853-872`), if `request.source == target_info["relayvm"]`, line 802 compares `request.source == "remote1"` (`False`), and line 865 then rewrites `target` to `relayvm_name` (`== request.source`) without re-checking for loopback.
- **Attacker control, vulnerable code, and failure mechanism:**
  The compromised guest supplies its own UUID as `intended_target="uuid:<self-uuid>"` (sanitized with `"@:"` in `qrexec-daemon.c`).
  ```python
  # qubes-core-qrexec/qrexec/policy/parser.py:802-803
        # XXX remove when #951 gets fixed
        if request.source == target:
            raise AccessDenied("loopback qrexec connection not supported")
  ```
  Compare with `AbstractPolicy.collect_targets_for_ask` (`parser.py:1900-1903,1938-1941`), which explicitly resolves both `source_name` and `source_uuid` to strip self-targets. `AllowResolution.execute` compares raw strings, so `uuid:<self-uuid>` (and `relayvm` -> own `RemoteVM`) passes the check and proceeds to `qrexec_execute_vm` targeting the calling VM itself.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Requires a policy rule permitting `source -> source` (default `90-default.policy` has no `@anyvm @anyvm allow` rule without `target=dom0`; default `ask` rules require user approval and `collect_targets_for_ask` strips self-targets, so a custom allow rule or `allow target=uuid:<self>` or opt-in `relayvm` calling its own `RemoteVM` is required) plus knowing the qube's own UUID.
  - Security impact is minimal unless self-loopback `qrexec_execute_vm` wedges or leaks resources in `qrexec-daemon` (unverified in source review; in `ADV:16` rated LOW / intra-VM).
- **Decisive verification observation:**
  Evaluate an allow rule (`test.Svc * work @anyvm allow`) with `source="work"` and `intended_target="uuid:<work-uuid>"` (and negative control `intended_target="work"`). Observe that `"work"` raises `AccessDenied("loopback qrexec connection not supported")`, whereas `"uuid:<work-uuid>"` returns `result=allow` and `target_uuid=uuid:<work-uuid>`.
- **Duplicate check:** **Already reported in tracker (unfixed in `r44` and `r43`).** Tracked in `ADV:16-LOW-qrexec-policy-and-daemon-robustness` (`parser.py:787-789` in `r43`; note the additional `relayvm -> own RemoteVM` loopback path at `parser.py:857-866` noted above).
- **Comparison tree (`r43`):** **Yes, identical vulnerable code** at `r43` `qubes-core-qrexec/qrexec/policy/parser.py:786-787` and `842-850`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-core-qrexec/qrexec/policy/parser.py:AllowResolution.execute` and `qubesidx.py query "loopback qrexec connection request.source == target uuid"`: checked `AbstractPolicy.collect_targets_for_ask` (`parser.py:1900-1903,1938-1941`, properly checks both `source_name` and `source_uuid`) and `daemon/qrexec-daemon-common.c:qrexec_execute_vm` (`:109-228`, has no self-domain rejection).
- **Confidence:** **low** (for cross-boundary security impact; **high** that the bypass of the line 802 guard exists) — Under default Qubes policies no `@anyvm @anyvm allow` rule without `target=dom0` exists, and a compromised qube connecting to itself stays within the same domain unless it triggers a dom0 daemon resource leak.
