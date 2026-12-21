# Summary: XF44-0105 (`X44-0105`)

- **Chunk:** `X44-0105` (`r44`, class `G`, `xen/include/xen/event.h:1-309`)
- **Counts:**
  - functions: 13
  - clean: 13
  - lead: 0
  - unreachable: 0
  - not-built: 0
- **Leads by confidence:** none (0 leads).
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0105 LEDGER.tsv` -> `OK X44-0105 rows=13` (exit 0).
- **Scope note check:** `scope.tsv` class `G` ("event channel hypercalls and the 2-level and FIFO ABIs, used by every qube") is accurate overall; note that `evtchn_port_is_masked()` specifically is only reachable by PV guests (e.g., PV64 stub domains) via `PHYSDEVOP_IRQ_UNMASK_NOTIFY` (`hvm_physdev_op` rejects it with `-ENOSYS` for HVM/PVH domains).

## Models Used

- **Review, caller tracing, bug-class analysis, XSA/upstream/r43 comparison, and lane artifacts (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`), directly from this session transcript (`PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`). No refusal fallback occurred. Source review only (no fix code, patch, or public prose written).
