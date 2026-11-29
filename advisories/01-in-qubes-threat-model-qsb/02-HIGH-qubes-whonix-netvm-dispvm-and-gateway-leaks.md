# 02-HIGH: Qubes-Whonix Clearnet NetVM Misconfiguration, Clearnet DispVM Policy Leak, Update-Proxy Fallback & Gateway Inheritance Bug

- **Severity:** **HIGH** (IP + DNS deanonymization of anonymous Whonix-Workstation qubes)
- **Qubes Threat Model:** **IN OFFICIAL QSB THREAT MODEL** (Cross-qube anonymization boundary & qrexec policy enforcement)
- **Proof Level:** **PYTEST CONFIRMED** (pre-fix 4/4 failed -> post-fix 4/4 passed against real `qubes-core-admin`)
- **Component:** `QubesOS/qubes-core-admin-addon-whonix` (base `cc2b368`, 4.4.0; fixed on `fix/security-hardening`) + `Whonix/whonix-firewall` (`989ce72`)
- **Full Audit Report:** [audit/phase2/whonix-leaks.md](../../audit/phase2/whonix-leaks.md)
- **Verified Patch:** [patches/qubes-core-admin-addon-whonix.patch](../../patches/qubes-core-admin-addon-whonix.patch)

## Real-World Impact (Plain English)
1. **W1 (HIGH — Silent clearnet leak from `anon-whonix`):** Nothing in dom0 prevents setting a Whonix-Workstation's NetVM to `sys-firewall` / `sys-net` (or resetting it to the default NetVM), and inside the Workstation `whonix-workstation-firewall` allows all TCP and Qubes DNS (`10.139.1.1`). One misclick silently leaks all non-SOCKS TCP and DNS under the user's real ISP IP while the qube retains the `anon-vm` tag.
2. **W2 (MEDIUM — `sys-whonix` fail-open if `whonix-firewall` fails/masked):** `30_whonix-gw-firewall-fail-closed.conf` targets `networking.service` (unused on Qubes) and `enable-firewall` ignores lockdown failure (`|| true`); `qubes-network.service` still enables `ip_forward=1` under Qubes's `policy accept` masquerade table.
3. **W3 (MEDIUM — Opening URLs/files launches a clearnet DispVM):** `80-whonix.policy` uses bare `@dispvm` instead of `@dispvm:@tag:anon-vm`, so resetting `default_dispvm` lets `qubes.OpenURL` / `qubes.OpenInVM` open links in a clearnet DispVM exposing the user's real IP.
4. **W4 (MEDIUM — Whonix templates fall back to clearnet `sys-net` updates & miss `qubes.GetDate` deny):** `whonix-updatevm` and `anon-vm` tags are omitted on `domain-feature-set` paths until `qubesd` restarts.
5. **W5 (MEDIUM — Multi-gateway identity correlation):** `whonix-default-gw` calls `.features.get("whonix-gw")` instead of `.check_with_template("whonix-gw")`, silently ignoring custom/bridge gateways that inherit `whonix-gw` from their template and forcing new Workstations onto default `sys-whonix`.

## Immediate Defensive Workarounds (Usable Today Before Upstream RPMs Ship)
- **W1:** Audit all `anon-vm` NetVMs in dom0: `qvm-ls --tags anon-vm -O NAME,NETVM` and verify every NetVM is a `whonix-gw` qube or `None`.
- **W2:** In `whonix-gateway-18` template, add `/etc/systemd/system/qubes-network.service.d/30_whonix-firewall.conf` with `After=whonix-firewall.service`, `AssertPathExists=/run/whonix_firewall/first_run_current_boot.status`, `AssertPathExists=!/run/anon-firewall/failed.status`.
- **W3:** Create `/etc/qubes/policy.d/30-whonix-dispvm-hardening.policy` in dom0 restricting `qubes.OpenInVM`, `qubes.OpenURL`, and `qubes.StartApp` from `@tag:anon-vm` to `@dispvm:@tag:anon-vm ask default_target=@dispvm` (and `deny` any other target).
- **W4:** Verify `qvm-tags <whonix-template>` includes `whonix-updatevm` and `qvm-tags <anon-qube>` includes `anon-vm` after any manual `qvm-features` change.
- **W5:** When using a secondary/bridge Whonix gateway (`gw2`), explicitly set `qvm-features gw2 whonix-gw 1` on the gateway AppVM itself until this patch ships.

## Verified Patch (`qubes-core-admin-addon-whonix.patch`)
- Pre-fix: 4/4 unit tests FAILED against real `qubes-core-admin`.
- Post-fix: **4/4 PASSED** (W1 netvm/pre-start guard, W3 policy restriction, W4 feature-set tags, W5 inherited `whonix-gw` check).
