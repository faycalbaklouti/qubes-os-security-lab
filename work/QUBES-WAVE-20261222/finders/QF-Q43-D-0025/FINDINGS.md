# Security Audit Findings — Chunk Q43-D-0025

- **Chunk:** `Q43-D-0025` (`r43`, class `R43D`)
- **Scope:** `qubes-core-qrexec/qrexec/policy/parser.py:1-870` (43 functions)
- **Leads:** 9 total (3 `high`, 4 `medium`, 2 `low`) — 2 new for Qubes OS core (`Q43-D-0025-03`, `Q43-D-0025-04`) and 7 previously reported in tracker/upstream but still unfixed in both `r43` and `r44`.

---

## LEAD Q43-D-0025-01 | qubes-core-qrexec/qrexec/policy/parser.py:852 | RemoteVM AllowResolution.execute sends untrusted request.target instead of resolved self.target

- **Trust boundary:** `Compromised AppVM -> peer RemoteVM behind shared RelayVM` (via dom0 `qrexec-policy-daemon` and `qrexec-daemon`).
- **Call chain:**
  1. Guest sends `MSG_TRIGGER_SERVICE*` over vchan with `target_domain=<remote_vault>` -> `qubes-core-qrexec/daemon/qrexec-daemon.c:1492/1533/1580` (`handle_message_from_agent`) -> `handle_execute_service` (`:1281`) -> `handle_execute_service_child` (`:1182`) -> `send_request_to_daemon` (`:1011`).
  2. `qubes-core-qrexec/qrexec/tools/qrexec_policy_daemon.py:129` (`handle_client_connection`) -> `qrexec/tools/qrexec_policy_exec.py:381-395` (`handle_request`) -> `parser.Request.__init__` (`parser.py:1013`, sets `request.target = remote_vault`).
  3. Policy matches either an `ask` rule (user approves `remote_disp` via `AgentAskResolution.execute` -> `AskResolution.handle_user_response` (`parser.py:937`) -> `AllowResolution.from_ask_resolution` (`parser.py:765`, sets `self.target = remote_disp`)) or an `allow target=remote_disp` rule (`Allow.evaluate` at `parser.py:1218`).
  4. `AllowResolution.execute` (`qubes-core-qrexec/qrexec/policy/parser.py:837-859`) builds the policy response consumed by `qrexec-daemon.c:1213-1277`, which connects to `relayvm` with `service=<transport_rpc>+<request.target>+<service><arg>`.
- **Attacker control, vulnerable code, and failure mode:**
  The calling qube controls `request.target`. In `AllowResolution.execute` (`qubes-core-qrexec/qrexec/policy/parser.py:837-859`):
  ```python
        # RemoteVM case
        if target_info.get("type") == "RemoteVM":
            if not target_info.get("relayvm"):
                raise AccessDenied(f"{self.target}: relayvm is not set")
            if not target_info.get("transport_rpc"):
                raise AccessDenied(f"{self.target}: transport RPC is not set")
            relayvm_name = target_info["relayvm"]
            relayvm_info = request.system_info["domains"][relayvm_name]
            transport_rpc = target_info["transport_rpc"]

            lines.extend(
                [
                    f"target={relayvm_name}",
                    f"target_uuid=uuid:{relayvm_info['uuid']}",
                    f"autostart={self.autostart}",
                    f"requested_target={request.target}",
                    f"service={transport_rpc}+{request.target}+{request.service}{request.argument}",
                ]
            )
  ```
  Line 852 embeds the caller-controlled `request.target` instead of the resolved target name (`uuid_to_name(request.system_info["domains"], self.target)`). When an `ask` prompt resolves to `remote_disp` (the prompt does not display `request.target`) or a rule redirects via `allow target=remote_disp`, `qrexec-daemon` still instructs `relayvm` to route the RPC call to the attacker-named `remote_vault`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Requires the opt-in `RemoteVM` feature configured by hand with at least two `RemoteVM` entries sharing one `relayvm`, plus either a stock `ask` rule (`qubes.Filecopy`, `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp`) or an `allow target=` redirect, and the remote host's policy accepting the call to the substituted target. Not reachable on an unmodified default Qubes OS 4.3.2 installation (no `RemoteVM` exists by default).
- **Decisive verification observation:**
  Evaluate `AllowResolution.execute()` for a request with `intended_target="remote-vault"` approved via `AskResolution.handle_user_response(True, "remote-disp")` (and via an `allow target=remote-disp` rule, plus `allow target=uuid:<remote-disp-uuid>`). Before fix, the returned `service=` line contains `+remote-vault+`; after fix, it must contain `+remote-disp+`.
- **Duplicate check:** **Already reported (unfixed).** Tracked in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md` (`ADV:20`), open upstream PR `QubesOS/qubes-core-qrexec#263` (`[sec:mid]`), and related `QubesOS/qubes-issues#10914`.
- **Other tree (`r44`):** **Same vulnerable code present** at `r44/qubes-core-qrexec/qrexec/policy/parser.py:863-871` (`service = f"{transport_rpc}+{request.target}+{request.service}"` / `service += f"{request.argument}"`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:AllowResolution.execute`: checked `Allow.evaluate` (`parser.py:1178-1231`), `Ask.evaluate` (`parser.py:1272-1340`), `qubes/ext/admin.py:JustEvaluateAllowResolution.execute` (`:44-45`), and `qrexec_policy_graph.py:handle_single_action` (`:81-106`, uses `action.rule.action.target` when set). No other component formats RemoteVM `service=`.
  - `qubesidx.py query --tree r43 "RemoteVM transport_rpc relayvm requested_target service substitution"`: checked `daemon/qrexec-daemon.c:handle_execute_service_child` (`:1182-1279`, uses `service_name` directly when provided by policy), `daemon/qrexec-daemon-common.c:qrexec_execute_vm` (`:109-228`), `qrexec/client.py:make_command` (`:100-118`). No sibling variant outside `AllowResolution.execute`.
- **Confidence:** `high` — direct, unambiguous use of untrusted `request.target` instead of resolved `self.target`, already confirmed live in `ADV:20`.

---

## LEAD Q43-D-0025-02 | qubes-core-qrexec/qrexec/policy/parser.py:793 | AllowResolution.execute omits policy_source= for dom0 targets, misattributing RemoteVM calls to relayvm

- **Trust boundary:** `RemoteVM / RelayVM -> dom0` (dom0 qrexec services using `QREXEC_REMOTE_DOMAIN` for attribution or authorization).
- **Call chain:**
  1. `relayvm` sends `MSG_TRIGGER_SERVICE4` with `source_domain=<remote_vm>` and `target_domain=dom0` (or `@adminvm`) -> `daemon/qrexec-daemon.c:1580` -> `send_request_to_daemon` (`:1018`, sends `source=<relayvm>`, `requested_source=<remote_vm>`).
  2. `parser.Request.__init__` (`parser.py:1022-1039`) verifies `<remote_vm>` is a `RemoteVM` with `relayvm == <relayvm>`, sets `self.relayvm = <relayvm>` and `self.source = <remote_vm>`.
  3. Policy evaluates against `source=<remote_vm>` (e.g., default `90-default.policy` `qubes.FeaturesRequest * @anyvm dom0 allow`, `qubes.SyncAppMenus`, `qubes.NotifyUpdates`, `qubes.WindowIconUpdater`, or custom `svc * remote_vm dom0 allow` even if `svc * relayvm dom0 deny`).
  4. `AllowResolution.execute` (`parser.py:793-805`) returns without `policy_source=`.
  5. `daemon/qrexec-daemon.c:1223-1227` sees `policy_source == NULL` and falls back to `source_domain = remote_domain_name` (`<relayvm>`), invoking the dom0 service with `QREXEC_REMOTE_DOMAIN=<relayvm>`.
- **Attacker control, vulnerable code, and failure mode:**
  A `RemoteVM` (or compromised `relayvm`) triggers a call to `dom0` with `requested_source=<remote_vm>`. In `AllowResolution.execute` (`qubes-core-qrexec/qrexec/policy/parser.py:793-805`):
  ```python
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
  Unlike the `@dispvm:` (`:819-820`), `RemoteVM` (`:857-858`), and default (`:868-869`) branches, the `is_dom0(target)` branch never appends `policy_source={request.source}`. Consequently, dom0 executes the service as if `<relayvm>` made the call: an untrusted `RemoteVM` whose relay forwards dom0 calls can modify `<relayvm>`'s dom0 features/appmenus/update state under default `@anyvm dom0 allow` rules, and a compromised `<relayvm>` denied by `svc * relayvm dom0 deny` can bypass that rule when `<remote_vm>` is allowed.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Requires opt-in `RemoteVM` setup with a `relayvm` forwarding calls (`MSG_TRIGGER_SERVICE4` with `requested_source`) targeting `dom0`. Not reachable on default Qubes OS 4.3.2 without `RemoteVM`.
- **Decisive verification observation:**
  Evaluate `AllowResolution.execute()` for a `Request` with `source="relayvm"`, `requested_source="remotevm"`, and `target="dom0"` (and `target="@adminvm"`). Before fix, the output omits `policy_source=`; after fix, it must include `policy_source=remotevm` (normalized via `uuid_to_name`).
- **Duplicate check:** **Already reported (unfixed).** Tracked in `/srv/lanes/qubeswave/history.tsv` and `ref/tracker/advisories/02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md` (`ADV:20`; unsubmitted tracker patch `remotevm-dom0-policy-source-main.patch`).
- **Other tree (`r44`):** **Same vulnerable code present** at `r44/qubes-core-qrexec/qrexec/policy/parser.py:809-821`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:AllowResolution.execute`: checked `Allow.evaluate`, `Ask.evaluate`, `JustEvaluateAllowResolution.execute`; only `AllowResolution.execute` emits `policy_source=`.
  - `qubesidx.py query --tree r43 "policy_source dom0 requested_source relayvm attribution"`: checked `Request.__init__` (`parser.py:984-1039`), `collect_targets_for_ask` (`parser.py:1857-1926`), and `qubes-gui-daemon/gui-daemon/xside.c:evaluate_clipboard_policy*` (`:1426-1538`, does not use `requested_source`). No sibling variant.
- **Confidence:** `medium` — clear code defect and real caller-attribution confusion in dom0 services, scoped to opt-in `RemoteVM` configurations.

---

## LEAD Q43-D-0025-03 | qubes-core-qrexec/qrexec/policy/parser.py:441 | IntendedTarget.verify fallback to @default creates a default-config qube-existence oracle via qubes.Notifications

- **Trust boundary:** `Compromised guest (any AppVM, DispVM, TemplateVM, NetVM, or USBVM) -> dom0` (confidentiality break: leaks existence of other qube names and UUIDs, including halted, internal, and Vault qubes, under unmodified Qubes OS 4.3.2 defaults).
- **Call chain:**
  1. Unprivileged guest invokes `qrexec-client-vm <guessed_name_or_uuid> qubes.Notifications` (or a TemplateVM invokes `qubes.UpdatesProxy`).
  2. `daemon/qrexec-daemon.c:1492/1533/1580` -> `send_request_to_daemon` (`:1011`) -> `qrexec_policy_daemon.py:129` -> `qrexec_policy_exec.py:381` -> `parser.Request.__init__` (`parser.py:1013`) -> `IntendedTarget(target).verify(system_info=system_info)` (`parser.py:420-451`).
  3. `policy.evaluate(request)` matches default `/etc/qubes/policy.d/90-default.policy:68`:
     `qubes.Notifications * @anyvm @default allow target=dom0`
     (and for TemplateVMs, `90-default.policy:74,78`: `qubes.UpdatesProxy * @type:TemplateVM @default allow target=sys-net`).
- **Attacker control, vulnerable code, and failure mode:**
  Any compromised guest controls the `intended_target` string sent over vchan (`[A-Za-z0-9._-@:]`). In `IntendedTarget.verify` (`qubes-core-qrexec/qrexec/policy/parser.py:441-451`):
  ```python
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
  `system_info["domains"]` (`qrexec/utils.py:157-167`, from `qubesd` `internal.GetSystemInfo`) contains every domain name and `uuid:<uuid>` on the system — including halted qubes, VaultVMs, active/preloaded disposables, and `internal=True` qubes.
  - When `<guessed_name>` **does not exist**, `IntendedTarget.verify` rewrites `request.target` to `DefaultVM("@default")`. That matches `90-default.policy:68` (`qubes.Notifications * @anyvm @default allow target=dom0`), so the call is **allowed** (exit code 0, **zero** dom0 notification popup, zero ask dialog).
  - When `<guessed_name>` **does exist**, `IntendedTarget.verify` preserves `IntendedTarget(<guessed_name>)`. That does NOT match `@default` on line 68, falls off the end of `90-default.policy`, and raises `AccessDenied` (exit code 126).
  Thus a compromised guest can probe an unbounded dictionary of sensitive qube names (e.g., `vault`, client/project names, `sys-whonix`, or active `dispNNNN` instances) with **every wrong guess completely silent** and an immediate binary distinction on any existing qube.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Works under **unmodified Qubes OS 4.3.2 defaults** from any qube. Limitations: only confirms guessed names/UUIDs (does not enumerate unknown random names); on an existing-name hit, `qrexec_policy_exec.py:403-415` sends a dom0 "Denied" desktop notification unless the calling qube has `guivm=None` (headless), and misses are logged in the dom0 journal. Note also that `IntendedTarget.verify`'s fallback to `@default` is intentional legacy behavior (`qrexec/tests/policy_parser.py:605-607`), so closing the oracle without breaking `@default` fallback requires either changing `90-default.policy` or stopping `@default` rewriting for non-existent explicit targets on `@default`-only services.
- **Decisive verification observation:**
  From an unprivileged AppVM on default Qubes OS 4.3.2, evaluate `qubes.Notifications+` against `no-such-qube-xyz` vs an existing halted qube (e.g., `vault`) and against `uuid:<vault-uuid>`. Before fix, `no-such-qube-xyz` resolves to `AllowResolution(target="dom0")` (exit 0, no prompt/denial) while `vault` and `uuid:<vault-uuid>` raise `AccessDenied` (exit 126).
- **Duplicate check:** **New for Qubes OS core.** Previously observed only as part of third-party `ADV:04-LOW-qubes-mcp-qube-name-probes` (`alex-schose/qubes-mcp#4`), whose advisory explicitly remarked *"The notification half is the default behavior of Qubes OS 4.3 for every qube"*; no issue or advisory exists for `qubes-core-qrexec` / `QubesOS/qubes-issues` in `history.tsv` or `ref/tracker/`. Distinct from `QSB-038` (2018).
- **Other tree (`r44`):** **Same vulnerable code present** at `r44/qubes-core-qrexec/qrexec/policy/parser.py:453-462` (and `90-default.policy:68`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:IntendedTarget.verify`: checked `_BaseTarget.expand` (`:388-395`), `DispVM.verify` (`:607-608`), `ActionType.actual_target` (`:1084-1094`), `DefaultVM.verify` (`:539-540`), `TypeVM.expand` (`:557-564`). Only `IntendedTarget.verify` performs the nonexistent-to-`@default` rewrite.
  - `qubesidx.py query --tree r43 "nonexistent target fallback default oracle"`: checked `daemon/qrexec-daemon-common.c:target_refers_to_dom0` (`:54-66`) and `Deny.actual_target` (`parser.py:1135-1138`). Same pattern also affects `qubes.UpdatesProxy` (`90-default.policy:74,78`) for TemplateVMs.
- **Confidence:** `medium` — confirmed under default Qubes OS 4.3.2 configuration and already observed live in `ADV:04`; rated `medium` rather than `high` because hits emit a dom0 "Denied" notification (for GUI-attached callers), misses only test guessed names, and the `@default` fallback is tested legacy behavior.

---

## LEAD Q43-D-0025-04 | qubes-core-qrexec/qrexec/policy/parser.py:554 | TypeVM.match/expand and TagVM.match/expand handle dom0 inconsistently with @adminvm and documented dom0 exclusion

- **Trust boundary:** `Compromised guest -> dom0` (policy bypass under custom policy rules using `@type:AdminVM` or a tag present on `dom0`).
- **Call chain:**
  1. Guest sends `MSG_TRIGGER_SERVICE*` with `target_domain="dom0"`, `"uuid:00000000-0000-0000-0000-000000000000"`, or `"@adminvm"` -> `qrexec-daemon.c` -> `qrexec_policy_daemon.py` -> `qrexec_policy_exec.py` -> `parser.Request.__init__` (`parser.py:1013`).
  2. `AbstractPolicy.find_matching_rule` (`parser.py:1844`) -> `Rule.is_match` (`parser.py:1577`) -> `TypeVM.match` (`parser.py:547-555`) or `TagVM.match` (`parser.py:571-579`).
  3. For `ask` rules, `Ask.evaluate` -> `AbstractPolicy.collect_targets_for_ask` (`parser.py:1880`) -> `TypeVM.expand` (`parser.py:557-564`) or `TagVM.expand` (`parser.py:581-588`).
  4. Also called by `qubes-core-admin/qubes/ext/admin.py:127,178` (`admin.vm.List` passes `dest="dom0"`, whereas `admin.Events` passes `dest="@adminvm"` for global Qubes events at `qubes/ext/admin.py:156`).
- **Attacker control, vulnerable code, and failure mode:**
  The calling guest chooses freely among `"dom0"`, `"uuid:00000000-0000-0000-0000-000000000000"`, and `"@adminvm"` as its `intended_target`; all three execute in `dom0` via `Allow.evaluate:1209` and `AllowResolution.execute:793` (`is_dom0(target)`). Yet `TypeVM` (`qubes-core-qrexec/qrexec/policy/parser.py:547-564`) and `TagVM` (`:571-588`) read:
  ```python
  class TypeVM(Source, Target):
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

      def expand(
          self, *, system_info: FullSystemInfo
      ) -> Iterable[IntendedTarget]:
          for name, domain in system_info["domains"].items():
              if name.startswith("uuid:"):
                  continue
              if domain["type"] == self.value:
                  yield IntendedTarget(name)


  class TagVM(Source, Target):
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

      def expand(
          self, *, system_info: FullSystemInfo
      ) -> Iterable[IntendedTarget]:
          for name, domain in system_info["domains"].items():
              if name.startswith("uuid:"):
                  continue
              if self.value in domain["tags"]:
                  yield IntendedTarget(name)
  ```
  `system_info["domains"]` contains `"dom0"` and `"uuid:00000000-0000-0000-0000-000000000000"`, NOT `"@adminvm"`. This breaks **both** possible security invariants:
  1. **Contradicts documentation (`doc/qrexec-policy.rst:41-42`):** The docs explicitly state: *"Dom0 can only be matched explicitly - either as `dom0` or `$adminvm` keyword. None of `$anyvm`, `$tag:some-tag`, `$type:AdminVM` will match."* Because `TypeVM.match`/`expand` and `TagVM.match`/`expand` do not exclude `is_dom0(...)`, tagging `dom0` with a tag also used in an `allow`/`ask` rule (`svc * @anyvm @tag:<tag> allow`) lets a guest reach `dom0` by targeting `"dom0"` or `"uuid:00000000-0000-0000-0000-000000000000"` (and exposes `"dom0"` in `targets_for_ask`).
  2. **Contradicts `dom0`/`@adminvm` commutativity (`parser.py:493-497`) and enables deny bypass:** Because `qrexec/tests/policy_parser.py:616-619` currently tests `("@type:AdminVM", "dom0", True)` and `("@tag:dom0-tag", "dom0", True)` while testing `False` for `"@adminvm"`, an administrator writing `svc * @anyvm @type:AdminVM deny` or `svc * @anyvm @tag:<dom0-tag> deny` before a fallback `* allow` (or `* ask`) sees calls to `dom0` denied, yet a compromised guest bypasses the deny rule simply by calling `qrexec-client-vm @adminvm svc`, which skips the deny rule and executes in `dom0`. Likewise, `TypeVM.expand`/`TagVM.expand` yield `"dom0"` while `AdminVM.expand` yields `"@adminvm"`, failing to cancel each other in `collect_targets_for_ask`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Requires custom administrator policy rules using `@type:AdminVM` (e.g., before `* allow/ask`) or a custom tag added to `dom0` via `qvm-tags dom0 add <tag>`. Under unmodified Qubes OS 4.3.2 defaults, `dom0` has no tags and no shipped `.policy` file uses `@type:AdminVM`.
- **Decisive verification observation:**
  Evaluate policy:
  ```
  test.Svc * @anyvm @type:AdminVM deny
  test.Svc * @anyvm * allow
  ```
  with target `"dom0"` (denied) vs target `"@adminvm"` (currently returns `AllowResolution(target="dom0")`). Also evaluate `test.Svc * @anyvm @tag:dom0-tag allow` with target `"dom0"` (currently returns `AllowResolution(target="dom0")`, violating `doc/qrexec-policy.rst:41-42`).
- **Duplicate check:** **New.** Zero matches for `TypeVM` or `TagVM` `dom0`/`@adminvm` inconsistency in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/advisories/`.
- **Other tree (`r44`):** **Same vulnerable code present** at `r44/qubes-core-qrexec/qrexec/policy/parser.py:558-599`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:TypeVM.match` and `TagVM.match`: checked `AnyVM.match` (`:512-519`, uses `not is_dom0(other)`), `VMToken.match` (`:349-361`, uses `is_dom0`), `AdminVM.match` (`:498-505`, uses `is_dom0`), `DispVM.match`, `DispVMTag.match`. Only `TypeVM` and `TagVM` fail to treat `dom0`/`@adminvm` consistently.
  - `qubesidx.py query --tree r43 "TypeVM TagVM @adminvm dom0 is_dom0 match expand"`: checked `qubes-core-admin/qubes/api/admin.py:vm_tag_get` (`:612-620`, operates directly on `self.dest.tags`, unaffected), `DispVMTag.expand` (`:701-706`, guarded by `template_for_dispvms`, False on dom0).
- **Confidence:** `medium` — directly verified in source and upstream's own test assertions (`policy_parser.py:616-619`) against `doc/qrexec-policy.rst:41-42`; requires non-default custom policy rules or a tag on `dom0`.

---

## LEAD Q43-D-0025-05 | qubes-core-qrexec/qrexec/policy/parser.py:644 | DispVMTemplate.match omits [8:] prefix slice on @dispvm comparison, bypassing @dispvm:uuid:<uuid> deny rules

- **Trust boundary:** `Compromised guest -> DispVM` (policy bypass of UUID-addressed disposable deny rules without user interaction).
- **Call chain:**
  1. Guest sends `MSG_TRIGGER_SERVICE*` with `target_domain="@dispvm"` -> `qrexec-daemon.c` -> `qrexec_policy_daemon.py` -> `qrexec_policy_exec.py` -> `parser.Request.__init__` (`parser.py:1013`, `request.target = DispVM("@dispvm")`).
  2. `AbstractPolicy.find_matching_rule` -> `Rule.is_match` (`parser.py:1577`) -> `DispVMTemplate.match` (`parser.py:630-651`).
- **Attacker control, vulnerable code, and failure mode:**
  Guest chooses `target="@dispvm"` (whose `default_dispvm` has UUID `<UUID>`). In `DispVMTemplate.match` (`qubes-core-qrexec/qrexec/policy/parser.py:638-651`):
  ```python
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
  Lines 644-648 pass `self` (`"@dispvm:uuid:<UUID>"`) and `other_template` (`"@dispvm:<name>"`) to `match_strings()` WITHOUT stripping the 8-byte `"@dispvm:"` prefix (unlike line 651). Inside `match_strings()` (`parser.py:224`), `self.startswith("uuid:")` is `False`, so it falls through to literal string equality `self == other_template`, returning `False`. A policy rule `svc * src @dispvm:uuid:<UUID> deny` before `svc * src @dispvm allow` (or `@anyvm allow`) is silently skipped, allowing execution in the denied disposable template.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Requires a custom administrator deny rule specifying the disposable template by UUID (`@dispvm:uuid:<UUID>`) ahead of a broader `@dispvm`/`@anyvm` allow rule. No shipped policy in Qubes OS 4.3.2 writes `@dispvm:uuid:` rules.
- **Decisive verification observation:**
  Evaluate policy `test.Svc * test-vm1 @dispvm:uuid:<default-dvm-uuid> deny` followed by `test.Svc * test-vm1 @dispvm allow` with `target="@dispvm"`. Before fix, it returns `AllowResolution(target="@dispvm:default-dvm")`; after fix, it must raise `AccessDenied`.
- **Duplicate check:** **Already reported (unfixed).** Tracked in `history.tsv` and `ref/tracker/advisories/02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md` (`ADV:20`, H02-04).
- **Other tree (`r44`):** **Same vulnerable code present** at `r44/qubes-core-qrexec/qrexec/policy/parser.py:657-661`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:DispVMTemplate.match`: checked `DispVMTag.match` (`:677-699`, uses `other.value` which strips `@dispvm:`, so `uuid:` works there), `DispVM.match`, `VMToken.match`, `DispVMTemplate.verify` (`:661-670`, uses `self.value`).
  - `qubesidx.py query --tree r43 "DispVMTemplate @dispvm:uuid match_strings prefix slice"`: checked all 6 top hits (`DispVMTemplate.match`, `DispVMTag.match`, `DispVM.get_dispvm_template`, `DispVMTag.expand`, `DispVMTemplate.verify`, `DispVMTemplate.expand`); no other caller passes `@dispvm:`-prefixed strings to `match_strings`.
- **Confidence:** `high` — obvious missing `[8:]` slice right above line 651 where `[8:]` is applied, already confirmed live in `ADV:20`.

---

## LEAD Q43-D-0025-06 | qubes-core-qrexec/qrexec/policy/parser.py:649 | DispVMTemplate.match and DispVMTag.match accept source-column @dispvm: rules that never match

- **Trust boundary:** `Compromised DispVM (source) -> target qube or dom0` (policy bypass: source-column `@dispvm:<template>` and `@dispvm:@tag:<tag>` deny rules silently fail open).
- **Call chain:**
  1. Compromised running DispVM (`disp1234`, based on `dvm-tpl`) initiates any qrexec call -> `qrexec-daemon.c` -> `qrexec_policy_daemon.py` -> `qrexec_policy_exec.py` -> `parser.Request.__init__` (`request.source = "disp1234"`, a plain `str`).
  2. `Rule.is_match_but_target` (`parser.py:1605`) calls `self.source.match(request.source, system_info=request.system_info)`.
  3. Because both `DispVMTemplate` (`parser.py:626`) and `DispVMTag` (`parser.py:673`) inherit from `Source`, rules with `@dispvm:<tpl>` or `@dispvm:@tag:<tag>` in column 3 pass parsing and `qubes-policy-lint` and dispatch to `DispVMTemplate.match` (`:630-651`) or `DispVMTag.match` (`:677-699`).
- **Attacker control, vulnerable code, and failure mode:**
  Any running DispVM initiates a call; its `request.source` is its domain name (`str`), never a `DispVMTemplate` instance. In `DispVMTemplate.match` (`parser.py:649-650`):
  ```python
        if not isinstance(other, DispVMTemplate):
            return False  # not a disposable VM template
  ```
  And in `DispVMTag.match` (`parser.py:688-691`):
  ```python
        if not isinstance(other, DispVMTemplate):
            # 1) original other may have been neither @dispvm:<name> nor @dispvm
            # 2) other.get_dispvm_template() may have been None
            return False
  ```
  Both checks unconditionally return `False` for every `str` `request.source`. Thus an administrator rule such as `qubes.OpenURL * @dispvm:untrusted-dvm @anyvm deny` (documented as valid in `doc/multifile-policy.markdown:43-44` and accepted without warning by `FilePolicy`/`ValidateParser`) silently never matches and falls through to later `allow`/`ask` rules.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Requires custom administrator policy rules using `@dispvm:<template>` or `@dispvm:@tag:<tag>` in column 3 (`SRCQUBE`). No shipped policy in Qubes OS 4.3.2 uses these tokens in the source column. (Maintainers indicated in `qubes-issues#11017` that `@dispvm:*` should not be used in the source column and should warn/error rather than silently fail open.)
- **Decisive verification observation:**
  Parse and evaluate `test.Svc * @dispvm:default-dvm @anyvm deny` followed by `test.Svc * @anyvm @anyvm allow` for a request whose `source` is a DispVM based on `default-dvm` (and similarly `@dispvm:@tag:tag3`). Before fix, parsing succeeds with no error/warning and evaluation returns `AllowResolution`; after fix, either parsing rejects/warns on source-column `@dispvm:` tokens or matching honors them.
- **Duplicate check:** **Already reported (unfixed).** Tracked in `history.tsv`, `ADV:20` (H02-03), and upstream `QubesOS/qubes-issues#11017`.
- **Other tree (`r44`):** **Same vulnerable code present** at `r44/qubes-core-qrexec/qrexec/policy/parser.py:639,662,686,701`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:DispVMTag.match`: checked `DispVMTemplate.match` (same bug), `TagVM.match` (works on `str` source), `DispVM.match` (does NOT inherit `Source`, so rejected at parse time).
  - `qubesidx.py query --tree r43 "DispVM source column match"`: checked `DispVMTag.match`, `DispVMTemplate.match`, `DispVM.get_dispvm_template`, `TagVM.match`; no other `Source` subclass fails on `str` `request.source`.
- **Confidence:** `high` — unambiguous dead-code branch for `Source` inheritance, already confirmed live in `ADV:20` and `qubes-issues#11017`.

---

## LEAD Q43-D-0025-07 | qubes-core-qrexec/qrexec/policy/parser.py:487 | AdminVM/WildcardVM/AnyVM/DispVM.expand emit unnormalized @adminvm and @dispvm tokens, defeating deny-before-ask subtraction

- **Trust boundary:** `Compromised guest -> denied target DispVM or dom0` (weakens policy enforcement in interactive `ask` dialogs by offering explicitly denied targets).
- **Call chain:**
  1. Guest triggers a service matching an `ask` rule (e.g., `qubes.OpenURL * src @anyvm ask` or `* * src * ask`) beneath an earlier `deny` rule (`@dispvm:<default_dvm> deny`, `@dispvm:@tag:<tag> deny`, `@adminvm deny`, or `dom0 deny`).
  2. `Ask.evaluate` (`parser.py:1290`) -> `AbstractPolicy.collect_targets_for_ask` (`parser.py:1857-1926`) iterates `reversed(self.rules)`, calling `rule_target.expand(system_info=...)` (`parser.py:1880`) and removing `deny` expansions via `targets.difference_update(expansion)` (`:1897`), then expands `@dispvm` (`:1900-1906`) and `@adminvm` (`:1909-1911`) ONLY AFTER the loop finishes.
- **Attacker control, vulnerable code, and failure mode:**
  In `qubes-core-qrexec/qrexec/policy/parser.py`:
  ```python
  # WildcardVM.expand (472-479):
      def expand(self, *, system_info: FullSystemInfo) -> Iterable[VMToken]:
          for name, domain in system_info["domains"].items():
              if name.startswith("uuid:"):
                  continue
              yield IntendedTarget(name)
              if domain["template_for_dispvms"]:
                  yield DispVMTemplate("@dispvm:" + name)
          yield DispVM("@dispvm")

  # AdminVM.expand (487-488):
      def expand(self, *, system_info: FullSystemInfo) -> Iterable["AdminVM"]:
          yield self

  # AnyVM.expand (521-529):
      def expand(self, *, system_info: FullSystemInfo) -> Iterable[VMToken]:
          for name, domain in system_info["domains"].items():
              if name.startswith("uuid:"):
                  continue
              if not is_dom0(name):
                  yield IntendedTarget(name)
              if domain["template_for_dispvms"]:
                  yield DispVMTemplate("@dispvm:" + name)
          yield DispVM("@dispvm")

  # DispVM.expand (604-605):
      def expand(self, *, system_info: FullSystemInfo) -> Iterable["DispVM"]:
          yield self
  ```
  Two set-subtraction mismatches result during `collect_targets_for_ask`:
  1. **`@adminvm` vs `dom0`:** `AdminVM.expand` yields `"@adminvm"` while `WildcardVM.expand`, `_BaseTarget.expand`, `TypeVM.expand`, and `TagVM.expand` yield `"dom0"`. Thus `@adminvm deny` above `* ask` fails to subtract `"dom0"`, and `dom0 deny` (or `uuid:0000... deny`) above `@adminvm ask` fails to subtract `"@adminvm"`, which line 1911 then rewrites to `"dom0"`.
  2. **`@dispvm` vs `@dispvm:<default_dvm>`:** `WildcardVM.expand`, `AnyVM.expand`, and `DispVM.expand` yield raw `"@dispvm"`, while `DispVMTemplate.expand` and `DispVMTag.expand` yield `"@dispvm:<name>"`. Thus `@dispvm:<default_dvm> deny` or `@dispvm:@tag:<tag> deny` above `@anyvm ask` / `* ask` / `@dispvm ask` removes `"@dispvm:<default_dvm>"` but leaves `"@dispvm"` in `targets`, and lines 1900-1906 then expand `"@dispvm"` and re-add `"@dispvm:<default_dvm>"` into `targets_for_ask`.
  If the user selects that offered target in the prompt (or `assume_yes_for_ask` is used), `AskResolution.handle_user_response` permits execution against the denied target.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Requires custom deny-before-ask policy rules AND (for normal interactive calls) the dom0 user selecting the denied target in the confirmation prompt; an untrusted caller cannot pick the target unilaterally in the prompt. Not triggered by unmodified default policies.
- **Decisive verification observation:**
  Call `policy.collect_targets_for_ask(request)` on: (a) `svc * src @dispvm:default-dvm deny` + `svc * src @anyvm ask`; (b) `svc * src @adminvm deny` + `svc * src * ask`; (c) `svc * src dom0 deny` + `svc * src @adminvm ask`. Before fix, `@dispvm:default-dvm` (in (a)) and `dom0` (in (b) and (c)) appear in `targets_for_ask`; after fix, all three must be excluded.
- **Duplicate check:** **Already reported (unfixed).** Tracked in `history.tsv`, `ADV:20` (H02-04), and upstream draft PR `QubesOS/qubes-core-qrexec#250` (covering the `@dispvm` case).
- **Other tree (`r44`):** **Same vulnerable code present** at `r44/qubes-core-qrexec/qrexec/policy/parser.py:483-499,532-540,615-616` (and `collect_targets_for_ask:1890-1959`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:AdminVM.expand`: checked `DefaultVM.expand`, `DispVM.expand`, `AnyVM.expand`, `WildcardVM.expand`, `DispVMTemplate.expand`. All affected `expand()` implementations are included in this lead.
  - `qubesidx.py query --tree r43 "collect_targets_for_ask expand deny @dispvm @adminvm"`: checked `AbstractPolicy.collect_targets_for_ask` (`parser.py:1857-1926`) and `Compat40Parser.collect_targets_for_ask` (`parser_compat.py:177-178`, delegates to master). No other target-collection loop exists.
- **Confidence:** `medium` — verified code bug confirmed live in `ADV:20`, rated `medium` because exploitation needs custom deny-before-ask rules and user selection in dom0's ask dialog.

---

## LEAD Q43-D-0025-08 | qubes-core-qrexec/qrexec/policy/parser.py:610 | Unchecked system_info lookups in DispVM.get_dispvm_template, DispVMTemplate.expand, and DispVMTag.match

- **Trust boundary:** `dom0 policy/configuration state -> qrexec-policy-daemon` (reliability / fail-closed ask-evaluation denial & defense-in-depth validation gap).
- **Call chain:**
  1. Guest triggers a call evaluated by `Ask.evaluate` -> `collect_targets_for_ask` (`parser.py:1880`) -> `DispVMTemplate.expand` (`:653-658`), OR triggers a call targeting `@dispvm` hitting `DispVMTag.match` (`:677-699`) or `Allow.evaluate` (`:1199`) -> `DispVM.get_dispvm_template` (`:610-623`).
- **Attacker control, vulnerable code, and failure mode:**
  In `qubes-core-qrexec/qrexec/policy/parser.py`:
  ```python
  # DispVM.get_dispvm_template (610-623):
      @staticmethod
      def get_dispvm_template(
          source: str,
          *,
          system_info: FullSystemInfo,
      ) -> Optional["DispVMTemplate"]:
          _system_info = system_info["domains"]
          if source not in _system_info:
              return None
          template = _system_info[source].get("default_dispvm", None)
          if template is None:
              return None
          return DispVMTemplate("@dispvm:" + template)

  # DispVMTemplate.expand (653-658):
      def expand(
          self, *, system_info: FullSystemInfo
      ) -> Iterable["DispVMTemplate"]:
          info = system_info["domains"]
          if info[self.value]["template_for_dispvms"]:
              yield uuid_to_name(info, self)

  # DispVMTag.match (685-695):
          if isinstance(other, DispVM):
              assert source is not None
              other = other.get_dispvm_template(source, system_info=system_info)
          if not isinstance(other, DispVMTemplate):
              return False
          domain = system_info["domains"][other.value]
  ```
  1. `DispVMTemplate.expand:657` indexes `info[self.value]` without checking `self.value in info` (compare `_BaseTarget.expand:394`). Because `collect_targets_for_ask:1880` iterates `rule_target.expand(...)` outside its `try/except KeyError` block (`:1883-1895`), a single stale rule naming a deleted `@dispvm:<gone>` causes an unhandled `KeyError` that breaks every `ask` call matching `(service, argument, source)` (fails closed without Denial notification).
  2. `DispVM.get_dispvm_template:617-623` does not check `template in _system_info` or `_system_info[template]["template_for_dispvms"]`. If `default_dispvm` points to a missing domain, `DispVMTag.match:693` and `collect_targets_for_ask:1923` crash with unhandled `KeyError`; if `default_dispvm` points to a non-template (`template_for_dispvms=False`), `Allow.evaluate:1199` returns `AllowResolution(target="@dispvm:<non-tpl>")` instead of `AccessDenied`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  Not triggerable by an untrusted guest alone: requires either a stale dom0 policy file naming a deleted disposable template (`DispVMTemplate.expand`), or a corrupt/inconsistent `system_info` `default_dispvm` (`qubesd` prevents deleting referenced `default_dispvm` and enforces `template_for_dispvms` in `admin.vm.CreateDisposable`). Always fails closed in live dom0.
- **Decisive verification observation:**
  (a) Call `collect_targets_for_ask` when any matching rule references `@dispvm:deleted-dvm` -> raises unhandled `KeyError` instead of skipping cleanly. (b) Evaluate `svc * test-invalid-dvm @dispvm allow` (using upstream's own fixture where `test-invalid-dvm.default_dispvm = "test-vm1"` with `template_for_dispvms=False`) -> returns `AllowResolution` instead of raising `AccessDenied`.
- **Duplicate check:** **Already reported (unfixed).** Tracked in `history.tsv`, `ADV:50-LOW-linux-utils-utf8-unpacker-qrexec-u2f-split-gpg2-and-rpm-oxide`, and `ref/tracker/audit/phase1/qrexec.md` #4.
- **Other tree (`r44`):** **Same vulnerable code present** at `r44/qubes-core-qrexec/qrexec/policy/parser.py:621-636,666-671,698-706`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:DispVM.get_dispvm_template` and `DispVMTemplate.expand`: checked `DispVMTemplate.verify` (`:661-670`, properly checks both membership and `template_for_dispvms`), `AnyVM.expand`, `WildcardVM.expand`, `DispVMTag.expand`, and `qubes-core-admin/qubes/vm/mix/dvmtemplate.py:dispvms` (`:53-63`, iterates live domains safely).
  - `qubesidx.py query --tree r43 "get_dispvm_template template_for_dispvms KeyError system_info domains"`: checked `qrexec/utils.py:get_system_info` (`:150-175`); all policy-layer variants are captured here.
- **Confidence:** `low` — real reliability/defense-in-depth bugs, but fail closed and cannot cross a trust boundary under Qubes OS defaults.

---

## LEAD Q43-D-0025-09 | qubes-core-qrexec/qrexec/policy/parser.py:788 | AllowResolution.execute loopback check bypassed via uuid:<self> and policy_source emits raw UUID

- **Trust boundary:** `Compromised guest -> self` (loopback guard bypass) and `Compromised RelayVM -> target qube` (raw `uuid:<uuid>` delivered in `QREXEC_REMOTE_DOMAIN`).
- **Call chain:**
  1. Guest sends `MSG_TRIGGER_SERVICE*` with `target_domain="uuid:<own_uuid>"` (under a policy allowing it) -> `qrexec-daemon.c` -> `Allow.evaluate` -> `AllowResolution.execute` (`parser.py:788`).
  2. For `policy_source`: `relayvm` sends `MSG_TRIGGER_SERVICE4` with `source_domain="uuid:<remotevm_uuid>"` -> `Request.__init__` (`parser.py:1022-1039`, sets `self.source = "uuid:<remotevm_uuid>"`) -> `AllowResolution.execute` (`parser.py:820,858,869`).
- **Attacker control, vulnerable code, and failure mode:**
  In `AllowResolution.execute` (`qubes-core-qrexec/qrexec/policy/parser.py:786-790, 819-820, 857-858, 868-869`):
  ```python
        # XXX remove when #951 gets fixed
        if request.source == target:
            raise AccessDenied("loopback qrexec connection not supported")
  ...
            if request.requested_source:
                lines.append(f"policy_source={request.source}")
  ```
  1. Line 788 compares `request.source == target` by raw string equality instead of `match_strings()` (or resolving UUIDs to names). Because `request.source` is the qube name while `target` can be `"uuid:<source_uuid>"` (and vice versa if `requested_source` was a UUID), the loopback guard is bypassed and `AllowResolution.execute` permits a self-directed connection.
  2. Lines 820, 858, and 869 emit `policy_source={request.source}` without `uuid_to_name(...)`. If a `relayvm` specifies `requested_source="uuid:<remotevm_uuid>"`, `qrexec-daemon.c:1224` forwards `uuid:<remotevm_uuid>` as `QREXEC_REMOTE_DOMAIN` to the target service instead of the RemoteVM's name.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  (1) Loopback bypass needs a policy allowing the guest to call itself (e.g., an `allow` rule with `@anyvm @anyvm`), and only connects the guest to itself (intra-VM, no cross-qube security impact). (2) Raw-UUID `policy_source` requires opt-in `RemoteVM` setup and a relay sending a UUID in `requested_source`.
- **Decisive verification observation:**
  (a) Call `AllowResolution.execute()` with `source="test-vm1"` and `target="uuid:<test-vm1-uuid>"` -> returns `result=allow` instead of raising `AccessDenied("loopback qrexec connection not supported")`. (b) Call `AllowResolution.execute()` with `source="relayvm"`, `requested_source="uuid:<remotevm-uuid>"`, `target="test-vm2"` -> emits `policy_source=uuid:<remotevm-uuid>` instead of `policy_source=<remotevm-name>`.
- **Duplicate check:** **Already reported (unfixed).** Loopback bypass tracked in `ADV:16` / `ref/tracker/verification/02-gemini-4-carbon-c-boundary-review.md` (F5); `policy_source` UUID normalization noted in `ref/tracker/verification/verified-patches/frontiers/08-gemini-hostile-review-repaired4.md`.
- **Other tree (`r44`):** **Same vulnerable code present** at `r44/qubes-core-qrexec/qrexec/policy/parser.py:802-805, 835-836, 874-875, 886-887`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r43:qubes-core-qrexec/qrexec/policy/parser.py:AllowResolution.execute`: checked `collect_targets_for_ask` (`parser.py:1914-1917`, which explicitly checks BOTH `source_name` and `source_uuid` to avoid this exact bug).
  - `qubesidx.py query --tree r43 "loopback request.source uuid target"`: checked `daemon/qrexec-daemon-common.c:qrexec_execute_vm` (`:109-228`) and `daemon/qrexec-daemon.c:connect_daemon_socket` (`:1052-1164`); no sibling loopback guard in C.
- **Confidence:** `low` — verified code defects, but self-loopback has no cross-boundary impact and raw-UUID `policy_source` only affects opt-in RemoteVM setups with a misbehaving relay.
