# Summary — XFC-0002 (Chunk C-0002)

- **Chunk:** `C-0002` (`calib/2/xen/common/event_channel.c:1-1352`, context tree `r44`, class `G`)
- **Ledger gate:** `OK C-0002 rows=41` (`ledger_check.py`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 41 |
| `clean` | 36 |
| `lead` | 2 |
| `unreachable` | 2 |
| `not-built` | 1 |

- `unreachable` (2): `evtchn_virq_enabled` (hardware MCE/CMCI handlers only via `dom0_vmce_enabled()`), `set_global_virq_handler` (dom0-only `XEN_DOMCTL_set_virq_handler` gated by `xsm_domctl(XSM_PRIV)`).
- `not-built` (1): `old_state` (`CONFIG_DEBUG` is not set in Qubes `xen/.config`, so `NDEBUG` compiles out the only `ASSERT` caller; `built=no`).

## Leads by Confidence

- **High (1):**
  - `C-0002-01` — `calib/2/xen/common/event_channel.c:526` (`evtchn_bind_virq`): unconditional `domain_deinit_states(d)` on the `evtchn_get_port() < 0` error path (missing `if ( virq == VIRQ_DOM_EXC )` guard) lets any untrusted guest free and NULL the host-global `dom_state_changed` bitmap without holding the `VIRQ_DOM_EXC` handler's (`dom0`'s) `event_lock`, causing unsynchronized use-after-free in `domain_changed_state()`/`get_domain_state()`, double-free in `xvfree()`, and persistent host-wide failure of `XEN_DOMCTL_get_domain_state` polling.
- **Medium (0):** none
- **Low (1):**
  - `C-0002-02` — `calib/2/xen/common/event_channel.c:329` (`evtchn_alloc_unbound`): acquires `write_lock(&d->event_lock)` and calls `evtchn_get_port(d, port)` (port scan plus up to one 4 KiB bucket and optional 4 KiB group allocation on a foreign domain when its current buckets are full) before `xsm_evtchn_unbound()` rejects unauthorized callers.

## `scope.tsv` Reachability Check

Class `G` is accurate: every qube type under Qubes OS defaults (PVH, HVM, PV64 stubdom, driver domain) reaches `do_event_channel_op()`. Two minor precision notes on the reachability text: the 2-level and FIFO ABI implementations reside in `event_2l.c` and `event_fifo.c` (dispatched from `event_channel.c`), and within lines 1-1352 `set_global_virq_handler` (dom0-only) and `evtchn_virq_enabled` (hardware MCE-only) are unreachable by untrusted guests while `old_state` is not built in release configs.

## Model Record

- Source audit, bug-class pass, ledger, findings, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, verified from `/srv/lanes/XFC-0002/out.jsonl`; no refusal fallbacks occurred).
