# Audit Summary: Q43-D-0088

- **Chunk**: `Q43-D-0088` (`qubes-core-admin/qubes/vm/mix/net.py:1-788`, tree `r43`, class `R43D`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)

## Function Verdict Counts (`LEDGER.tsv`)

| Category | Count |
|---|---:|
| Total functions | 51 |
| `clean` | 41 |
| `lead` (functions marked `lead`) | 8 |
| `unreachable` | 2 |
| `not-built` | 0 |

The 8 `lead`-marked functions map to **5 security leads** in `FINDINGS.md` (3 new, 1 expanded/upgraded partial duplicate with new cross-qube impact, and 1 known duplicate):
- `NetVMMixin.on_domain_unpaused_net` -> `LEAD Q43-D-0088-01`
- `NetVMMixin.on_domain_started_net`, `NetVMMixin.apply_deferred_netvm` -> `LEAD Q43-D-0088-02`
- `NetVMMixin.on_feature_pre_set_net_fake_ip`, `NetVMMixin.on_feature_pre_set_net_fake_gw`, `NetVMMixin.on_feature_pre_set_net_fake_nm` -> `LEAD Q43-D-0088-03`
- `NetVMMixin.reload_connected_ips` -> `LEAD Q43-D-0088-04`
- `NetVMMixin.on_property_set_netvm` -> `LEAD Q43-D-0088-05`

The 2 `unreachable` functions (`NetVMMixin.on_feature_set_net_fake_ip` at lines 717-726 and `NetVMMixin.on_feature_set_ipv6` at lines 728-737) are dead event handlers registered on nonexistent `"feature-set:*"` events instead of `"domain-feature-set:*"`.

## Leads Grouped by Confidence

### High confidence (5)
1. **`LEAD Q43-D-0088-01`** (`net.py:407`, **NEW**, also in `r44`): Compromised guest stops `qrexec-agent` so `is_fully_usable()` becomes `False`, causing `on_domain_unpaused_net` to skip `apply_deferred_netvm()` permanently on unpause; the guest retains its old NetVM interface and network access even after the user paused it and set `netvm=None` or `sys-whonix`. Also has a post-resume leak window and a sibling `is_fully_usable()` gate in `DispVM.on_domain_unpaused`.
2. **`LEAD Q43-D-0088-02`** (`net.py:353,394`, **NEW**, also in `r44`): `apply_deferred_netvm()` calls `run_service_for_stdio("qubes.WaitForNetworkUplink", user="root")` inside an untrusted guest with default `PIPE` stdout/stderr and without catching `asyncio.TimeoutError` or `subprocess.CalledProcessError` (nor does `on_domain_started_net` catch them). A guest exiting non-zero or sleeping >10s aborts sibling network attachments and triggers `QubesVM.start()`'s exception handler to **kill the restarting NetVM**; streaming stdout/stderr can OOM dom0 `qubesd` and timeout leaks the `qrexec-client` subprocess.
3. **`LEAD Q43-D-0088-03`** (`net.py:690`, **PARTIAL DUPLICATE of ADV:02 with NEW cross-qube impact**, also in `r44`): Dead `feature-pre-set:net.fake-*` validators let any `admin.vm.feature.Set` caller (including paranoid backup restore via default `85-admin-backup-restore.policy:15`) store arbitrary printable ASCII in `net.fake-ip`/`-gateway`/`-netmask`. Contrary to `ADV:02`'s single-VM scoping, `reload_connected_ips` pushes `net.fake-ip` (even for halted VMs) into `sys-firewall`'s `/connected-ips`, where `qubesagent/firewall.py` interpolates it unescaped into `nft`, crashing `qubes-firewall` or injecting arbitrary nftables rules affecting **all** downstream qubes (plus `vif-qubes-nat.sh` nft injection and HVM stubdom `cmdline` injection).
4. **`LEAD Q43-D-0088-04`** (`net.py:554`, **NEW**, also in `r44`): `reload_connected_ips()` publishes `vm.visible_ip` instead of `vm.ip` to `/connected-ips`, even though `vif-qubes-nat.sh` translates `visible_ip` <-> `vm.ip` inside a private netns before packets reach the NetVM root namespace. This omits `vm.ip` from `qubes-firewall`'s QSB-056 `prerouting`/`postrouting` drop sets and lets even a valid IPv4 in `net.fake-ip` blackhole arbitrary LAN/public IPs for every qube sharing that NetVM.
5. **`LEAD Q43-D-0088-05`** (`net.py:654`, **KNOWN DUPLICATE of ADV:78 / QubesOS/qubes-core-admin#1042**, also in `r44`): `on_property_set_netvm()` calls `attach_network()` before `net-domain-connect` reloads firewall rules and leaves stale `/qubes-firewall/<ip>/` entries on the old NetVM.

### Medium confidence (0)
- None.

### Low confidence (0)
- None.
