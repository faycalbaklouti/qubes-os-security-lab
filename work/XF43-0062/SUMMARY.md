# Summary: XF43-0062 (Chunk `X43-0062`, `tools/console/client/main.c:1-529`, tree `r43`)

## Counts
- Functions reviewed: 12
- `clean`: 9 (`sighandler`, `write_sync`, `usage`, `get_pty_fd`, `init_term`, `restore_term`, `restore_term_stdin`, `console_lock`, `console_unlock`)
- `lead`: 2 (`console_loop`, `main`)
- `unreachable`: 0
- `not-built`: 1 (`cfmakeraw`, compiled only under `#ifdef __sun__`)
- `ledger_check.py`: `OK X43-0062 rows=12`

## Leads by confidence
1. **`X43-0062-01` — `tools/console/client/main.c:254` (`console_loop`)** — `defect: high`, `trigger under Qubes defaults: medium`
   - Qubes patch `1009-tools-xenconsole-replace-ESC-char-on-xenconsole-outp.patch` filters only 7-bit `0x1b` (`ESC`), allowing any guest, stub domain, or driver domain to pass UTF-8 C1 controls (`0xC2 0x80`–`0xC2 0x9F`, including `0xC2 0x9B` CSI, `0xC2 0x9D` OSC, `0xC2 0x90` DCS), raw 8-bit C1 bytes (`0x80`–`0x9F`), and C0 controls (`0x0E` SO, `0x07` BEL) unmodified to dom0's terminal emulator under default `xl console` flags.
   - Same code exists in `r44` (`tools/console/client/main.c:254-259`) and in `QubesOS/xen` `dev-qubes` (`98b3ff7d31`).
   - Variant found via `xenidx.py`: `tools/console/daemon/io.c:229-239` (`do_replace_escape`, enabled by default in Qubes via patch `1004` `xenconsoled --replace-escape`) uses the identical `src[i] == '\033'` check, so the same C1/C0 sequences survive into dom0 `/var/log/xen/console/guest-*.log` files (both `r43` and `r44`).
   - Tracker status: not fixed in the rebuilt tracker patch (`patches/qubes-vmm-xen-r4.3.patch` commit `06/13` dropped the superseded `0x80`–`0x9f` attempt from draft `aca3554`) and not submitted upstream (`docs/submissions.md`).

2. **`X43-0062-02` — `tools/console/client/main.c:394` (`main`)** — `defect: high`, `trigger under Qubes defaults: low`
   - Qubes patch `1009` omits `break;` at the end of `case 'e':` (`main.c:394-402`), falling through into `case 'r': replace_escape = 0; break;` (`main.c:403-405`). Passing `--escape` / `-e` to `xenconsole` or `xl console` silently disables `replace_escape` and exposes dom0's terminal to raw 7-bit `0x1b` sequences.
   - Companion variant in the same patch: `tools/xl/xl_console.c:50-54` (`main_console`) has the identical missing `break;` and exports `XEN_CONSOLE_REPLACE_ESCAPE=0`.
   - Same code exists in `r44` and `QubesOS/xen` `dev-qubes` (`98b3ff7d31`).
   - Tracker status: **duplicate of tracker item `C-04`** (`audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:35, 191-203`, `advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md` item 4, local patch `patches/qubes-vmm-xen-r4.3.patch` commit `06/13`); not submitted upstream (`docs/submissions.md`) and still unfixed in `r43`/`r44`.

## Scope note and non-security bugs noted
- `scope.tsv` reachability note correction: `/local/domain/<domid>/console/tty` and its parent `/local/domain/<domid>/console` are dom0-owned (`backend_domid=0`) and read-only to guests and stub domains under Qubes defaults (`libxl_create.c:881-893`, `libxl_device.c:193-254`), so guests do not control `console/tty`. The guest-controlled input reaching `xenconsole` under Qubes defaults is the PTY byte stream in `console_loop()`.
- Dom0-only bugs noted (not guest-triggerable under Qubes defaults):
  - `main.c:454, 469`: `malloc(strlen(dom_path) + strlen("/device/console/0/tty") + 5)` allocates `strlen(dom_path) + 26` bytes while `snprintf` at `main.c:469` passes `strlen(dom_path) + strlen("/device/console/%d/tty") + 5` (`strlen(dom_path) + 27` bytes), a 1-byte heap over-write if dom0 passes `-n` formatting to `>= 6` characters.
  - `main.c:117-120` (`get_pty_fd`): `if (select(...))` treats `-1` (`EINTR`/error) as truthy and enters blocking `xs_read_watch()`, even when called with `seconds = 0` from `console_loop()`.
  - `main.c:125-127` (`get_pty_fd`): missing `/dev/pts/`/`O_NOFOLLOW`/`isatty()` defense-in-depth validation on `pty_path` and raw `warn(..., pty_path)` (only relevant if a non-dom0 `backend_domid` owned `console/tty`).

## Models used (from session transcript)
- Source review (`LEDGER.tsv`), bug-class audit (`CHECKLIST.md`), duplicate search, `r44` comparison, `xenidx.py` variant search, and lead write-up (`FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; all assistant turns in session transcript `2026-12-21T06-01-21-832Z_01a29730-b6a8-7f7d-a55c-f27a7186ac29.jsonl`, no refusal fallback).
