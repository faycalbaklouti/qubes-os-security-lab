# Summary — XF43-0075 (Chunk X43-0075)

- **Chunk:** `X43-0075` | tree `r43` | class `G` | `tools/libs/light/libxl_internal.h:1-1267`
- **Counts:**
  - Functions total: 14
  - `clean`: 12
  - `lead`: 0
  - `unreachable`: 0
  - `not-built`: 2 (`libxl__ao_abortable_isregistered`, `libxl__ev_evtchn_iswaiting` — unused `static inline` functions, `built=no` in DWARF)
- **Leads by confidence:** none (0 leads)
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X43-0075 LEDGER.tsv` -> `OK X43-0075 rows=14`
- **`scope.tsv` reachability check:** `tools/libs/light/libxl_internal.h` inherits class `G` at the file level because `libxl` `.c` files reading guest/stubdom/driver-domain xenstore nodes and QMP replies include it. Within lines 1-1267 (`X43-0075`), all 14 `static inline` functions are 1-2 line dom0-internal initializers, getters, or Idle/Active state predicates with no untrusted inputs; the only element in this range applied to untrusted values is the `PCI_DEVFN(slot, func)` macro (line 760, called on QMP `query-pci` integers at `libxl_pci.c:1378`), which safely masks both operands before shifting.
- **Models used (from session transcript `PI_SESSION_FILE`):**
  - Source audit, caller tracing, ledger, bug-class checklist, findings, summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`, no fallback models used).
- **Deliverables:** `LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS` in `/srv/qubes-lab/runs/completion-20261212/XF43-0075/` on `aws` (and mirrored locally in `/srv/lanes/XF43-0075/`).
