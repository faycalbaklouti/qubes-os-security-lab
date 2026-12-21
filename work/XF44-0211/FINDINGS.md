# Findings: X44-0211 (`tools/console/client/main.c:1-529`, tree `r44`)

## LEAD X44-0211-01 | tools/console/client/main.c:254 | console_loop escape filter replaces only 0x1B, passing UTF-8 C1 and C0 controls to dom0 terminal

### Path from attacker to the line
1. Guest kernel or userspace inside any PVH qube, HVM qube (using its PV console or stubdom-forwarded console), stub domain, or driver domain writes arbitrary bytes to its console output ring (`intf->out`).
2. `xenconsoled` in dom0 reads those bytes from the guest console ring in `buffer_append()` (`tools/console/daemon/io.c:333-336`) and writes them verbatim to the PTY master fd in `handle_tty_write()` (`tools/console/daemon/io.c:1069-1070`; `do_replace_escape()` is only applied to `con->log_fd` via `write_all()`, not to `con->master_fd`).
3. A dom0 administrator attaches to the domain console with `xl console <qube>` (`tools/xl/xl_console.c:61, 63` -> `libxl_console_exec()` at `tools/libs/light/libxl_console.c:59, 97` -> `xenconsole` `main()` at `tools/console/client/main.c:524`) or directly runs `/usr/libexec/xen/bin/xenconsole <domid>`.
4. `console_loop()` (`tools/console/client/main.c:244`) reads up to 512 raw guest bytes from the PTY slave `fd` into `msg`, runs the Qubes patch `1009` `replace_escape` loop (`tools/console/client/main.c:254-259`), and writes `msg` to `STDOUT_FILENO` via `write_sync()` (`tools/console/client/main.c:261`).

### What the attacker controls and what goes wrong
The attacker controls all byte values emitted on the guest's console. Qubes patch `1009-tools-xenconsole-replace-ESC-char-on-xenconsole-outp.patch` (`98b3ff7d31`) added `replace_escape` (enabled by default) explicitly *"to prevent domU from exploiting hypothetical bug in terminal emulator"*. However, lines 254-261 only replace the single 7-bit ASCII ESC byte `0x1B` (`'\033'`):

```c
			if (replace_escape) {
				int i;
				for (i = 0; i < len; i++)
					if (msg[i] == '\033')
						msg[i] = '.';
			}

			if (!write_sync(STDOUT_FILENO, msg, len)) {
				perror("write() failed");
				return -1;
			}
```

Consequences:
- **shown:** Any byte sequence that does not contain `0x1B` passes unmodified to `STDOUT_FILENO` even when `replace_escape` is enabled. This includes UTF-8-encoded C1 control characters (`U+0080`–`U+009F`, bytes `0xC2 0x80`–`0xC2 0x9F`, specifically `U+009B` CSI, `U+009D` OSC, `U+0090` DCS, `U+009C` ST, `U+0098` SOS, `U+009E` PM, and `U+009F` APC), raw 8-bit C1 bytes (`0x80`–`0x9F`), and non-ESC C0 control characters (`0x05` ENQ, `0x07` BEL, `0x08` BS, `0x0E` SO, `0x0F` SI, `0x7F` DEL).
- **inferred:** When `xl console` runs inside a UTF-8 terminal emulator that parses C1 control introducers (such as VTE / `xfce4-terminal`, Qubes dom0's default terminal emulator, or `xterm`), UTF-8 C1 sequences such as `U+009B` (CSI, equivalent to `ESC [`), `U+009D` (OSC, equivalent to `ESC ]`), and `U+0090` (DCS, equivalent to `ESC P`) invoke the same terminal escape-sequence parser that patch `1009` was designed to block, enabling terminal state manipulation (window title changes, screen clearing/spoofing, character-set shifts via `SO`), terminal query responses (DSR/DA1/DA2) injected back into the PTY/terminal input stream, and reaching the dom0 terminal emulator's escape-sequence parser attack surface.

### Preconditions under Qubes defaults and what could not be established
- **Domain type:** Any PVH AppVM, HVM qube (with PV console or stubdom), PV64 stub domain, or driver domain (`sys-net`, `sys-usb`).
- **Config / XSM:** Default Qubes configuration (`replace_escape = 1` by default in `tools/console/client/main.c:358` and `tools/xl/xl_console.c:30`; XSM off). Requires a dom0 administrator to open the guest console using `xl console <qube>` (or `xenconsole`) in a dom0 terminal emulator. Note that Qubes's `qvm-console-dispvm` does **not** use `xenconsole`; it uses `admin.vm.Console` + `socat` into a management DispVM (`qubes-core-admin/qvm-tools/qvm-console-dispvm`, `qubes-rpc/admin.vm.Console`).
- **Could not establish from source alone:** Which exact UTF-8 C1 (`U+009B`/`U+009D`/`U+0090`) and C0 (`0x05` ENQ, `0x0E` SO) sequences are actively interpreted (and whether query replies or OSC sequences fire) in the exact Fedora 41 `xfce4-terminal` / `libvte` package shipped in Qubes OS 4.3/4.4 dom0.

### Decisive observation for a lab test
Attach to a test qube from a dom0 `xfce4-terminal` using default `xl console <qube>` (without `-r`), and also capture `xenconsole`'s raw stdout bytes via a pipe/wrapper. Emit from the guest console: (1) a 7-bit `0x1B` CSI/OSC sequence as a baseline (should be neutralized to `.` in stdout), and (2) the equivalent UTF-8 C1 CSI (`0xC2 0x9B`) and OSC (`0xC2 0x9D`) sequences and `0x0E` (SO). Verify whether `xenconsole` outputs `0xC2 0x9B` / `0xC2 0x9D` / `0x0E` unchanged and whether dom0's `xfce4-terminal` acts on the C1 CSI/OSC sequence (for example, changing the window title, moving/clearing text, or replying to a cursor-position/device-attributes query).

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, QubesOS `dev-qubes`):** `git log -L 250,265:tools/console/client/main.c` shows `98b3ff7d31` ("tools/xenconsole: replace ESC char on xenconsole output by default", 2019-02-10) is the latest commit touching these lines; `HEAD` has the exact same `if (msg[i] == '\033') msg[i] = '.';` loop. `qubes-vmm-xen` `main` (`735109b`) carries the identical `1009-tools-xenconsole-replace-ESC-char-on-xenconsole-outp.patch`.
- **`xsa-history.tsv`:** Only `XSA-57` (`39ba2989b10b`) is listed for `tools/console/client/main.c`; unrelated to terminal escape filtering.
- **Tracker (`/srv/qubes-lab/tracker`):** `docs/submissions.md` has no issue or PR for `xenconsole` escape filtering. `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md` documents only `C-04` (the missing `break;` in `case 'e':`), not the incomplete `0x1B`-only filter in `console_loop()` or `do_replace_escape()`. `advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md:95` notes in passing that a superseded first draft for `C-04` "additionally filters 8-bit control bytes `0x80`-`0x9f`", which was dropped from the rebuilt series and never submitted upstream.

### Comparison with `r43`
`diff -u /srv/lanes/xenwave/trees/r43/tools/console/client/main.c /srv/lanes/xenwave/trees/r44/tools/console/client/main.c` is empty: `r43` has the exact same code.

### Variants
- `xenidx.py similar r44:tools/console/client/main.c:console_loop -k 10`:
  - `tools/console/client/main.c:main` (rank 2, 0.8068): passes `replace_escape` to `console_loop`; contains separate defect `X44-0211-02`.
  - `tools/console/daemon/io.c:handle_console_tty`, `maybe_add_console_tty_fd`, `handle_console_ring`, `handle_tty_read`, `console_close_tty` (ranks 3-5, 7, 9): PTY/ring plumbing in `xenconsoled`; `handle_tty_write` (`io.c:1069`) forwards raw guest bytes to the PTY master without filtering.
  - `xen/drivers/char/console.c:do_console_io` (rank 8, 0.6767): hypervisor console hypercall; uses `is_console_printable()` (`xen/include/xen/console.h:57-60`), which allowlists `isprint(c) || c == '\n' || c == '\t'` (blocking C0, 0x1B, DEL, and all 8-bit/UTF-8 bytes >= 0x80).
  - `tools/libs/light/libxl_console.c:libxl_primary_console_exec` (rank 10, 0.6723): invokes `libxl_console_exec` -> `xenconsole`.
- `xenidx.py query --tree r44 'replace ASCII ESC character 033 in guest console output to prevent terminal escape injection' -k 10`:
  - **`tools/console/daemon/io.c:229-239` (`do_replace_escape`, rank 1, 0.7239): EXACT VARIANT.** `xenconsoled --replace-escape` (enabled by Qubes patch `1004` for `/var/log/xen/console/guest-*.log`) uses the identical single-byte `if (src[i] == '\033') dest[i] = '.';` check, so UTF-8 C1 (`0xC2 0x80`–`0xC2 0x9F`), raw 8-bit C1, and non-ESC C0 controls are written raw into dom0 guest console log files (affecting dom0 terminals when logs are inspected with `cat`/`tail`).
  - `xen/include/xen/console.h:57-60` (`is_console_printable`, rank 2, 0.6035): allowlists only `isprint(c) || c == '\n' || c == '\t'`; does not share the bug.
  - `xen/drivers/char/console.c:guest_console_write` (rank 6, 0.5800) and `xen/arch/x86/hvm/hvm.c:hvm_print_line` (rank 7, 0.5734): hypervisor console logging paths, outside `xenconsole`.
- Tree-wide grep for `replace_escape` across `r44/tools/`: confirms `tools/console/client/main.c:254-259` and `tools/console/daemon/io.c:229-239` are the only two escape-replacement implementations in Xen tools.

### Optional features, modes, and parameters
- `replace_escape` / `XEN_CONSOLE_REPLACE_ESCAPE`: Qubes default is `1` (enabled), set in `tools/console/client/main.c:358` and `tools/xl/xl_console.c:30, 57` by `qubes-vmm-xen` patch `1009`. Guest cannot change it.
- Console client choice (`xl console` vs `qvm-console-dispvm`): Qubes provides `qvm-console-dispvm` (`qubes-core-admin/qvm-tools/qvm-console-dispvm`) as the DispVM-isolated console helper, while `xl console` in dom0 runs `xenconsole` (`tools/libs/light/libxl_console.c:59`). Guest cannot force dom0 to run `xl console`.
- Dom0 terminal emulator C1 parsing (`xfce4-terminal` / `libvte`): `xfce4-terminal` is the default dom0 terminal in Qubes OS Xfce (`qubes-desktop-linux-xfce4`); whether Fedora 41 `libvte` in Qubes OS 4.3/4.4 has C1 parsing enabled by default is `unknown` from source review alone and must be confirmed in the lab test.

### Ratings
- `defect: high` — Patch `1009` exists specifically to block untrusted domU terminal escape sequences in `xenconsole`, yet checking only `0x1B` misses UTF-8 C1 escape introducers (`U+009B` CSI, `U+009D` OSC, `U+0090` DCS, etc.), raw 8-bit C1 bytes, and C0 controls (unlike Xen's own allowlist `is_console_printable()`).
- `trigger under Qubes defaults: medium` — Any untrusted guest can emit the bytes over its default PV console ring with no non-default guest or Xen config, and `replace_escape` is on by default; however, triggering it requires a dom0 administrator to attach via `xl console` in dom0 rather than `qvm-console-dispvm`, and actual terminal-emulator impact beyond passing C1/C0 bytes depends on the dom0 terminal's C1 handling (not yet verified live).

---

## LEAD X44-0211-02 | tools/console/client/main.c:402 | missing break in case 'e' falls through to case 'r' and disables replace_escape

### Path from attacker to the line
1. A dom0 administrator attaches to an untrusted qube's console with a custom escape character, e.g., `xl console -e <char> <qube>` or `/usr/libexec/xen/bin/xenconsole --escape <char> <domid>`.
2. `xl` parses `-e` in `main_console()` (`tools/xl/xl_console.c:50-54`), sets `XEN_CONSOLE_REPLACE_ESCAPE` (`tools/xl/xl_console.c:57`), and calls `libxl_primary_console_exec()` / `libxl_console_exec()` (`tools/xl/xl_console.c:61, 63` -> `tools/libs/light/libxl_console.c:92-97`), which passes `--escape <char>` to `xenconsole`.
3. `xenconsole` parses `--escape <char>` in `main()` (`tools/console/client/main.c:365-405`). Because `case 'e':` omits `break;`, execution falls through into `case 'r':` and sets `replace_escape = 0;` (`main.c:403-404`), overriding both the default `replace_escape = 1` (`main.c:358`) and `XEN_CONSOLE_REPLACE_ESCAPE=1` (`main.c:362-363`).
4. `main()` passes `replace_escape = 0` to `console_loop()` (`main.c:524`), which then skips the `0x1B` replacement loop (`main.c:254-259`) and forwards raw guest console bytes (read at `main.c:244` from `xenconsoled`'s PTY master written at `tools/console/daemon/io.c:1069`) straight to `STDOUT_FILENO` (`main.c:261`).

### What the attacker controls and what goes wrong
In `tools/console/client/main.c:394-405` (modified by Qubes patch `1009-tools-xenconsole-replace-ESC-char-on-xenconsole-outp.patch`):

```c
		case 'e':
			if (optarg[0] == '^' && optarg[1] && optarg[2] == '\0')
				escape_character = optarg[1] & 0x1f;
			else if (optarg[0] && optarg[1] == '\0')
				escape_character = optarg[0];
			else {
				fprintf(stderr, "Invalid escape argument\n");
				exit(EINVAL);
			}
		case 'r':
			replace_escape = 0;
			break;
```

Patch `1009` inserted `case 'r': replace_escape = 0;` directly before the `break;` that previously ended `case 'e':`, leaving `case 'e':` with an unintentional fallthrough. (The same patch introduced the identical missing `break;` in `tools/xl/xl_console.c:50-54`, which also sets `XEN_CONSOLE_REPLACE_ESCAPE=0`.)

Consequences:
- **shown:** Passing `--escape <char>` to `xenconsole` (or `-e <char>` to `xl console`) always sets `replace_escape = 0`, even when `-r` / `--no-replace-escape` is not passed and even when `XEN_CONSOLE_REPLACE_ESCAPE=1` is set in the environment. Raw 7-bit `0x1B` (`ESC`) bytes from the untrusted guest console are then written unfiltered to `STDOUT_FILENO` (`main.c:254-261`).
- **inferred:** Any untrusted guest can send arbitrary 7-bit ANSI/VT/OSC/DCS/CSI escape sequences directly to the dom0 terminal emulator whenever an administrator uses `-e`/`--escape` to avoid escape-key collisions (for example over nested console/SSH/tmux sessions).

### Preconditions under Qubes defaults and what could not be established
- **Domain type:** Any PVH AppVM, HVM qube, stub domain, or driver domain whose console is opened with `xl console -e <char>` or `xenconsole --escape <char>`.
- **Config / XSM:** Default Qubes `qubes-vmm-xen` package (patch `1009` applied in both R4.3 and R4.4); XSM off. Requires the dom0 administrator to pass the non-default `-e` / `--escape` CLI flag to `xl console` or `xenconsole` (not used by bare `xl console <qube>` or by `qvm-console-dispvm`).
- **Could not establish:** Whether any Qubes tooling or scripts automatically invoke `xl console -e` or `libxl_console_exec(..., escape_character != NULL)` (grep of `qubes-core-admin`, `qubes-core-admin-linux`, and `qubes-core-libvirt` found no automated caller passing `-e`).

### Decisive observation for a lab test
Run `xl console -e '^a' <qube>` (or `XEN_CONSOLE_REPLACE_ESCAPE=1 /usr/libexec/xen/bin/xenconsole --escape '^a' <domid>`) without `-r` while the guest writes a 7-bit `0x1B` sequence (such as `ESC [ 31 m` or `ESC ] 0 ; test BEL`) to its console. Observe whether raw `0x1B` bytes appear on `xenconsole`'s stdout instead of `.` (comparing against default `xl console <qube>` without `-e`, which replaces `0x1B` with `.`).

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, QubesOS `dev-qubes`):** `git log -L 394,406:tools/console/client/main.c` shows `98b3ff7d31` (patch `1009`) is the latest commit touching these lines; `HEAD` still lacks `break;` after `case 'e':`. `qubes-vmm-xen` `main` (`735109b`) still carries the unfixed patch `1009`.
- **`xsa-history.tsv`:** Only `XSA-57` is listed for `tools/console/client/main.c`; unrelated.
- **Tracker (`/srv/qubes-lab/tracker`):** **Already recorded in tracker (not submitted upstream).** Documented as `C-04` (Low) in `/srv/qubes-lab/tracker/audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:35, 191-203`, `/srv/qubes-lab/tracker/audit/tcb/README.md:29`, and `/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md:76, 133` (covering both `tools/console/client/main.c:402` and `tools/xl/xl_console.c:51`). `docs/submissions.md` confirms no upstream PR or issue has been filed for it.

### Comparison with `r43`
`diff -u /srv/lanes/xenwave/trees/r43/tools/console/client/main.c /srv/lanes/xenwave/trees/r44/tools/console/client/main.c` and `diff -u /srv/lanes/xenwave/trees/r43/tools/xl/xl_console.c /srv/lanes/xenwave/trees/r44/tools/xl/xl_console.c` are both empty: `r43` has the exact same bug in both files.

### Variants
- **`tools/xl/xl_console.c:50-54` (`main_console`, found via `replace_escape` grep and patch `1009` inspection): EXACT VARIANT.** `case 'e': escape_character = optarg;` falls through directly into `case 'r': replace_escape = false; break;`, setting `XEN_CONSOLE_REPLACE_ESCAPE=0` before calling `libxl_console_exec()`. Both `tools/xl/xl_console.c:51` and `tools/console/client/main.c:402` must be fixed together.
- `xenidx.py similar r44:tools/console/client/main.c:main -k 10`:
  - `tools/console/daemon/main.c:95-214` (`main`, rank 2, 0.7861): inspected lines 130-182; every `case` (`i`, `l`, `r`, `p`, `t`, `o`, `e`) has its own `break;` (no fallthrough bug).
  - `tools/libs/light/libxl_console.c:54-102` (`libxl_console_exec`, rank 5, 0.7622): inspected lines 54-102; passes `--escape` when `escape_character != NULL` and does not touch `replace_escape`.
  - `tools/xenstored/core.c:2706-2894` (`main`, rank 8, 0.7157): different option parser, no `replace_escape`.
- `xenidx.py query --tree r44 'getopt_long switch case escape character option parsing replace_escape flag' -k 10`:
  - Top hits (`xen/arch/x86/shutdown.c:set_reboot_type`, `tools/xenstored/core.c:set_trace_switch` at lines 2675-2704, hypervisor cmdline parsers) were checked; `set_trace_switch` has proper `break;` on every case, and no other `replace_escape` flag parser exists in `r44`.

### Optional features, modes, and parameters
- `-e` / `--escape` CLI option (`xl console -e <char>` or `xenconsole --escape <char>`): **not** enabled by default; must be supplied on the dom0 command line by the administrator (`tools/xl/xl_console.c:32, 50-51`, `tools/console/client/main.c:347, 360, 394-402`). Guest cannot set or modify this option.
- `replace_escape` / `XEN_CONSOLE_REPLACE_ESCAPE`: defaults to enabled (`1`) in `qubes-vmm-xen` patch `1009`; silently overwritten to `0` by the fallthrough when `-e` / `--escape` is passed.

### Ratings
- `defect: high` — Unambiguous missing-`break;` switch fallthrough in Qubes patch `1009` (`tools/console/client/main.c:402` and `tools/xl/xl_console.c:51`) that silently disables a security mitigation when an unrelated CLI option (`-e`/`--escape`) is used.
- `trigger under Qubes defaults: low` — Requires a dom0 administrator to manually invoke `xl console -e <char>` or `xenconsole --escape <char>` (non-default CLI flag; neither bare `xl console` nor `qvm-console-dispvm` passes `-e`).

---

## Non-Security Dom0-Only Code Bugs Noted (Not Leads Under Threat Model)

Per the threat model (dom0 and the toolstack are trusted), the following clear bugs in `tools/console/client/main.c` cannot be triggered by an untrusted guest, stub domain, or driver domain under Qubes defaults and are recorded here for completeness without `LEAD` entries:

1. **1-byte heap over-size `snprintf` on dom0 `-t pv -n <num>` (`main.c:454` vs `main.c:469`):** `path` is allocated with `strlen(dom_path) + strlen("/device/console/0/tty") + 5` (`+26` bytes), whereas `main.c:469` passes `strlen(dom_path) + strlen("/device/console/%d/tty") + 5` (`+27` bytes) to `snprintf`. A dom0 caller supplying `-t pv -n 100000` (or negative `num <= -10000`) causes a 1-byte write past the heap buffer.
2. **`select() == -1` treated as watch-ready in `get_pty_fd()` (`main.c:117-120`):** `if (select(...))` treats `-1` (`EINTR` on `SIGTERM`, or `EINVAL` if `time(NULL)` steps past `start + seconds` making `tv.tv_sec < 0`) as truthy and calls blocking `xs_read_watch()` (`tools/libs/store/xs.c:1228-1230`), hanging indefinitely instead of honoring the `seconds` timeout or `received_signal`.
3. **Timeout exit uses stale/zero `errno` (`main.c:497-500`):** When `get_pty_fd()` times out with `select() == 0`, `err(errno, "Could not read tty from store")` can exit with status `0` if `errno == 0`.
4. **Post-`free` pointer comparison (`main.c:459-462`):** `free(test); if (test == NULL)` compares a freed pointer against `NULL`.
5. **Reconnected PTY not put into raw mode (`main.c:205-213`):** When a XenStore watch triggers `get_pty_fd(xs, pty_path, 0)` inside `console_loop()`, `init_term()` is not called on `newfd`.
6. **Defense-in-depth `pty_path` validation missing in `get_pty_fd()` (`main.c:123-128`):** `open(pty_path, O_RDWR | O_NOCTTY)` does not verify `/dev/pts/`, `isatty()`, or `O_NOFOLLOW`, and `warn("Could not open tty `%s'", pty_path)` logs raw `pty_path`. Under Qubes defaults XSA-57 XenStore permissions keep `path` dom0-owned, so guests/stubdoms cannot write `pty_path`.
