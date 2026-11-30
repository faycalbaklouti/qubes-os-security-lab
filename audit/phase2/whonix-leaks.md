> **Archived first-pass audit notes.** Written before the hostile reviews. Some claims and severity labels below were later lowered or refuted. Reviewed version: [Whonix safety rails](../../advisories/02-outside-threat-model-worth-fixing/15-LOW-whonix-wrong-netvm-safety-rails.md).

# Phase 2 - Qubes-Whonix / sys-whonix / Tor ProxyVM leak review

Paths are relative to `/srv/qubes-lab/repos/`. HEADs: addon-whonix cc2b368, app-linux-tor c1a9dc8, whonix-firewall 989ce72, core-agent-linux 1dc2f83, core-admin 525f223, core-qrexec 662cbf0.

Method: static source review only; nothing was run and no repo was edited. `qubes-whonix` and the Whonix torrc package are not on the host; claims that depend on them are marked Conditional, all others are confirmed in source.

Baseline: once loaded, the sys-whonix ruleset holds (default-drop input/output, reject-all forward at `whonix-gateway-firewall:295`, atomic reload). No default-configuration clearnet leak and nothing CRITICAL was found. The findings are fail-open paths around it.

| ID | Sev | Class |
|---|---|---|
| W1 | HIGH | NetVM misconfiguration: IP + DNS leak |
| W2 | MEDIUM | Gateway firewall fail-open (Conditional) |
| W3 | MEDIUM | qrexec policy: clearnet DispVM |
| W4 | MEDIUM | Updates proxy, clock metadata |
| W5 | MEDIUM | Gateway selection: identity correlation |
| W6 | LOW | qvm-firewall expectation |
| W7 | LOW | Legacy TorVM start-up leak |

## W1 - HIGH - No layer enforces that an anon-vm's NetVM is a Whonix-Gateway

Where:
- `qubes-core-admin-addon-whonix/qubeswhonix/__init__.py:218,236`: `set_ws_netvm` runs only on `domain-add` and `domain-feature-set:whonix-ws`; the extension has no `netvm` handler.
- `qubes-core-admin/qubes/vm/mix/net.py:597-599` checks running state only:
  ```python
  @qubes.events.handler("property-pre-set:netvm")
  def on_property_pre_set_netvm(self, event, name, newvalue, oldvalue=None):
      """Run sanity checks before setting a new NetVM"""
  ```
- `whonix-firewall/usr/bin/whonix-workstation-firewall:161,424`:
  ```bash
  ${nftables_cmd} add rule inet filter output ip daddr "${qubes_primary_dns}" udp dport 53 counter accept
  ${nftables_cmd} add rule inet filter output counter accept
  ```

Mechanism: Qube Settings, `qvm-prefs anon-whonix netvm sys-firewall`, a reset to the default NetVM, or any Admin API client can attach a Whonix-Workstation to a clearnet NetVM. dom0 accepts it and the qube keeps tag `anon-vm`. In the qube, `full` mode accepts all TCP and Qubes DNS, so nothing fails closed.

Impact: one wrong dropdown choice silently turns an anonymous qube into a clearnet one. All non-SOCKS TCP and all DNS leave with the real IP, and existing pseudonymous state (accounts, cookies) becomes linked to the home address. SOCKS-only apps such as Tor Browser just break, so the leak is easy to miss.

Options: (A) dom0 guard in the addon; (B) in-VM next-hop check. B cannot authenticate the gateway and runs in the domain assumed compromised. Recommended: A.

Fix (A):
  ```python
  @qubes.ext.handler("property-pre-set:netvm", "domain-pre-start")
  def on_ws_netvm_check(self, vm, event, newvalue=None, **kwargs):
      netvm = newvalue if event.startswith("property") else getattr(vm, "netvm", None)
      if (netvm is not None
              and not isinstance(vm, qubes.vm.templatevm.TemplateVM)
              and vm.features.check_with_template("whonix-ws", None)
              and not netvm.features.check_with_template("whonix-gw", None)
              and not vm.features.get("whonix-allow-clearnet-netvm", None)):
          raise qubes.exc.QubesValueError("anon-vm NetVM must be a Whonix-Gateway")
  ```
Core re-fires `property-pre-set:netvm` on reset (`net.py:564-580`); the pre-start check covers disposables and existing bad state.

Verify: unit test on the repo's `test-packages` stubs: the handler raises for a non-gateway NetVM, passes for `None` and a gateway. Lab: `qvm-prefs anon-whonix netvm sys-firewall` and `qvm-prefs --default anon-whonix netvm` exit non-zero.

## W2 - MEDIUM - sys-whonix fail-closed is best-effort; Qubes enables routing regardless

Conditional: assumes `qubes-whonix` does not override `qubes-network.service`.

Where:
- `whonix-firewall/usr/lib/systemd/system/networking.service.d/30_whonix-gw-firewall-fail-closed.conf:12,13,18`:
  ```
  ## TODO: does not cover Qubes-Whonix since Qubes does not use networking.service.
  ## TODO: disabled, broken. Breaks networking on package upgrades.
  #Requires=whonix-firewall.service
  ```
- `whonix-firewall/usr/libexec/whonix-firewall/enable-firewall:73`: `firewall_lockdown || true`
- `qubes-core-agent-linux/vm-systemd/network-proxy-setup.sh:19`: `echo "1" > /proc/sys/net/ipv4/ip_forward`
- `qubes-core-agent-linux/network/qubes-ipv4.nft:7,23`: `masquerade` and `type filter hook forward priority filter; policy accept;`

Mechanism: no unit requires `whonix-firewall.service`. If it is masked, missing, or `nft` is unusable (lockdown then fails too, error discarded), boot continues: `qubes-network.service` enables forwarding and the stock Qubes table forwards and masquerades vif traffic. The AppArmor profiles for loader and lockdown are still `complain` (`etc/apparmor.d/whonix-firewall:9,17`); enforcing them later turns any profile gap into this state.

Impact: sys-whonix becomes a plain NAT router. Every attached Workstation's transparent TCP and DNS exit in clearnet under the real IP while the qubes still appear Tor-attached. The package advertises a "fail closed mechanism" (`debian/control:29`).

Fix: gate Qubes routing on the firewall's success marker (`firewall-common:241-250`). Ship `qubes-network.service.d/30_whonix-firewall.conf`:
  ```ini
  [Unit]
  After=whonix-firewall.service
  AssertPathExists=/run/whonix_firewall/first_run_current_boot.status
  AssertPathExists=!/run/anon-firewall/failed.status
  ```
No `Requires=`, so firewall restarts do not propagate. The alternative, a static forward-drop table from a separate unit, still needs working `nft`.

Verify: gateway clone: `systemctl mask whonix-firewall`, reboot; expect `ip_forward` = 0 and `systemctl is-failed qubes-network` = failed. If `ip_forward` is already 0 before the fix, W2 drops to LOW.

## W3 - MEDIUM - Policy lets anon-vms open URLs and files in a non-Whonix DispVM

Where:
- `qubes-core-admin-addon-whonix/qubes-rpc-policy/80-whonix.policy:33-35` (same at :40, :45):
  ```
  # Whonix-Workstation to open files, URLs, or applications in VMs other than
  # Whonix-Workstation VMs (typically DispVMs).
  qubes.OpenInVM        *        @tag:anon-vm      @dispvm           ask    default_target=@dispvm
  ```
- `qubes-core-qrexec/qrexec/policy/parser.py:622`: `template = _system_info[source].get("default_dispvm", None)`

Mechanism: `@dispvm` resolves to the caller's `default_dispvm`, whatever it is. The addon sets a Whonix DVM once (`__init__.py:219,237`) and guards no later change or reset to the global default, usually a clearnet DVM. The rule then preselects that DispVM.

Impact: a link or document opened from an anonymous qube, or requested by a compromised one, is fetched by a clearnet DispVM. An attacker-chosen URL plus the real IP deanonymizes the session, the case the comment says is prevented. Needs a non-Whonix `default_dispvm` and one confirmation click.

Fix: use target `@dispvm:@tag:anon-vm` in the three rules. `DispVMTag.match` resolves bare `@dispvm` through the source and checks the tag (`parser.py:686-699`); other DVMs fall through to the final `deny`.

Verify: parser unit test: `qubes.OpenURL` from an `anon-vm` with an untagged `default_dispvm` gives `AccessDenied`; with a tagged Whonix DVM it gives ask.

## W4 - MEDIUM - Whonix template updates can fall back to the clearnet proxy; tags applied on some paths only

Where:
- `qubes-core-admin-addon-whonix/qubeswhonix/__init__.py:263-265`, the only place the tag is added (inside `features-request`):
  ```python
  if "whonix-gw" in untrusted_features:
      vm.features["whonix-gw"] = True
      vm.tags.add("whonix-updatevm")
  ```
  `apply_tags_and_features` (:178-201) never adds it, and the `domain-feature-set` handlers (:221-254) do not call that function.
- `qubes-core-admin/qubes-rpc-policy/90-default.policy:74,78`:
  ```
  qubes.UpdatesProxy      *   @tag:whonix-updatevm    @default    allow target=sys-whonix
  qubes.UpdatesProxy      *   @type:TemplateVM        @default    allow target=sys-net
  ```
- `whonix-firewall/usr/bin/whonix-workstation-firewall:266` (used in TemplateVMs too, `usr/bin/whonix_firewall:23-24`): `## TODO: block Qubes UpdatesProxy in timesync-fail-closed firewall_mode`

Mechanism: a Whonix template whose feature was set with `qvm-features`, or whose `qubes.PostInstall` request never ran, lacks `whonix-updatevm`, so policy sends its updates to sys-net. In the template nothing blocks `127.0.0.1:8082` (Conditional: `qubes-whonix` may check elsewhere). A qube that gains `whonix-ws` by feature-set likewise lacks `anon-vm` and `gui-events-max-delay` until qubesd restarts, so the `qubes.GetDate` deny for `@tag:anon-vm` (`90-default.policy:34`) does not apply.

Impact: clearnet template upgrades show the ISP and mirrors the real IP fetching Whonix and Tor packages. The tag gap gives a Workstation the exact dom0 clock (a skew fingerprint linking anonymous and clearnet activity) and unbuffered input timing.

Fix: `apply_tags_and_features` adds `whonix-updatevm` for TemplateVMs with either feature and is called from both feature-set handlers. Firewall, before the `lo` accept (:270): in a TemplateVM without `/run/updatesproxycheck/whonix-secure-proxy` (still watched by `firewall-restarter:46`), accept `skuid ${UPDATESPROXYCHECK_USER}` (`firewall-common:57`, unused today) and reject other `oifname "lo" tcp dport 8082`.

Verify: stub test: setting `whonix-ws` on a TemplateVM adds `whonix-updatevm`, on an AppVM adds `anon-vm`. A `tests/test_firewall_dry_run.sh` golden for a template without the marker has the 8082 reject before the `lo` accept.

## W5 - MEDIUM - `whonix-default-gw` is ignored for gateways that inherit `whonix-gw`

Where: `qubes-core-admin-addon-whonix/qubeswhonix/__init__.py` (same pattern at :88):
- `:44` `elif curr_netvm and curr_netvm.features.check_with_template(`
- `:55` `and app.domains[feature].features.get("whonix-gw", None)`
- `:62` `netvm = "sys-whonix"`

Mechanism: `whonix-gw` is only ever set on TemplateVMs (:261-264); gateway AppVMs inherit it. `.features.get()` reads the qube's own features, so a configured `whonix-default-gw=<second gateway>` fails validation and the hardcoded name is used, itself not checked to be a gateway.

Impact: users who run a second gateway to separate identities or to hide Tor use (bridges) get new Workstations attached to the default `sys-whonix`. Identities then share guards and Tor state, and direct Tor connections become visible to the ISP.

Fix: use `check_with_template` at :55 and :88; validate the `sys-whonix` fallback the same way, else set `None`.

Verify: stub test: gateway AppVM whose template has `whonix-gw`, Workstation template with `whonix-default-gw=gw2`; a new qube must get `netvm == gw2` (today: `sys-whonix`).

## W6 - LOW - qvm-firewall rules on anon-vms are silently not enforced by sys-whonix

Where:
- `whonix-firewall/usr/libexec/whonix-firewall/firewall-common:588`:
  ```bash
  ${nftables_cmd} add rule inet nat prerouting iifname "${int_if_item}" tcp flags "&" "(fin|syn|rst|ack)" == syn counter redirect to :"${TRANS_PORT_WORKSTATION}"
  ```
- `qubes-core-agent-linux/qubesagent/firewall.py:659`: `type filter hook forward priority 0;`

Mechanism: Workstation flows are redirected to local Tor ports and arrive via `input`. Per-qube Qubes rules live only in `forward`. dom0 still publishes them to the gateway (`qubes-core-admin/qubes/vm/mix/net.py:763`), and `qubes-firewall` is default-enabled for ProxyVMs (`vm-systemd/qubes-sysinit.sh:10`).

Impact: "limit outgoing connections" or drop-all on an anonymous qube does nothing; a compromised app still reaches any destination over Tor. No IP leak; probably a known limit, but nothing warns the user.

Fix: mask `qubes-firewall.service` on the gateway so it reports `qubes-firewall=0`; in the addon, warn on `firewall-changed` when the qube's NetVM has `whonix-gw`.

Verify: lab: the gateway template reports `qubes-firewall` = 0 after `qubes.PostInstall`; `qvm-firewall anon-whonix add drop` logs the warning.

## W7 - LOW - Legacy qubes-tor ProxyVM starts fail-open (unmaintained)

Where (`qubes-app-linux-tor/`):
- `qubes-tor.service:4`: `After=network.target qubes-mount-home.service`
- `start_tor_proxy.sh:173-174`:
  ```bash
  # if we get here tor is running
  setup_firewall
  ```
- `99-qubes-tor-hook.rules:1`: `RUN+="/bin/systemctl --no-block qubes-tor.service"` (no verb, so a no-op)

Mechanism: `qubes-network.service` (`Before=network.target`) has already set `ip_forward=1` under the forward-accept, masquerading Qubes table, and `README.md:48` tells users to disable `qubes-firewall`. DROP and DNAT rules are installed only as the script's last statement, after the Tor config check and daemon start.

Impact: a client attached while the TorVM starts sends its first connections and DNS in clearnet with the real IP.

Fix: retire the package, or order it `Before=network-pre.target`, call `setup_firewall` first, and add the `restart` verb.

Verify: lab TorVM with `/usr/bin/tor` replaced by `sleep 60`: `ip_forward` reads 1 during start today and must read 0 after the fix.

## Lower-priority notes
- Clock: `firewall_mode="full"` is the default (`firewall-common:68`), so Tor traffic flows before sdwdate succeeds; `timesync-fail-closed` is opt-in.
- Stream correlation: gateway update-proxy traffic shares one TransPort (`firewall-common:629`), so an exit can link a user's template set.
- `80-whonix.policy:20,24` match by tag only: any `anon-vm` and `anon-gateway` can call each other across separated identities.
- `whonix-firewall.service:48` orders `After=qubes-sysinit.target`; core-agent ships only `qubes-sysinit.service`.
- `firewall-common:452`: the `EXTERNAL_UDP_OPEN_PORTS` rule has no `iifname`, so opt-in UDP ports also open toward Workstations.
- No golden ruleset covers the Qubes path (`INT_IF="vif*"`, `whonix-gateway-firewall:95`); add one before changing gateway rules.
