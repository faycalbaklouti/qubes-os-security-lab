# XV-002 summary

Every lead raised across `XF44-0011` through `XF44-0020` (22 leads in all; `XF44-0012` and `XF44-0015` raised none) has a code-based verdict in `VERIFY.md`: 1 `refuted`, 7 `code-note`, 2 `needs-lab`, 0 `confirmed-source`, and 12 `duplicate`. All 24 sampled `clean` rows hold up (`24/24` agreement; `XF44-0011` has 0 clean rows, `XF44-0013` has 2, `XF44-0020` has 1, and the other seven lanes have 3 sampled rows each), all ten `LEDGER.tsv` files pass `ledger_check.py`, all ten `LEDGER.times` logs are spread across their sessions, and `REDO.tsv` has only its header (`0` redos).

## Verdicts across the 22 leads

| Verdict | Count | Leads |
|---|---:|---|
| `refuted` | 1 | `X44-0011-01` |
| `code-note` | 7 | `X44-0011-04`, `X44-0016-01`, `X44-0016-02`, `X44-0018-01`, `X44-0019-01`, `X44-0019-03`, `X44-0019-04` |
| `needs-lab` | 2 | `X44-0011-02`, `X44-0020-01` |
| `confirmed-source` | 0 | |
| `duplicate` | 12 | `X44-0011-03` (tracker advisory 85), `X44-0013-01` (XSA-552 / QSB-131, `EXP-U67-N01`), `X44-0013-02` (`EXP-U71-F01`), `X44-0013-03` (`EXP-U71-F02`), `X44-0014-01` (`EXP-U71-F01`), `X44-0014-02` (`EXP-U71-F02`), `X44-0014-03` (XSA-516, Qubes not affected), `X44-0014-04` (`EXP-U71-N02`), `X44-0017-01` (XSA-552 / QSB-131, `EXP-U67-N01`), `X44-0017-02` (`EXP-U19-02`), `X44-0018-02` (XSA-538 / QSB-130, `EXP-U68`), `X44-0019-02` (`EXP-U56-N04`) |

| Lane | Chunk | Leads | Breakdown |
|---|---|---:|---|
| `XF44-0011` | `X44-0011` | 4 | 1 `refuted`, 1 `needs-lab`, 1 `code-note`, 1 `duplicate` |
| `XF44-0012` | `X44-0012` | 0 | no leads raised |
| `XF44-0013` | `X44-0013` | 3 | 3 `duplicate` |
| `XF44-0014` | `X44-0014` | 4 | 4 `duplicate` |
| `XF44-0015` | `X44-0015` | 0 | no leads raised |
| `XF44-0016` | `X44-0016` | 2 | 2 `code-note` |
| `XF44-0017` | `X44-0017` | 2 | 2 `duplicate` |
| `XF44-0018` | `X44-0018` | 2 | 1 `code-note`, 1 `duplicate` |
| `XF44-0019` | `X44-0019` | 4 | 3 `code-note`, 1 `duplicate` |
| `XF44-0020` | `X44-0020` | 1 | 1 `needs-lab` |

## Items marked `needs-lab` and variants

- **`X44-0011-02` (`xen/arch/x86/physdev.c:126` -> `xen/arch/x86/irq.c:3020-3083`):** in `r43`, `r44`, and `dev-qubes` `119f9b8f47`, `allocate_and_map_msi_pirq()` calls `create_irq()` when `index == -1` (or `MAP_PIRQ_TYPE_MULTI_MSI`), and when the target `pirq` is already mapped to another IRQ, `map_domain_pirq()` (`irq.c:2209-2216`) returns `0` instead of an error, skipping `destroy_irq(irq)` and leaving the dynamic host IRQ and vector allocated until reboot. Upstream `xen.git` `staging` fixed this on 10 Dec 2026 in commit `3b5ad9efd286` (`x86/irq: Return -EEXIST from map_domain_pirq()`), which is not yet in `r43`, `r44`, or `dev-qubes`. Lab check needed: verify stub-domain reachability on a target HVM domain with an existing mapped PIRQ and confirm backporting `3b5ad9efd286` reclaims the IRQ.
- **`X44-0020-01` (`xen/common/sched/compat.c:29` -> `xen/arch/x86/include/asm/guest_pt.h:174`, `xen/arch/x86/mm/guest_walk.c:225`) and variant `V-002-01` (`xen/common/compat/memory.c:213`):** in `r43`, `r44`, `dev-qubes` `119f9b8f47`, and `staging` `4d908c5ec8`, 32-bit compat hypercalls from an HVM or PVH guest (`compat_poll`, `compat_memory_op`, and sibling HVM32 handlers) widen 32-bit handles and advance offsets in 64-bit arithmetic without wrapping at `4 GiB`, while `guest_l3_table_offset(a)` aliases 4-level `l3_table_offset(a)` (mask `511` instead of `GUEST_L3_PAGETABLE_ENTRIES - 1 == 3`). For a 32-bit PAE HVM/PVH vCPU (`CR0.PG=1`, `CR4.PAE=1`, `EFER.LMA=0`), `guest_walk_tables_3_levels()` indexes `((guest_l3e_t *)top_map)[guest_l3_table_offset(va)]` at index `4` (`compat_poll`, reading `mfn_to_virt(top_mfn) + 0x1000` when `(cr3 & 0xfe0) == 0xfe0`) and up to index `19` (`compat_memory_op` `XENMEM_exchange`, `V-002-01`). Two additional variant groups in `VARIANTS.md` (`V-002-02` in `hvm/emulate.c:910` reaching L3 index `511`, and `V-002-03` in `sched/core.c:1509`) duplicate `XF44-0066` (`X44-0066-01`, finished while `XV-002` was running) and `EXP-U19-02` (`XF44-0022` `X44-0022-01`), respectively.

## Clean-row sample, ledger gate, and `LEDGER.times`

Sampled reproducibly per lane with `shuf -n 3 --random-source=<(yes 002)` on `verdict == "clean"` rows:

| Lane | Total rows | Clean rows | Sampled functions | Agree | `ledger_check.py` | `LEDGER.times` (rows / distinct ts / span) | `LEDGER.tsv` sha256 |
|---|---:|---:|---|---:|---|---|---|
| `XF44-0011` | 5 | 0 | *(none: 4 lead, 1 unreachable)* | 0/0 | `OK X44-0011 rows=5` | 5 / 5 / 10.1 min | `c45d26f88c2c0a65a4bc916a159791647cdb43f8a203bdd68c17558e1f4f5ca0` |
| `XF44-0012` | 6 | 4 | `pv_ring3_init_hypercall_page`, `pv_do_multicall_call`, `pv_hypercall` | 3/3 | `OK X44-0012 rows=6` | 6 / 6 / 3.4 min | `a0976c99454a04d927ef845728041c09b7da0bb55101ab70b333208da371f09c` |
| `XF44-0013` | 6 | 2 | `runstate_area_populate`, `eretu_error_dom_crash` | 2/2 | `OK X44-0013 rows=6` | 6 / 6 / 13.8 min | `e986482a214bbeb60f923cea69bdec95af6989cc73c269a44fa35d2517906b76` |
| `XF44-0014` | 57 | 53 | `entry_GP`, `entry_AC`, `entry_CP` | 3/3 | `OK X44-0014 rows=57` | 57 / 6 / 15.6 min | `88802c257ad1847d9bf7ce72c4f65c2940934d76cf2c5eb63ea49ff0dce1d252` |
| `XF44-0015` | 5 | 3 | `compat_common_vcpu_op`, `xlat_multicall_entry`, `xlat_vcpu_runstate_info` | 3/3 | `OK X44-0015 rows=5` | 5 / 5 / 5.0 min | `b27c5773e2f7e8c2feb0354d47c81721614b69b743b1fd6933ec32a81c3e3271` |
| `XF44-0016` | 43 | 22 | `vcpu_end_shutdown_deferral`, `domain_changed_state`, `knownalive_domain_from_domid` | 3/3 | `OK X44-0016 rows=43` | 43 / 40 / 12.2 min | `d69dc0ecc93a51dfc21e1718abba2022d6036fb8e83866f4e6c94b471fa34353` |
| `XF44-0017` | 35 | 18 | `domain_destroy`, `_domain_pause`, `pirq_get_info` | 3/3 | `OK X44-0017 rows=35` | 35 / 6 / 12.5 min | `ec842a8bc795c476327421e6e5aef7a0f08f4bccf0e3b491032077acaa176ca3` |
| `XF44-0018` | 14 | 6 | `iocaps_double_lock`, `domctl_lock_acquire`, `is_stable_domctl` | 3/3 | `OK X44-0018 rows=14` | 14 / 11 / 28.5 min | `cdc8be31eff47c5d7ae9735342d4f8ad3096e22a06002b51873ecc7c10aefbc1` |
| `XF44-0019` | 19 | 4 | `do_xen_version`, `xenver_varbuf_op`, `trace_multicall_call` | 3/3 | `OK X44-0019 rows=19` | 19 / 19 / 29.3 min | `3c5a8ff4f3fabb850081117c8d9ad4e3309218f2284c81b3140a3fa364e74d29` |
| `XF44-0020` | 2 | 1 | `compat_set_timer_op` | 1/1 | `OK X44-0020 rows=2` | 2 / 2 / 0.9 min | `f0eef87ba078429e3cd7a4efefb6c43924c36a2b691399af7866dce34ac21cdc` |

Overall sample agreement: **24 / 24** (`100%`). `REDO.tsv` contains only its header line.

## Models used and cross-family independence record

From `/srv/lanes/XV-002/out.jsonl` (`message_end` events) and the ten reviewer transcripts (`/srv/lanes/XF44-0011..0020/out.jsonl`):

- **Reviewer lanes (`XF44-0011`..`XF44-0020`):** `ai-gateway/gemini/gemini-4-neon` on every assistant message across all ten lanes.
- **Lead verification (`X44-0011-01`..`X44-0019-04`, 21 of 22 leads, plus initial trace of `X44-0020-01`):** `anthropic/claude-opus-5-5` (57 assistant messages; stopped on message 57 with an Anthropic cyber-safeguards refusal).
- **Completion of `X44-0020-01`, `xenidx.py` variant searches (17 `similar` + 42 `query`), `ledger_check.py` / `LEDGER.times` checks, and reading all 24 sampled clean functions:** `ai-gateway/gemini/gemini-4-neon` (refusal fallback #1, 58 assistant messages; stopped with a gateway `content_filter` finish reason).
- **Final audit and deliverable assembly (`VERIFY.md`, `VARIANTS.md`, `SPOTCHECK.tsv`, `REDO.tsv`, `NOTES.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-carbon` (refusal fallback #2).
- **Cross-family note for the orchestrator:** 21 of 22 leads (including `needs-lab` `X44-0011-02`) were verified by a second model family (`anthropic/claude-opus-5-5`). Because refusal fallback moved the remainder of the session onto Gemini (`gemini-4-neon` and `gemini-4-carbon`), the final verification of `X44-0020-01` (`needs-lab`), `VARIANTS.md`, and the 24-row `SPOTCHECK.tsv` ran on the same model family as the reviewers.
