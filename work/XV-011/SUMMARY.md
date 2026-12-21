# XV-011 summary

All 20 leads raised across `XF44-0094`, `XF44-0095`, and `XF44-0097` through `XF44-0104` (`XF44-0100` raised 0 leads) have code-based verdicts in `VERIFY.md`: 0 `refuted`, 10 `code-note`, 3 `needs-lab`, 1 `confirmed-source`, and 6 `duplicate`. Variant searches (15 `xenidx.py similar` + 40 `xenidx.py query` runs, plus full-tree pattern scans) surfaced 3 additional `code-note` locations (`V-011-01`..`V-011-03` in `VARIANTS.md`). All 25 reproducibly sampled `clean` rows hold up (`25/25` agreement in `SPOTCHECK.tsv`), all ten `LEDGER.tsv` files pass `ledger_check.py`, all ten `LEDGER.times` logs are spread across their sessions, and `REDO.tsv` has only its header (`0` redos). Source review only: no tests were run, no fix or test code was written, and nothing was queued.

**Important model-family notice:** All ten reviewer lanes ran 100% on `ai-gateway/gemini/gemini-4-neon`. In this verification lane, `anthropic/claude-opus-5-5` / `ai-gateway-anthropic/claude-opus-5-5` (second model family) verified and drafted `X44-0094-01` (`needs-lab`), `X44-0094-02` (`code-note`), and `X44-0094-03` (`code-note`). After four consecutive Anthropic cyber-safeguard declines on turn retry, refusal fallbacks `ai-gateway/gemini/gemini-4-neon` (mechanical checks and source/disassembly reads) and `ai-gateway/gemini/gemini-4-carbon` (independent fresh-context verification reading only `## LEAD` headers) completed `X44-0095-01` through `X44-0104-02`, `VARIANTS.md`, `SPOTCHECK.tsv`, and the final files. Consequently, `X44-0094-01` (`needs-lab`) has full cross-family verification, whereas `X44-0097-03` (`needs-lab`), `X44-0099-01` (`needs-lab`), and `X44-0102-01` (`confirmed-source`, non-security hardening) were verified on the same model family (`gemini-4-carbon`) as the finders (`gemini-4-neon`) and still need cross-family confirmation if forwarded to lab runs, patches, or upstream reports.

## Verdict counts (20 leads)

| Verdict | Count | Leads |
|---|---:|---|
| `refuted` | 0 | — |
| `code-note` | 10 | `X44-0094-02`, `X44-0094-03`, `X44-0095-01`, `X44-0097-01`, `X44-0101-02`, `X44-0101-03`, `X44-0102-02`, `X44-0102-03`, `X44-0103-01`, `X44-0104-02` |
| `needs-lab` | 3 | `X44-0094-01`, `X44-0097-03`, `X44-0099-01` |
| `confirmed-source` | 1 | `X44-0102-01` (non-security pre-XSM foreign bucket allocation / lock / return-code oracle; tracker note only) |
| `duplicate` | 6 | `X44-0095-02` (`XV-002` `X44-0020-01` / `VARIANTS.md:50`), `X44-0097-02` (`XSA-540` / `d2cb35d1b1`), `X44-0098-01` (tracker `EXP-U67-02`), `X44-0099-02` (`XSA-540` / `d2cb35d1b1`; unreachable in `r43`/`r44` via `GNTTAB_MAX_VERSION == 1`), `X44-0101-01` (`XV-001B` `V-001B-04`), `X44-0104-01` (upstream `3a6cb6aae4` / `dev-qubes` `3a6cb6aae4`, `stable-4.22` `d3eddf948f`, missing from `r43`/`r44` patch queues) |

### Key `needs-lab` and packaging notes

- **`X44-0094-01` (`xen/arch/x86/pv/grant_table.c:100-122`, verified by Claude Opus 5.5):** `create_grant_pv_mapping()` overwrites an existing present L1 PTE and calls `put_page_from_l1e(ol1e, currd)` (`_PAGE_GNTTAB == 0` in release builds) without flushing the mapping domain's TLB. When two distinct PV domains (e.g., two cooperating PV64 stub domains) share a writable grant and the owner retypes the page once `PGT_writable_page` drops to 0, `_get_page_type()` flushes only the owner's `dirty_cpumask`. Sibling sites: `X44-0112-04` (`mod_l1_entry`, `demote_l1_table`) and `V-012-10` (`ptwr_emulated_update`).
- **`X44-0097-03` (`xen/common/grant_table.c:1446-1452,1695,1718`, verified on Gemini 4 Carbon):** `unmap_common()` calls `domain_crash(ld)` and returns without setting `op->status` when `rcu_lock_domain_by_id(dom)` is `NULL` (reachable after a PV domain implicitly overwrites a grant PTE and the granting domain exits and is reaped); `gnttab_unmap_grant_ref()` / `gnttab_unmap_and_replace()` then copy 2 uninitialized Xen stack bytes into `uop->status` (observable by a cooperating domain sharing the `uop` page).
- **`X44-0099-01` (`xen/common/grant_table.c:4302-4307`, verified on Gemini 4 Carbon):** `gnttab_acquire_resource()` (reachable by any PV64 stub domain on its HVM target via `XENMEM_acquire_resource` under dummy `XSM_DM_PRIV`) has no `lfence` on `gnttab_get_shared_frame_mfn()`'s `-EINVAL` error return or `if ( rc ) goto out;` and indexes `vaddrs[frame + i]` without `array_index_nospec()` (`xen-syms` `0xffff82d04022a0a2`), feeding the speculatively loaded 8-byte Xen-heap value into `virt_to_mfn()`'s `pdx_pfn_lookup[(va >> pdx_index_shift) & 0x3f]` load (`0xffff82d04022a0be`).
- **Missing upstream backport in Qubes `r43` and `r44` (`X44-0104-01`):** upstream commit `3a6cb6aae4` (`xen/evtchn: fix wrong usage of array_index_nospec()`, in `dev-qubes`, `stable-4.22` `d3eddf948f`, and `stable-4.19` `fc203d45b6`) is not yet in `r44` (`4.22.0-1`) or `r43` (`4.19.6-9`).

## Variants (`VARIANTS.md`)

- `V-011-01` (`xen/common/event_channel.c:1466`, `xen/common/grant_table.c:3464`): `code-note` — `do_event_channel_op(EVTCHNOP_reset)` and `gnttab_get_version()` return `-ESRCH` before `XSM_TARGET` checks.
- `V-011-02` (`xen/arch/x86/time.c:1765`): `code-note` — `__update_vcpu_system_time()` writes non-atomically to global `dummy_vcpu_info.time` for unregistered HVM/PVH vCPUs `>= 32`.
- `V-011-03` (`xen/common/event_fifo.c:565`): `code-note` — `setup_ports()` sets `evtchn->pending` and priority from guest `shared_info` without checking `evtchn_usable(evtchn)`.

## Clean-row sample, ledger gate, and `LEDGER.times`

Sampled reproducibly per lane with `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 011)` (`25/25` agreement):

| Lane | Rows | Clean | Sampled functions | Agree | `ledger_check.py` | `LEDGER.times` (rows / distinct ts / span) | `LEDGER.tsv` sha256 |
|---|---:|---:|---|---:|---|---|---|
| `XF44-0094` | 4 | 2 | `grant_to_pte_flags`, `steal_linear_address` | 2/2 | `OK X44-0094 rows=4` | 4 / 4 / 14.32 min (01:40:13Z-01:54:32Z) | `27ffb63c93acdbf2ddcd2ea46313a0024a9a89f80783480c9563fd3c383b1f26` |
| `XF44-0095` | 1 | 0 | *(none: 1 lead)* | 0/0 | `OK X44-0095 rows=1` | 1 / 1 / single-function chunk (01:58:41Z) | `577ea26584330750a5be1eb8fab2cfd863eff119064e9edea14f33a7f7a94c00` |
| `XF44-0097` | 15 | 11 | `gnttab_unmap_and_replace`, `gnttab_grow_table`, `gnttab_setup_table` | 3/3 | `OK X44-0097 rows=15` | 15 / 15 / 12.07 min (01:40:11Z-01:52:15Z) | `b153b3a8baeb8aa5cd02fe69de2a7ddeb923949da71fc4894658193532892733` |
| `XF44-0098` | 20 | 17 | `gnttab_swap_grant_ref`, `gnttab_copy_unlock_domains`, `gnttab_copy_buf` | 3/3 | `OK X44-0098 rows=20` | 20 / 20 / 11.83 min (01:41:37Z-01:53:27Z) | `2ab852228e2dd25e18c17e2deed7b84dcc30bb73b01f221d4865882bfd8d12ba` |
| `XF44-0099` | 13 | 5 | `gnttab_map_frame_begin`, `gnttab_resource_max_frames`, `gnttab_map_frame_end` | 3/3 | `OK X44-0099 rows=13` | 13 / 13 / 11.03 min (01:38:52Z-01:49:54Z) | `8b6b86d264a709253c388df1505e42495a133b0fb0e816bc3d8714c65ea4eaa1` |
| `XF44-0100` | 5 | 3 | `local_events_need_delivery`, `local_event_delivery_enable`, `arch_get_virq_type` | 3/3 | `OK X44-0100 rows=5` | 5 / 5 / 3.02 min (01:38:25Z-01:41:26Z) | `126167f8aaa99f03568f704d85703360efd6d6e3867e4ada0900decb4ab4337d` |
| `XF44-0101` | 7 | 2 | `evtchn_2l_clear_pending`, `evtchn_2l_init` | 2/2 | `OK X44-0101 rows=7` | 7 / 7 / 7.77 min (01:42:47Z-01:50:33Z) | `1d9e45967066c526b4a0dad3a2bc24af19b5acd067b5cbd6cf6d0d814ec5a31d` |
| `XF44-0102` | 41 | 36 | `evtchn_free`, `send_guest_pirq`, `get_free_port` | 3/3 | `OK X44-0102 rows=41` | 41 / 7 / 7.33 min (01:38:51Z-01:46:11Z, 7 batches of 3-10) | `665a389e36699bc172ecaf32abde5c3184ab9438ecb1c5473758d8cd2288071a` |
| `XF44-0103` | 12 | 7 | `evtchn_move_pirqs`, `alloc_unbound_xen_event_channel`, `notify_via_xen_event_channel` | 3/3 | `OK X44-0103 rows=12` | 12 / 12 / 8.90 min (01:46:18Z-01:55:12Z) | `b46d69585ff4c27a3ac41fe3d44fd5e341a1311f0b4be8a1cd6865b708ce8423` |
| `XF44-0104` | 33 | 28 | `map_control_block`, `evtchn_fifo_clear_pending`, `evtchn_fifo_is_busy` | 3/3 | `OK X44-0104 rows=33` | 33 / 33 / 14.78 min (01:47:00Z-02:01:47Z) | `f7030618b3ee43f91dae668a581ac8edf098f1707fb18bad4adf5fe2805d59ab` |

## Models used (from session transcripts)

- **Reviewer lanes (`XF44-0094`, `XF44-0095`, `XF44-0097`..`XF44-0104`):** `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`) on 100% of assistant messages across all ten transcripts (`45, 38, 70, 70, 94, 33, 69, 37, 53, 62` messages respectively; zero refusal fallbacks).
- **Setup, input verification, and verification + drafts of `X44-0094-01`, `X44-0094-02`, `X44-0094-03`:** `anthropic/claude-opus-5-5` (9 completed assistant messages, 12 connection/provider error stops) and `ai-gateway-anthropic/claude-opus-5-5` (48 completed assistant messages, 6 error/safeguard-refusal stops, thinking `max`). (Attempt 1 at `02:09-02:36Z` ended on provider errors without writing any verdicts.)
- **Mechanical checks (`ledger_check.py`, `LEDGER.times`, reproducible `shuf` sampling, `dev-qubes`/XSA/tracker lookups) and initial `X44-0095`..`X44-0099` source/disassembly reads:** `ai-gateway/gemini/gemini-4-neon` (refusal fallback #1, thinking `xhigh`, 32 completed assistant messages, 1 error stop).
- **Source verification + drafts of `X44-0095-01`..`X44-0104-02` (17 leads), `xenidx.py` variant runs + review (`VARIANTS.md`, local `Qwen/Qwen3-Embedding-0.6B` index), 25 clean-row spot checks (`SPOTCHECK.tsv`), `REDO.tsv`, and final deliverable assembly (`VERIFY.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-carbon` (retry-engine availability fallback from `gemini-4-neon`, 43+ completed assistant messages).
