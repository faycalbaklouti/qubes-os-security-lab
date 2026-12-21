# XV-015: verification summary (`XF44-0135` to `XF44-0145`)

Second-pass source review of all 30 leads from reviewer lanes `XF44-0135`, `XF44-0136`, `XF44-0137`, `XF44-0138`, `XF44-0139`, `XF44-0141`, `XF44-0142`, `XF44-0143`, `XF44-0144`, and `XF44-0145` against `r44` (Xen 4.22.0 + 64 Qubes `main` patches), `r43` (Xen 4.19.6 + 84 Qubes `release4.3` patches), `dev-qubes` (`/srv/qubes-lab/repos/xen` `119f9b8f47`), upstream Xen `staging`/`stable-4.22`/`stable-4.19`, `xsa-history.tsv`, `/srv/qubes-lab/tracker`, `JUDGE-QUEUE`, and earlier `XV-*` verifier lanes.

## Verdict counts (30 leads)

| Verdict | Count | Leads |
|---|---:|---|
| `needs-lab` | 9 | `X44-0137-01`, `X44-0142-01`, `X44-0142-02`, `X44-0144-01`, `X44-0144-04`, `X44-0144-06`, `X44-0145-01`, `X44-0145-02`, `X44-0145-03` |
| `confirmed-source` | 0 | *(none; kept as `needs-lab` where live hardware/hypervisor effect should be confirmed)* |
| `code-note` | 7 | `X44-0135-01`, `X44-0138-03`, `X44-0138-04`, `X44-0138-07`, `X44-0138-09`, `X44-0138-11`, `X44-0144-02` |
| `duplicate` | 11 | `X44-0137-02` (`XV-014:X44-0134-01`), `X44-0138-02` (`XV-013:X44-0117-02`), `X44-0138-05` (`EXP-U19-05`), `X44-0138-08` (`QubesOS/qubes-issues#11325`), `X44-0138-10` (`tracker:11327-07` / upstream `fefe9682f9`), `X44-0142-03` (advisory `85`), `X44-0142-04` (`EXP-U39-05`), `X44-0142-05` (advisory `86`), `X44-0142-06` (`XV-005:X44-0039-02`), `X44-0144-03` (`X44-0145-03`), `X44-0145-04` (`EXP-U39-03`) |
| `refuted` | 3 | `X44-0138-01` (`XSA-27` cap + wrap no-op), `X44-0138-06` (skipped check guards skipped action), `X44-0144-05` (no hardirq writer touches `scratch_cpumask`; `msi_compose_msg` IOMMU callers pass `cpu_mask == NULL`) |

Variant search (`VARIANTS.md`, 26 `xenidx similar` + 56 pattern `query` runs, 984 hits in `xenidx-runs.tsv`) added **4 new `code-note` locations** (`V-015-01`..`V-015-04`, all dom0-only or disabled under Qubes defaults; 0 new `needs-lab` variants).

## Priority highlights for follow-up

- **Highest-impact `needs-lab` leads (all unfixed in `r43`, `r44`, `dev-qubes`, and upstream `staging`):**
  - `X44-0142-01` (`xen/arch/x86/hvm/vmsi.c:657`): `msixtbl_pt_register()` / `add_msixtbl_entry()` do not check that `PAGE_OFFSET(gtable)` matches physical `PAGE_OFFSET(table_paddr)`. Shifting `gtable` so `gtable + table_len` lands at a low offset in the next 4 KiB page routes guest MMIO accesses to `adjacent_read()` / `adjacent_write()` using `fix_to_virt(adj_access_idx[ADJ_IDX_LAST]) + PAGE_OFFSET(address)`, directly reading and (when PBA is on another page) writing physical hardware MSI-X table entries and bypassing `mmio_ro_ranges` and `host_masked`.
  - `X44-0145-03` (`xen/arch/x86/irq.c:2452`, paired with `X44-0144-03` at `destroy_irq`): `unmap_domain_pirq()` calls `pirq_guest_force_unbind()` only on entry 0 of a Multi-MSI group before `msi_free_irq()` -> `destroy_irq()` raw-xfrees live `irq_guest_action_t` on bound secondary entries (`i >= 1`) without `kill_timer(&action->eoi_timer)` (Xen timer-heap UAF on non-maskable multi-MSI) or `free_cpumask_var()` (heap leak under `CONFIG_NR_CPUS=256`). Leaving entry 0 unbound and binding `pirq + 1` triggers a 100% deterministic release-build `BUG_ON(irq <= 0)` host panic at `irq.c:1859` on unbind or domain teardown.
  - `X44-0145-01` (`xen/arch/x86/irq.c:1797`): `__pirq_guest_unbind()` drops `desc->lock` to send `set_eoi_ready` while `action->nr_guests != 0`, then dereferences the cached `action` pointer after re-locking; concurrent unbind of the last guest sharing a PCI INTx GSI (`will_share = 1` by default for HVM passthrough) frees `action`, causing Xen heap UAF / double-free.
  - `X44-0145-02` (`xen/arch/x86/irq.c:2367`): `map_domain_pirq()` Multi-MSI rollback calls `cleanup_domain_irq_pirq()` without `clear_domain_irq_pirq()`, deleting `irq` from `d->arch.irq_pirq` while leaving stale `info->arch.irq == irq > 0` pointing to a destroyed host IRQ (`radix_tree_replace_slot(NULL, ...)` host crash on unmap/teardown, plus dangling cross-domain `irq_desc` resolution on IRQ reuse, and leaked `create_irq` on `prepare_domain_irq_pirq` failure).
  - `X44-0142-02` (`xen/arch/x86/hvm/vmsi.c:260`): `get_adjacent_idx()` / `adjacent_read()` / `adjacent_write()` access `fix_to_virt(msix->adj_access_idx[...])` under `rcu_read_lock` only, racing `_pci_cleanup_msix()` -> `msix_put_fixmap()` -> `clear_fixmap()` + `msix_fixmap_free()` (host `#PF` or cross-device fixmap slot reuse).
  - `X44-0144-06` (`xen/arch/x86/irq.c:1454`): `flush_ready_eoi()` pops ready `pending_eoi` entries without sending `ack_APIC_irq()` after unmapping a non-maskable MSI resets `desc->handler` to `&no_irq_type` (`.end == NULL` on x86), permanently locking vector `V_low` in the pCPU Local APIC `ISR`.
  - `X44-0137-01` (`xen/include/xen/mm.h:607`): `accumulate_tlbflush()` omits `tlbflush_current_time() == 0`, skipping required TLB flushes during the clock-wrap window.
  - `X44-0144-01` (`xen/arch/x86/irq.c:227`): `_clear_irq_vector()` ignores `move_cleanup_count > 0`, leaving `old_vector` live across teardown/reallocation and letting `irq_move_cleanup_interrupt()` overwrite another IRQ's `vector_irq` entry.
  - `X44-0144-04` (`xen/arch/x86/irq.c:1030`): `irq_ratelimit_timer_fn()` calls `desc->handler->enable(desc)` without checking `IRQ_DISABLED`, unmasking an unbound level-triggered IO-APIC pin into an un-ratelimited IRQ storm under default `ioapic_ack_new = true`.
- **Important notes on `duplicate` items:**
  - `X44-0145-04` (`duplicate EXP-U39-03`): beyond the already-reproduced `entry_nr == 0` `ZERO_BLOCK_PTR` `#GP` crash, passing `pirq = P >= 0` with `entry_nr = 2` where `P + 1` is already mapped and bound overwrites `(P + 1)->arch.irq` at `irq.c:2376`, orphaning `old_irq` across `free_domain_pirqs(d)` and leaving a dangling `struct domain *` pointer in `action->guest[]` (hypervisor UAF, escalating `EXP-U39-03` beyond DoS).
  - `X44-0142-05` (`duplicate advisory 86`): calling `PHYSDEVOP_unmap_pirq` before `XEN_DOMCTL_unbind_pt_irq` orphans `msixtbl_entry` across a *non-forced* PCI detach (`xl pci-detach`), not only `xl pci-detach -f`.
  - `X44-0138-10` (`duplicate tracker:11327-07`): fixed upstream in `staging` `fefe9682f9c3` and `stable-4.22` `00e7dfe5`, but still unpatched in `stable-4.19`, `r43` (4.19.6-9), `r44` (4.22.0-1), and `dev-qubes` (`119f9b8f47`).
  - `X44-0137-02` (`duplicate XV-014:X44-0134-01`): fixed by `XSA-511` (`ed7e656e6c` / `7c95e794d9` / `6dd278418c`), present in `dev-qubes` and missing from both `r43` and `r44`.

## Clean-row sample, ledger gate, and `LEDGER.times`

Sampled reproducibly per lane with `shuf -n 3 --random-source=<(yes 015)` on `verdict == "clean"` rows (`XF44-0136` has 0 clean rows, all 6 `not-built` under `CONFIG_STATIC_MEMORY`; `XF44-0139` has 1 row):

| Lane | Total rows | Clean rows | Sampled functions | Agree | `ledger_check.py` | `LEDGER.times` (rows / distinct ts / span) | `LEDGER.tsv` sha256 |
|---|---:|---:|---|---:|---|---|---|
| `XF44-0135` | 39 | 8 | `alloc_domheap_pages`, `free_domheap_pages`, `alloc_xenheap_pages` | 3/3 | `OK X44-0135 rows=39` | 39 / 33 / 26.18 min | `47a365e2ae5055f7d00d9d948c496cf5386d3ef08819e99199a11a3169f1112c` |
| `XF44-0136` | 6 | 0 | *(none: 6 not-built)* | 0/0 | `OK X44-0136 rows=6` | 6 / 6 / 1.63 min | `25c59c8dfb0f6c1c99dbaf6c8f9aafef3e2766f5ddcef21f9af72554ca8302c6` |
| `XF44-0137` | 50 | 28 | `page_list_next`, `is_special_page`, `get_order_from_pages` | 3/3 | `OK X44-0137 rows=50` | 50 / 8 / 28.88 min | `ebc7bd8afef8b385538147c9edd74a5887157cbe02cba68db5b6cc59bb9073d0` |
| `XF44-0138` | 31 | 21 | `hvm_unmap_ioreq_gfn`, `arch_ioreq_server_unmap_pages`, `arch_ioreq_server_map_mem_type_completed` | 3/3 | `OK X44-0138 rows=31` | 31 / 31 / 39.35 min | `2826bee077e0b420e042495c6851e4e4868f3c3f07fa5436354c0204ea755034` |
| `XF44-0139` | 1 | 1 | `do_dm_op` | 1/1 | `OK X44-0139 rows=1` | 1 / 1 / 0.00 min | `545d4eb68b1d53e308cd77e6523cb958833c770bd7c8fc842b6f7b3b0cda7226` |
| `XF44-0141` | 4 | 3 | `ioreq_mmio_first_byte`, `ioreq_mmio_last_byte`, `ioreq_needs_completion` | 3/3 | `OK X44-0141 rows=4` | 4 / 4 / 3.92 min | `4688ff66dad82ac86ca0b7261976fcf9472afa5d1d27a9bb2a08b0837d0b44b2` |
| `XF44-0142` | 38 | 11 | `free_msixtbl_entry`, `vmsi_deliver`, `msixtbl_find_entry` | 3/3 | `OK X44-0142 rows=38` | 38 / 20 / 27.33 min | `d201e14778c6b33a87a2b047f0cd4129ad9ecceda0740bbd13eaecf20aa1a0e9` |
| `XF44-0143` | 7 | 3 | `iommu_get_ops`, `iommu_sync_cache`, `is_pci_passthrough_enabled` | 3/3 | `OK X44-0143 rows=7` | 7 / 7 / 17.68 min | `742289364aed53c0997d1ee07e05adf63065f25eb5a2827fc2061266cf832d90` |
| `XF44-0144` | 57 | 30 | `set_desc_affinity`, `cleanup_domain_irq_pirq`, `__set_eoi_ready` | 3/3 | `OK X44-0144 rows=57` | 57 / 10 / 27.70 min | `c4a700c69bfd3acec12af213c9944ad51fff04ff7d1318ff87dc838a250babec` |
| `XF44-0145` | 25 | 17 | `pirq_guest_bind`, `unmap_domain_pirq_emuirq`, `get_free_pirqs` | 3/3 | `OK X44-0145 rows=25` | 25 / 10 / 14.43 min | `ee6aba6101880e76151fd9a35c9603f34016e0b22f8d0e6d03423315d50e12b4` |

- **Sample agreement:** **25 / 25 (`100.0%`)** (`SPOTCHECK.tsv`).
- **Ledger gate:** all 10 lanes pass `ledger_check.py` with exit code 0 (`ledger-gate.txt`).
- **Timing check:** every lane has a `LEDGER.times` file with exact 1-to-1 line count matching `LEDGER.tsv`. `XF44-0135`, `-0138`, `-0141`, `-0142`, and `-0143` spread entries across 3.9–39.4 min; `XF44-0136` spans 1.63 min across 6 `not-built` static-memory stubs; `XF44-0139` is a 1-function chunk. `XF44-0137` (8 batches over 28.9 min), `XF44-0144` (10 batches over 27.7 min), and `XF44-0145` (10 batches over 14.4 min) wrote rows in multi-function batches spread over their sessions rather than one at a time, with accurate sampled rows and high-signal leads, so none was marked `ledger written in one go`.
- **`REDO.tsv`:** header only (**0 redo lanes**).

## Model record (from transcripts)

From `/srv/lanes/XV-015/out.jsonl` and `/srv/lanes/XF44-0135..0145/out.jsonl` (`message_end` assistant events):

| Step | Model |
|---|---|
| Reviewer lanes `XF44-0136`, `0139`, `0143` | `ai-gateway/gemini/gemini-4-neon` (xhigh) |
| Reviewer lanes `XF44-0135`, `0137`, `0138`, `0141`, `0142`, `0144`, `0145` | `ai-gateway/gemini/gemini-4-neon` (xhigh), then `ai-gateway/gemini/gemini-4-carbon` retry fallback |
| `XV-015` setup, reviewer-file copy, `dev-qubes` export, and source verification of the first 10 leads (`X44-0135-01`, `X44-0137-01`, `X44-0137-02`, `X44-0138-01`..`07`) | `anthropic/claude-opus-5-5` (`142` `toolUse` turns, then `4` usage-policy `error` stops) |
| `XV-015` source verification of the remaining 20 leads (`X44-0138-08`..`X44-0145-04`), earlier-report duplicate sweep across tracker/`JUDGE-QUEUE`/`XV-*`, refutation of `X44-0144-05`, 82 `xenidx` searches and 4 verified variants (`V-015-01`..`04`), 25 clean-row spot checks, ledger/timing audit, and all deliverables (`VERIFY.md`, `VARIANTS.md`, `SPOTCHECK.tsv`, `REDO.tsv`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (thinking `xhigh`, refusal fallback; `48`+ `toolUse` turns) |
| Variant similarity ranking | Local `xenidx.py` (`Qwen/Qwen3-Embedding-0.6B`, offline) |

**Second-model-family note:** Leads `X44-0135-01` through `X44-0138-07` (including `needs-lab` `X44-0137-01`) were source-verified by `anthropic/claude-opus-5-5`, which is an independent model family from the Gemini reviewers. Leads `X44-0138-08` through `X44-0145-04` (including the 8 `needs-lab` leads `X44-0142-01`, `X44-0142-02`, `X44-0144-01`, `X44-0144-04`, `X44-0144-06`, `X44-0145-01`, `X44-0145-02`, `X44-0145-03`) were verified on `ai-gateway/gemini/gemini-4-neon` under refusal fallback after Opus 5.5 declined 4 consecutive attempts; per standing rules, those 8 `needs-lab` leads should receive an independent non-Gemini re-check (e.g., Claude or GPT) before any upstream report or patch proceeds.

## Scope and deliverables

- Source review only: no tests run, no test or demonstration code written, no subagents started, no pushes/posts/mails, and no edits to any reviewer lane's files.
- Deliverables in `/srv/qubes-lab/runs/completion-20261212/XV-015/`: `VERIFY.md`, `VARIANTS.md`, `SPOTCHECK.tsv`, `REDO.tsv`, `xenidx-runs.tsv`, `ledger-gate.txt`, `SUMMARY.md`, and `STATUS`.
