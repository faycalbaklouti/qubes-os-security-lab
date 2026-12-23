# Audit Summary: Q44-S-0002

- Chunk: `Q44-S-0002` (tree `r44`, class `S`, 415 lines across 4 files in `qubes-core-vchan-xen/windows/src/`)
- Files reviewed: `dllmain.c:1-17`, `init.c:1-188`, `io.c:1-167`, `libvchan_private.h:1-43`
- Comparison against `r43`: All four chunk files are identical between `r43` and `r44` (`diff -ru` on `windows/src/` is empty).
- Model run: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)

## Function Counts
- Total functions/blocks: `18`
- `clean`: `18`
- `lead`: `0`
- `unreachable`: `0`
- `not-built`: `0`

## Leads by Confidence
- High: `0`
- Medium: `0`
- Low: `0`

## Notes
- Every function and header block in `qubes-core-vchan-xen/windows/src/*` is a thin Windows guest (`libvchan.dll`) wrapper over `libxenvchan` and `xencontrol` (`qubes-vmm-xen-windows-pvdrivers`), running only inside Windows domU processes (`qubesdb-daemon`, `qrexec-agent`, `qrexec-client-vm`, `gui-agent`).
- Two minor non-security local defects were observed and documented in `CHECKLIST.md` and `FINDINGS.md`: unchecked `_strdup(xs_path)` at `init.c:77` (safely handled by `if (ctrl->xs_path)` in `libvchan_cleanup` at `io.c:108`, local OOM only) and `Log()`/`free()` before return on `libxenvchan_server_init` failure (`init.c:70-71`) potentially overwriting `GetLastError()` (`ERROR_NOT_SUPPORTED`) during post-install boot retry.
- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-S-0002 LEDGER.tsv`: passed (`OK Q44-S-0002 rows=18`, exit 0).
