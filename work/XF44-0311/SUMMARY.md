# Chunk X44-0311 Summary

- **Chunk:** `X44-0311` (`tree r44`, class `D0`, 1,400 lines, 37 functions: `xen/drivers/vpci/msi.c:1-430`, `xen/drivers/vpci/msix.c:1-817`, `xen/drivers/vpci/private.h:1-153`)
- **Class check result:** `0` class changes — all 37 functions confirmed `D0` (`emulation_flags_ok()` in `xen/arch/x86/domain.c:753-811` restricts `X86_EMU_VPCI` to PVH dom0, `CONFIG_HAS_VPCI_GUEST_SUPPORT` is off in x86 `xen/.config`, Qubes dom0 boots PV with `opt_dom0_pvh = false`, and `vpci_dump_msi()` is reachable only via serial console or `XEN_SYSCTL_debug_keys` behind `xsm_sysctl(XSM_PRIV)`).

## Counts

- Total functions audited: `37`
- `unreachable` (dom0 only): `34`
- `lead` (D0-only `code-note` memory-safety bugs): `3` functions (`vpci_dump_msi`, `get_table`, `init_msix`), producing `4` leads
- `clean`: `0`
- `not-built`: `0`
- Class changes: `0`
- Security leads: `0`
- `code-note` leads: `4`

## Leads

| Lead ID | Location | Kind | Defect rating | Trigger under Qubes defaults | Summary |
|---|---|---|---|---|---|
| `X44-0311-01` | `xen/drivers/vpci/msi.c:404` | `code-note` | `high` | `low` | `vpci_dump_msi` drops `d->pci_lock` inside `for_each_pdev()`, allowing UAF, `LIST_POISON1` dereference, or list-head type confusion |
| `X44-0311-02` | `xen/drivers/vpci/msix.c:221` | `code-note` | `medium` | `low` | `get_table` omits `- 1` for tail slots, ioremapping and accessing one page past the MSI-X table/BAR |
| `X44-0311-03` | `xen/drivers/vpci/msix.c:794` | `code-note` | `high` | `low` | `init_msix` re-registers `vpci_msix_table_ops` whenever `msix_tables` empties, exhausting `io_handler[32]` and triggering heap OOB write/read |
| `X44-0311-04` | `xen/drivers/vpci/msix.c:795` | `code-note` | `high` | `low` | `init_msix` calls `register_mmio_handler` on a live domain without synchronization, racing `hvm_find_io_handler` into a NULL dereference |

## Verification

- `python3 /srv/lanes/xenwave/ledger_check.py X44-0311 LEDGER.tsv`: `OK X44-0311 rows=37` (exit `0`).
- `LEDGER.times`: `37` timestamped entries recorded per function in source order.
- Upstream duplicate check against `QubesOS/xen` `dev-qubes` HEAD (`119f9b8f47`), `xsa-history.tsv`, `r43`, and `/srv/qubes-lab/tracker`: all 4 `code-note` defects remain present in `r44`, `r43`, and `dev-qubes` HEAD, with no XSAs on these files.
- No PRs, issues, comments, or mails were queued (all leads are D0-only `code-note` items, not security issues under the Qubes threat model).

## Model record (from session transcript)

- Session transcript (`PI_SESSION_FILE` / `out.jsonl`): every assistant message ran on `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`); no refusal fallbacks occurred.
- Steps performed by `ai-gateway/gemini/gemini-4-neon`: class/reachability check, line-by-line review of all 37 functions across `msi.c`/`msix.c`/`private.h`, `LEDGER.tsv` & `LEDGER.times` recording, `xenidx.py` caller/variant queries, upstream/tracker duplicate verification, `ledger_check.py` validation, and internal lane notes (`CLASS.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`).
