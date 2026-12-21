# Summary for Lane XF44-0301 (Chunk X44-0301)

- **Chunk:** `X44-0301` | tree `r44` | class `D0` | `xen/drivers/char/ehci-dbgp.c:1-1485` (44 functions, 1,485 lines)
- **Class changes:** `0` (all 44 functions remain `D0`; 0 functions move to `G`; 7 of 44 are `__init` boot-only inside this `D0` file)

## Counts

| Metric | Count |
|---|---:|
| Functions reviewed | 44 |
| `clean` | 0 |
| `lead` (all `code-note`, 0 security) | 4 |
| `unreachable` (`dom0 only`: 33, `boot only`: 7) | 40 |
| `not-built` | 0 |
| Class changes | 0 |

## Leads Summary (`code-note` only; 0 Qubes security leads)

| Lead ID | Location | Kind | Defect rating | Trigger under Qubes defaults | Summary |
|---|---|---|---|---|---|
| `X44-0301-01` | `xen/drivers/char/ehci-dbgp.c:487` | `code-note` | `medium` | `low` | Unclamped 4-bit `DBGP_LEN` stored in `dbgp->in.chunk` causes OOB `memmove` into `dbgp->timeout` in `ehci_dbgp_getc()` |
| `X44-0301-02` | `xen/drivers/char/ehci-dbgp.c:1098` | `code-note` | `medium` | `low` | Missing `debug_port == 0` check in `ehci_dbgp_setup()` causes `+16 GiB` OOB `port_status[0xffffffffU]` access and UB shift |
| `X44-0301-03` | `xen/drivers/char/ehci-dbgp.c:941` | `code-note` | `low` | `low` | Short `GET_DESCRIPTOR` response (`1..3` bytes) in `ehci_dbgp_external_startup()` reads uninitialized stack bytes from `dbgp_desc` |
| `X44-0301-04` | `xen/drivers/char/ehci-dbgp.c:557` | `code-note` | `low` | `low` | Retry loop in `dbgp_wait_until_done()` reads uninitialized stack `u8 pid` on iteration >= 2 when called with `state != dbgp_unsafe` |

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0301 LEDGER.tsv`: `OK X44-0301 rows=44` (exit 0), verified on both local `/srv/lanes/XF44-0301/LEDGER.tsv` and remote `/srv/qubes-lab/runs/completion-20261212/XF44-0301/LEDGER.tsv`.
- Every `## LEAD` heading in `FINDINGS.md` validated against `wave_status.py`'s `LEAD_RE`.
- Upstream duplicate check ran against `/srv/qubes-lab/repos/xen` (`dev-qubes`), `r43`, `xsa-history.tsv`, and `/srv/qubes-lab/tracker`.

## Models Used (from transcript `out.jsonl`)

- Reachability analysis, full 44-function source review, variant search (`xenidx.py`), ledger creation, and report writing: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; all assistant turns, no refusal fallback triggered).
