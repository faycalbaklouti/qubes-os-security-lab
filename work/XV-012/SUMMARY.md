# XV-012 summary

I reviewed every lead from XF44-0105 to XF44-0114 against the code (16 leads; XF44-0105, XF44-0107 and XF44-0110 raised none). Result: 6 `needs-lab`, 7 `code-note`, 3 `duplicate`, no `refuted` and no `confirmed-source`. The 30 sampled `clean` rows all held up, all ten ledgers pass `ledger_check.py`, every `LEDGER.times` is spread over its session, and `REDO.tsv` has only its header.

## Verdicts

| Verdict | Count | Leads |
|---|---:|---|
| `needs-lab` | 6 | X44-0111-01, X44-0112-01, X44-0112-02, X44-0112-04, X44-0113-02, X44-0113-04 |
| `code-note` | 7 | X44-0106-01, X44-0108-02, X44-0108-03, X44-0109-01, X44-0112-03, X44-0113-03, X44-0114-01 |
| `duplicate` | 3 | X44-0108-01 (X44-0038-01), X44-0113-01 (tracker EXP-U68/EXP-U26, upstream `f78ced6adb`), X44-0114-02 (tracker C-02) |
| `refuted` | 0 | |
| `confirmed-source` | 0 | |

| Lane | Leads | Breakdown |
|---|---:|---|
| XF44-0105 | 0 | none raised |
| XF44-0106 | 1 | 1 code-note |
| XF44-0107 | 0 | none raised |
| XF44-0108 | 3 | 1 duplicate, 2 code-note |
| XF44-0109 | 1 | 1 code-note |
| XF44-0110 | 0 | none raised |
| XF44-0111 | 1 | 1 needs-lab |
| XF44-0112 | 4 | 3 needs-lab, 1 code-note |
| XF44-0113 | 4 | 2 needs-lab, 1 code-note, 1 duplicate |
| XF44-0114 | 2 | 1 code-note, 1 duplicate |

## The six needs-lab leads

| Lead | What the code does wrong | Who reaches it | What a test should observe |
|---|---|---|---|
| X44-0111-01 (`mm.c:1027`, `:3122`) | A foreign WC writable mapping of an HVM page sets `PGT_non_coherent` without a type reference, while another CPU's first writable type reference sets `PGT_validated` with a plain read-modify-write. The bit can be lost, which skips the XSA-402 cache flush when the page is freed. | A PV stub domain with I/O permissions (passthrough qubes) together with its HVM guest, on hosts without `XEN_SELFSNOOP` (all AMD). | Pages freed without the flush although a WC writable mapping was recorded for them (instrumented build). |
| X44-0112-01 (`mm.c:2772`, `:1952`, `:1983`) | An `-EINTR` at slot 511 while devalidating a partially validated L3/L4 is restored as `PGT_validated`. | A PV guest with two or more vCPUs. Not a default Qubes domain; a `virt_mode=pv` qube or any upstream PV guest. | "Xen BUG at mm.c:2814", or the L3 reported validated while its slot-511 child has no type reference from it. |
| X44-0112-02 (`mm.c:1604`, `:1795`) | A validation error at slot 0 after a partial resume loses the slot-0 child's general reference. | Deterministic from one vCPU, so from a default PV stub domain. | After destroying the domain, a leftover dying domain (`(null)` in `xl list`) holding the leaked page. |
| X44-0112-04 (`mm.c:2255`, `:1856`) | Dropping a foreign writable PV mapping flushes no TLB, and the owner's retype flushes only the owner's CPUs. | Two PV domains that share a grant, for example two stub domains. | The mapping domain can still store through the old address after the owner pinned the page as an L1 table. Same root cause as X44-0094-01; one test covers both. |
| X44-0113-02 (`mm.c:3193`) | `put_old_guest_table()` forgets it held only a partial reference when `_put_page_type()` returns `-EINTR`. | A PV guest with two or more vCPUs (same as X44-0112-01; one setup covers both). | "Xen BUG at mm.c:2814", or a pinned table left with type count 0. |
| X44-0113-04 (`mm.c:4236`) | `MMU_MACHPHYS_UPDATE` with `foreigndom = DOMID_IO` writes global M2P entries of I/O frames with no privilege check; the dummy XSM hook exempts `dom_io`. | Any PV domain, so every default stub domain. | The call returns 0 from an unprivileged PV domain, and another PV domain reads the written value at that M2P slot. |

All six are unchanged in dev-qubes `119f9b8f47` and in r43.

## Notes for the orchestrator

- X44-0108-01 is filed as a duplicate of X44-0038-01, because the fix belongs in `hvmop_get_mem_type()` (refuse dying domains or take the P2M lock). No XV lane has verified X44-0038-01 yet. My own reading is that the root cause is needs-lab: a stub domain can walk its target's P2M without a lock while `p2m_teardown()` frees the pages to the heap, and libxl does not order the two destroy chains. VERIFY.md gives the observation.
- X44-0112-04 and its variant V-012-10 share their root cause with X44-0094-01 (XF44-0094), which no XV lane has verified yet either.
- X44-0112-01 and X44-0113-02 cannot be reached from default Qubes domains (stub domains have one vCPU). They concern PV guests with two or more vCPUs, which Xen security-supports. Please route them by their effect on Xen, not by Qubes defaults.
- X44-0108-03 is a real upstream regression (`ac607edc2e`, Feb 2026): a translated domain that dies with a foreign mapping can never finish being destroyed. Qubes defaults cannot reach it (no translated device model, PV dom0), but upstream configurations with PVH dom0 or HVM/PVH device models can. It is worth an upstream report even though it is only a code-note here.
- X44-0113-03 is a missing `array_index_nospec()`. I recommend converting the site to `domain_vcpu()` rather than a lab test, since a demonstration would mean building a side-channel PoC.

## Variants

`VARIANTS.md` lists 12 locations: 4 code-note (V-012-01 to V-012-04: the same PDX cutoff in `setup.c`, `arch_mfns_in_directmap()` and memory hot-add, and the torn read in `p2m_pt_get_entry()`), 3 duplicate (V-012-05 is X44-0122-01, V-012-10 is X44-0094-01, V-012-11 is V-003-05) and 5 refuted (V-012-06 to V-012-09 and V-012-12: unreachable in this build or with domains paused). The 48 `xenidx.py` runs are in `xenidx-runs.txt`.

## Clean-row sample, ledger gate and LEDGER.times

Sampled per lane with `awk -F'\t' '$7=="clean"' LEDGER.tsv | shuf -n 3 --random-source=<(yes 012)`.

| Lane | Rows | Clean | Sampled | Agree | `ledger_check.py` | `LEDGER.times` (rows / distinct stamps / span, session) | `LEDGER.tsv` sha256 |
|---|---:|---:|---|---:|---|---|---|
| XF44-0105 | 13 | 13 | `evtchn_port_poll`, `evtchn_usable`, `evtchn_read_trylock` | 3/3 | `OK X44-0105 rows=13` | 13 / 13 / 8.3 min, 01:41-01:56 | `c27856cefcc6fc118f0032f69efcede366bc12a5dd5fef2a80c5f251fee6d206` |
| XF44-0106 | 8 | 5 | `unmap_domain_page`, `unmap_domain_page_global`, `domain_page_map_to_mfn` | 3/3 | `OK X44-0106 rows=8` | 8 / 8 / 12.7 min, 01:46-02:11 | `03b30e7053c0ac89cd0a4818fe895aff5215dcc50e34533076bef3c748ea9819` |
| XF44-0107 | 21 | 11 | `put_page_and_type_preemptible`, `mem_sharing_get_nr_saved_mfns`, `virt_to_page` | 3/3 | `OK X44-0107 rows=21` | 21 / 13 / 6.9 min, 01:46-02:04 | `de3b6599c295123dd1432302b57aa3120979a0cbdbffd4d0c4cfb2f5b76e5d80` |
| XF44-0108 | 30 | 15 | `p2m_recalc_type`, `get_gfn_type_access`, `p2m_is_nestedp2m` | 3/3 | `OK X44-0108 rows=30` | 30 / 20 / 13.6 min, 01:47-02:09 | `debd4c1cc9193029ad5c9247b1999cf646691ebf8df1c80853db50117d9091d0` |
| XF44-0109 | 33 | 15 | `pv_l1tf_check_l3e`, `paging_update_paging_modes`, `cacheattr_to_pte_flags` | 3/3 | `OK X44-0109 rows=33` | 33 / 33 / 19.7 min, 01:47-02:23 | `2a590dd3576a2eab4be0d798d2e7da408a6c117189bf4d02001a4b95c0bd3089` |
| XF44-0110 | 5 | 5 | `virt_to_maddr`, `get_pte_flags`, `put_pte_flags` | 3/3 | `OK X44-0110 rows=5` | 5 / 5 / 5.3 min, 01:47-02:00 | `65330fc6a1965dbe9df3f33f4dcf623f1b8a62f0ece379cb18ffc2edf34297c7` |
| XF44-0111 | 39 | 24 | `promote_l1_table`, `get_page_from_l3e`, `get_l2_linear_pagetable` | 3/3 | `OK X44-0111 rows=39` | 39 / 9 / 10.8 min, 01:47-02:06 | `e161afeb6cc2612c1e6215199647ddba68a7eb9052f52d6db35d1dbf406767dc` |
| XF44-0112 | 30 | 18 | `get_page`, `page_lock_unsafe`, `cleanup_page_mappings` | 3/3 | `OK X44-0112 rows=30` | 30 / 26 / 20.0 min, 01:47-02:27 | `4c2597a6af817d62aa6445e8403af5f82f678acf9817c844b214fcecc0f09d15` |
| XF44-0113 | 11 | 7 | `do_mmuext_op`, `get_page_type`, `new_guest_cr3` | 3/3 | `OK X44-0113 rows=11` | 11 / 11 / 14.0 min, 01:47-02:18 | `181a9c28682cc8ed8fdbd4f4515b32ae4a1ffd49c6eb71c2f7f9dd32301ca1e2` |
| XF44-0114 | 26 | 15 | `virt_to_xen_l1e`, `subpage_mmio_map_page`, `do_update_va_mapping` | 3/3 | `OK X44-0114 rows=26` | 26 / 7 / 8.1 min, 01:52-02:15 | `a1f5a3d5d11aff872228945b910ef63505ee007d7e351ea96357675d9dc7e6c2` |

Sample agreement: 30 of 30. Every `LEDGER.times` has exactly one line per ledger function, in order. XF44-0111 and XF44-0114 wrote in batches of up to eight functions per second (mostly the stub and not-built rows), but the batches are spread over 8 to 11 minutes of their sessions, so this is not a ledger written in one go. `REDO.tsv`: no lane.

## Models used

| Step | Model |
|---|---|
| Finder lanes XF44-0105 to XF44-0114 (every assistant message, from their `out.jsonl`) | `ai-gateway/gemini/gemini-4-neon` |
| All of XV-012: lead verification, dev-qubes/r43/XSA/tracker checks, 48 `xenidx.py` runs, 30 spot checks, ledger and `LEDGER.times` checks, all files in this dir | Claude Opus 5.5: 64 assistant messages as `anthropic/claude-opus-5-5`, 36 as `ai-gateway-anthropic/claude-opus-5-5` (the harness moved routes after provider errors) |

27 of those 100 messages ended with a transport error (502 or ECONNRESET) and were retried on the same model. No refusal happened, and no Gemini or GPT model answered any part of this lane, so this is a review by a second, independent model family.

Nothing was queued, posted or mailed, and there is no `proof-for-publish/` folder. Hosts and other provenance are in `NOTES.md`.
