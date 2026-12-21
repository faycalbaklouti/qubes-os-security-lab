# Summary: XF44-0211 (Chunk `X44-0211`, `tools/console/client/main.c:1-529`, tree `r44`)

## Counts

- Functions reviewed: 12
- Clean: 9 (`sighandler`, `write_sync`, `usage`, `get_pty_fd`, `init_term`, `restore_term`, `restore_term_stdin`, `console_lock`, `console_unlock`)
- Lead: 2 (`console_loop`, `main`)
- Unreachable: 0
- Not-built: 1 (`cfmakeraw`, excluded on Linux by `#ifdef __sun__`)
- Gate check: `ledger_check.py X44-0211 LEDGER.tsv` -> `OK X44-0211 rows=12`

## `scope.tsv` Reachability Check

`scope.tsv` marks `tools/console/client/main.c` as class `G` with the note: *"xenconsole client (xl console): reads console/tty from the qube's own xenstore directory"*. Under Qubes OS defaults, `console/tty`, `device/console/<num>/tty`, `serial/<num>/tty`, and `vuart/0/tty` are not guest- or stubdom-writable (`roperm` / `ro_frontend_perms` owned by dom0 per XSA-57 in `libxl_create.c:859-900`, `libxl_device.c:193-254`, `libxl_console.c:337-341`, `xenstored/core.c:1766`, and Linux stubdoms do not invoke `device_model_postconfig_chardev` in `libxl_dm.c:2380-2628`). Class `G` still holds, however, because `console_loop()` (`main.c:244-264`) reads raw guest console bytes relayed by `xenconsoled`'s `handle_tty_write()` (`tools/console/daemon/io.c:1069`) when dom0 attaches with `xl console` or `xenconsole`. (`qvm-console-dispvm` does not use `xenconsole`; it uses `admin.vm.Console` + `socat`.)

## Leads by Confidence

1. **`X44-0211-01` (`tools/console/client/main.c:254`, `console_loop`) — defect: high, trigger under Qubes defaults: medium**
   - Qubes patch `1009` (`replace_escape`, enabled by default) only replaces 7-bit ASCII `0x1B` (`'\033'`), passing UTF-8 C1 control introducers (`0xC2 0x80`–`0xC2 0x9F`, including `U+009B` CSI, `U+009D` OSC, `U+0090` DCS, `U+009C` ST, `U+0098` SOS, `U+009E` PM, `U+009F` APC), raw 8-bit C1 bytes (`0x80`–`0x9F`), and non-ESC C0 controls (`0x05` ENQ, `0x07` BEL, `0x08` BS, `0x0E` SO) verbatim to dom0's terminal emulator.
   - Same code in `r43` and newest `QubesOS/xen` `dev-qubes` `HEAD`. Exact variant in `tools/console/daemon/io.c:229-239` (`do_replace_escape`, used on dom0 console logs via Qubes patch `1004`). Not filed upstream; not previously listed as a standalone finding in the tracker (only mentioned in passing in a superseded draft note in `08-LOW-xen-hypervisor-and-toolstack-fixes.md:95`).
2. **`X44-0211-02` (`tools/console/client/main.c:402`, `main`) — defect: high, trigger under Qubes defaults: low**
   - Missing `break;` at the end of `case 'e':` (introduced by Qubes patch `1009`) falls through into `case 'r': replace_escape = 0;`, silently disabling 7-bit `0x1B` ESC replacement whenever an administrator passes `-e` / `--escape`.
   - Same code in `r43` and newest `QubesOS/xen` `dev-qubes` `HEAD`. Exact variant in `tools/xl/xl_console.c:50-54`. Already recorded in the tracker as `C-04` (`audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:35, 191-203` and `advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md:76, 133`); not submitted upstream.

Non-security dom0-only bugs noted in `FINDINGS.md` (not leads under the threat model): 1-byte over-size `snprintf` at `main.c:454` vs `469` on dom0 `-t pv -n <num>`, `select() == -1` treated as truthy -> blocking `xs_read_watch()` in `get_pty_fd()` (`main.c:117-120`), stale/zero `errno` on `get_pty_fd()` timeout (`main.c:498-500`), post-`free` pointer comparison against `NULL` (`main.c:459-462`), missing `init_term()` on PTY reconnect (`main.c:205-213`), and missing defense-in-depth `pty_path` validation/escaping in `get_pty_fd()` (`main.c:123-128`).

## Model Record (from session transcript)

- Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0211--/2026-12-21T03-56-08-825Z_01a296be-12f9-71dc-bb93-98aa5063fa02.jsonl`
- Source audit, reachability analysis, bug-class pass, duplicate/variant checks, and internal notes (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal-fallback model was invoked; no patches or submitted prose were written.
