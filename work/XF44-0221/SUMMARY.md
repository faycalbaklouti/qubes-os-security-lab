# Summary — XF44-0221 (`X44-0221`)

- **Chunk:** `X44-0221` | tree `r44` | class `G` | `tools/libs/light/libxl_dm.c:1-916` | 916 lines | 20 functions
- **Counts:**
  - Total functions: 20
  - `clean`: 20
  - `lead`: 0
  - `unreachable`: 0
  - `not-built`: 0
- **Leads by confidence:** none (0 leads).
- **Scope note check:** `scope.tsv` marks `tools/libs/light/libxl_dm.c` as class `G` because other sections of the file (chunks `X44-0222` and `X44-0223`, lines 917-3838) read guest/stubdomain/driver-domain writable xenstore paths and QMP replies. Within chunk `X44-0221` (lines 1-916), all 20 functions are dom0-only `libxl` setup and argument-formatting helpers operating exclusively on dom0 domain config, dom0 `/etc/passwd`, dom0 `PATH`, Xen-assigned `domid`, and hypervisor-reported ACPI RDM entries (`XENMEM_reserved_device_memory_map`). No xenstore reads, QMP reads, or untrusted guest inputs occur in lines 1-916.
- **Ledger check:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0221 LEDGER.tsv` passed (`OK X44-0221 rows=20`).
- **XSA history checked:** `XSA-119`, `XSA-142`, `XSA-180`, `XSA-258`, `XSA-266`, `XSA-443`; all fixes touching lines 1-916 (`XSA-142`/`XSA-266` read-only SCSI/IDE enforcement, `XSA-258` explicit disk format, `XSA-443` restricted user lookup) remain intact and complete in `r44`.
- **Model record (from session transcript `PI_SESSION_FILE`):**
  - Source audit, bug-class checklist, XSA/r43 comparison, ledger validation, and report generation: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallbacks occurred; no fix code or external submissions were generated.
