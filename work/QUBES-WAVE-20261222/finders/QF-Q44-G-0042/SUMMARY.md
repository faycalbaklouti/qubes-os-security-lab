# Audit Summary — Chunk Q44-G-0042

- **Chunk:** `Q44-G-0042` (`tree: r44`, `class: G`, `549` lines)
- **Files:** `qubes-core-qrexec/qrexec/__init__.py:1-62`, `client.py:1-101`, `exc.py:1-66`, `server.py:1-120`, `utils.py:1-200`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0042 LEDGER.tsv` -> `OK Q44-G-0042 rows=24` (exit `0`)

## Exact Function Counts
- **Total functions:** 24
- **clean:** 22
- **lead:** 1
- **unreachable:** 1 (`PolicyNotFound.__init__`, zero callers in `r44`/`r43`)
- **not-built:** 0

## Leads Grouped by Confidence

### High (0)
- None.

### Medium (1)
- `LEAD Q44-G-0042-01` (`qubes-core-qrexec/qrexec/client.py:77`, invoked via `qrexec/server.py:117-120` and `qrexec/utils.py:199`): Unbounded `stdout`/`stderr` buffering and missing timeout in `call_async` allow a compromised separate GuiVM (`sys-gui`/`sys-gui-gpu`) to OOM-kill or stall dom0 `qrexec-policy-daemon` and `qubesd`. Present in `r43` (stdout) and expanded in `r44` (also pipes discarded stderr); sibling variant noted in `qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.run_service_for_stdio`.

### Low (0)
- None.

## Non-Security Notes
- `qrexec/client.py:75` (`r44` regression): `to_communicate = kwds.pop("input")` raises `KeyError` if `call_async` is invoked with `input=None` or a file object because `prepare_subprocess_kwds` omits `"input"` in those cases (no current in-tree caller triggers it).
- `qrexec/utils.py:34-48` (`_sanitize_char`): minor allowlist drift from `daemon/qrexec-daemon.c:sanitize_name` (`@` permitted in `sanitize_service_name`; `:` omitted in `sanitize_domain_name`), with no security bypass under Qubes defaults.
