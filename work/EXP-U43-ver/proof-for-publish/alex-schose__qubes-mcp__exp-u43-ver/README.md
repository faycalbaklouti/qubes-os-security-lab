# Verification Proof: `alex-schose/qubes-mcp` v1.2.0 (`9bf3b7d`) on Qubes OS 4.3.2

- **Upstream target:** `https://github.com/alex-schose/qubes-mcp` tag `v1.2.0` (`9bf3b7df5118df678fe6c02333120580f17542f5`, current `main` on 2026-12-14).
- **Environment:** Bare-metal Qubes OS 4.3.2 (`Xen 4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41.x86_64`, `ksm_run=0`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`, `qubes-desktop-linux-common-4.3.1-1.fc41.noarch`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`, `qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch`, `qubes-notification-daemon-1.1.2-1.fc41.x86_64`).
- **Role-name mapping for shared-host excerpts:** Per-run throwaway qubes created during testing (including random anonymous project labels) are mapped consistently in public traces to `mcp-hub`, `vault-test`, `gw-api`, `gw-tor`, `tor-upstream`, `clearnet-upstream`, `sys-whonix-test`, `tpl-ai`, `tpl-hidden`, `tpl-unused`, `ai-anonvis-lead`, and `ai-anonhid-lead`.

## Summary of Live 3-Arm Results

| Item | Classification | Before (`9bf3b7d`) | After Fix | Reverted (`9bf3b7d`) |
|---|---|---|---|---|
| 1. Lead clone keeps `netvm` outside A8 & escapes anonymity gate | `[sec:mid]` | Normal lead clone on `gw-api` accepts `firewall.Set action=accept` (`rc=0`); visible anon lead clone loses `qmcp-anon` and survives `qmcp gate` | Normal lead clone born offline (`netvm=''`); anon lead clone refused (`rc=1`); `qmcp check: GREEN` | Reproduces again |
| 2. Unsanitized `menu-items` overwrites dom0 PNGs (`qvm-appmenus`) | `[sec:low]` | Hub overwrote `/home/user/victim.png` (`green -> red`); lead overwrote outside qube's `vault-icon.png` via `../../` traversal | Both hub and lead refused (`rc=1`); PNGs unchanged; valid `org.xfce.terminal.desktop` succeeds (`rc=0`) | Overwrites both PNGs again |
| 3. `qubes.GetDate` + `qubes.Notifications` zero-dialog existence oracles | `[sec:low]` | Lead `GetDate`: `missing` `rc=0` vs hub/guarded/hidden `rc=126`; Hub `GetDate`: `missing` `rc=0` vs `vault-test`/templates/hidden `rc=126`; `Notifications` (hub/lead/Whonix): `missing` `rc=0` (4-byte handshake, 0 popups) vs all existing qubes `rc=126` | Complete 5-line policy fix: `rc=0` uniformly across missing/outside/hub/guarded/hidden for both `GetDate` and `Notifications`; Whonix `GetDate` stays `rc=126`; `qmcp check: GREEN` | All three oracles return |
| 4. Whonix `80-whonix.policy` 5 services from AI qubes | `[bug:low]` (tracker-only) | Offline AI Whonix qube reached out-of-scope Whonix gateway (`rc=0`) with no dialog | Denied (`rc=126`, `notify=no`) | Reaches gateway again (`rc=0`) |
| 5. `fleet.outside_dependants()` omits `qmcp-hubblind` | `[bug:low]` (tracker-only) | `proposal show` `plan=None`; `proposal accept` `rc=0` stripped `qmcp-guarded` from hidden-project template | `proposal show` refuses; `proposal accept` `rc=1` keeps `qmcp-guarded`; unused template still accepts (`rc=0`) | Strips `qmcp-guarded` again |

## Must-Keep-Working Regressions (Verified Live After Patch)

All 9 checks passed in `traces/03-after-initial-patch.txt` and `qmcp check: GREEN` (all 62 precedence claims) passed in `traces/04-after-complete-oracle-fix.txt`:
1. `qmcp check` returns `GREEN` (`rc=0`, all 62 precedence claims pass).
2. `qmcp.ListAIManagedQubes` returns `ok=true` (`count=10`).
3. `qmcp.SpawnAIManagedQube` normal worker succeeds (`rc=0`).
4. `qmcp.SpawnAIManagedQube` v1.2.0 project proxy (`provides_network=true`) succeeds (`rc=0`).
5. `qmcp.RunInAIManaged` (`id -u`) returns `rc=0, stdout="0
"`.
6. `admin.vm.firewall.Set` on a managed worker succeeds (`rc=0`).
7. Valid `menu-items` (`org.xfce.terminal.desktop`) succeeds (`rc=0`).
8. Normal `qubes.GetDate` to `@default` succeeds (`rc=0`) while Whonix `qubes.GetDate` stays denied (`rc=126`).
9. `qube-manage` proposal on an unused guarded template succeeds (`rc=0`).

## Untested Scope

- Finding 4 (Whonix policy) was tested live against `80-whonix.policy` with a throwaway gateway VM carrying `anon-gateway` and `sdwdate-gui-server`; `sdwdate-gui-server`'s IPC handling and removal of `whonix.NewStatus` were verified against `sdwdate-gui` source and a live Qubes 4.3.2 `sys-whonix` (`whonix-gateway-18`).
- Full host cleanup verified after `deploy/uninstall.sh --purge` (`traces/06-cleanup-verify.txt`: zero test VMs left, `/etc/qubes/policy.d` and `/etc/qubes-rpc` restored, `rpm -V` unchanged, zero suspended dm devices, zero `qmcp*` systemd units).
