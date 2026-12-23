# Audit Summary — Chunk Q44-G-0141

- **Chunk:** `Q44-G-0141` (`r44`, class `G`)
- **File reviewed:** `qubes-core-admin/qubes/vm/mix/net.py:1-780` (compared against `r43`: `1-788`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger verification:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0141 LEDGER.tsv` -> `OK Q44-G-0141 rows=50` (exit 0)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 50
- **clean:** 40
- **lead:** 10
- **unreachable:** 0
- **not-built:** 0

Functions marked `lead` in `LEDGER.tsv` (10):
- `NetVMMixin.on_domain_started_net` (328-353)
- `NetVMMixin.apply_deferred_netvm` (355-395)
- `NetVMMixin.on_domain_unpaused_net` (397-405)
- `NetVMMixin.reload_firewall_for_vm` (502-521)
- `NetVMMixin.set_mapped_ip_info_for_vm` (523-542)
- `NetVMMixin.reload_connected_ips` (544-561)
- `NetVMMixin.on_property_set_netvm` (630-652)
- `NetVMMixin.on_feature_pre_set_net_fake_ip` (686-692)
- `NetVMMixin.on_feature_pre_set_net_fake_gw` (694-700)
- `NetVMMixin.on_feature_pre_set_net_fake_nm` (702-711)

## Consolidated Security Leads (`FINDINGS.md`, 5 total)

### High confidence (4)
1. **Q44-G-0141-01** (`qubes-core-admin/qubes/vm/mix/net.py:349`, `355-395`) — Uncaught `subprocess.CalledProcessError` / `asyncio.TimeoutError` from guest-controlled `qubes.WaitForNetworkUplink` in `apply_deferred_netvm()` escapes `on_domain_started_net()` and causes `QubesVM.start()` (`qubesvm.py:1735`) to kill the starting NetVM and abort attachment of remaining connected qubes. (**New**; affects `r44` and `r43`.)
2. **Q44-G-0141-02** (`qubes-core-admin/qubes/vm/mix/net.py:686`, `694`, `702`, `523-542`, `544-561`) — Dead `net.fake-ip` / `net.fake-gateway` / `net.fake-netmask` validation handlers (`feature-pre-set:*` instead of `domain-feature-pre-set:*`, plus wrong kwargs) allow arbitrary printable ASCII strings (e.g., from `@tag:backup-restore-mgmt` under default `85-admin-backup-restore.policy` or scoped Admin API, even on a halted VM) into `sys-firewall` `/connected-ips` and `/mapped-ip`, causing persistent `qubes-firewall` crash-loops / empty IPv4+IPv6 anti-spoofing chains or nftables rule injection in `table ip qubes-firewall` and `vif-qubes-nat.sh`. (**Partially known / previously misclassified in `ADV:02` as non-security**; unfixed in `r44` and `r43`.)
3. **Q44-G-0141-03** (`qubes-core-admin/qubes/vm/mix/net.py:544-561`) — `reload_connected_ips()` publishes `vm.visible_ip` instead of real `vm.ip` into `sys-firewall` `/connected-ips`, omitting real `vm.ip` from `qubes-firewall` anti-spoofing/anti-leak sets when `net.fake-ip` is set AND letting even a valid IPv4 `net.fake-ip` on a halted VM blackhole arbitrary external/LAN/gateway/DNS IPs for all qubes behind `sys-firewall`. (**New**; affects `r44` and `r43`.)
4. **Q44-G-0141-04** (`qubes-core-admin/qubes/vm/mix/net.py:650`, `502-521`, `309-326`) — Stale `/qubes-firewall/<ip>` rules remain in the departed NetVM on stop/disconnect, and `on_property_set_netvm()` invokes `attach_network()` before `net-domain-connect` (`reload_firewall_for_vm`). (**Known** in `ADV:78` / `QubesOS/qubes-issues#6733` / open PR `QubesOS/qubes-core-admin#1042`, unfixed in `r44`/`r43`, with the `attach_network()`-before-`net-domain-connect` ordering still present in `#1042`.)

### Medium confidence (1)
5. **Q44-G-0141-05** (`qubes-core-admin/qubes/vm/mix/net.py:397-405`, `614-619`) — When a paused VM's `netvm` is removed (`None`) or switched (`sys-whonix`), deferred vif detachment runs in `on_domain_unpaused_net` only after `QubesVM.unpause()` (`qubesvm.py:2245`) resumes the guest's vCPUs on the still-attached old vif and unblocked old NetVM. (**New**; affects `r44` and `r43`.)

### Low confidence (0)
- None.

## Non-Security Functional Defects Noted
- `net.py:441`: `self.netvm.start()` called without `await` inside synchronous `attach_network()`.
- `net.py:638-639`: early return on `newvalue is None` in `on_property_set_netvm()` skips `self.update_qdb_netvm_entries()`, leaving stale `/qubes-ip` etc. in guest QubesDB.
- `net.py:673`: decorator typo `"property-reset:ipv6"` instead of `"property-reset:ip6"` on `on_property_set_ip6`.
- `net.py:713,724`: dead notification handlers `"feature-set:net.fake-ip"` and `"feature-set:ipv6"` (missing `"domain-"` prefix and mismatched kwargs).
