# Findings: X43-0062 (`tools/console/client/main.c:1-529`, tree `r43`)

## LEAD X43-0062-01 | tools/console/client/main.c:254 | console_loop replaces only 0x1b (ESC), leaving UTF-8 C1, raw 8-bit C1, and C0 terminal controls unfiltered

### Path from attacker to the line
1. An untrusted guest (PVH qube, HVM qube on PV console `hvc0`, stub domain, or driver domain such as `sys-net` or `sys-usb`) writes arbitrary raw bytes to its Xen PV console ring (`struct xencons_interface.out[]`).
2. Dom0 `xenconsoled` copies bytes verbatim from the shared ring into `con->buffer` in `buffer_append()` (`tools/console/daemon/io.c:333-335`) and writes them unmodified to the 8-bit-clean raw PTY master (`cfmakeraw` at `tools/console/daemon/io.c:587`) in `handle_tty_write()` (`tools/console/daemon/io.c:1065-1066`).
3. Dom0 runs `xl console <domain>` (`tools/xl/xl_console.c:25-63`) -> `libxl_primary_console_exec()` / `libxl_console_exec()` (`tools/libs/light/libxl_console.c:54-97, 171-183`) -> `xenconsole` `main()` (`tools/console/client/main.c:332-529`) -> `get_pty_fd()` (`tools/console/client/main.c:497`) -> `console_loop()` (`tools/console/client/main.c:524`).
4. `console_loop()` reads the guest bytes from the PTY slave `fd` into `msg[512]` at `tools/console/client/main.c:244`, runs the `replace_escape` loop at `tools/console/client/main.c:254-259`, and writes `msg` to `STDOUT_FILENO` via `write_sync()` at `tools/console/client/main.c:261`.

### What the attacker controls and what goes wrong
The guest controls all bytes in `msg[0..len-1]` (`1 <= len <= 512`). Qubes patch `1009-tools-xenconsole-replace-ESC-char-on-xenconsole-outp.patch` (`98b3ff7d31`) added `replace_escape` (default `1`) specifically "to prevent domU from exploiting hypothetical bug in terminal emulator", but the loop checks only for 7-bit `ESC` (`0x1b` / `'\033'`):

```c
/* tools/console/client/main.c:240-265 */
		if (fd != -1 && FD_ISSET(fd, &fds)) {
			ssize_t len;
			char msg[512];

			len = read(fd, msg, sizeof(msg));
			if (len == 0 || len == -1) {
				if (len == -1 &&
				    (errno == EINTR || errno == EAGAIN)) {
					continue;
				}
				close(fd);
				fd = -1;
				continue;
			}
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
		}
```

Consequences:
- **UTF-8 C1 control bypass (shown at `main.c:254-261`; terminal parsing inferred):** Two-byte UTF-8 sequences for Unicode C1 controls `U+0080`–`U+009F` (byte `0xC2` followed by `0x80`–`0x9F`, including `0xC2 0x9B` CSI, `0xC2 0x9D` OSC, `0xC2 0x90` DCS, `0xC2 0x98` SOS, `0xC2 0x9C` ST, `0xC2 0x9E` PM, `0xC2 0x9F` APC) contain no `0x1b` byte and pass unmodified to `STDOUT_FILENO` (shown). Furthermore, a 2-byte UTF-8 C1 sequence can span two consecutive 512-byte `read()` calls at `main.c:244` (shown). Standard VTE (`xfce4-terminal`, Qubes dom0's default terminal emulator) parses UTF-8 C1 controls equivalently to 7-bit `ESC`-prefixed CSI/OSC/DCS/ST sequences, exposing the dom0 terminal emulator's escape parser and terminal actions (cursor/screen manipulation, title changes, terminal query replies) without sending `0x1b` (inferred).
- **Raw 8-bit C1 control bypass (shown at `main.c:254-261`; terminal parsing inferred):** Single bytes `0x80`–`0x9F` (such as `0x9B` CSI, `0x9D` OSC, `0x90` DCS) contain no `0x1b` byte and pass unmodified to `STDOUT_FILENO` (shown), acting as escape introducers on terminals configured for 8-bit C1 controls (inferred).
- **C0 control character pass-through (shown at `main.c:254-261`; terminal display corruption inferred):** Non-`0x1b` C0 controls such as `0x0E` (Shift Out, switching to alternate/line-drawing charset) and `0x07` (BEL, also an OSC terminator) pass unmodified to `STDOUT_FILENO` (shown) and can alter dom0 terminal state even after `xenconsole` exits (inferred).
- **Escape-key coalescing interference (shown at `main.c:220-223`; trigger via terminal query replies inferred):** `console_loop()` recognizes the user's exit escape character only when `read(STDIN_FILENO, msg, 60)` returns `len == 1 && msg[0] == escape_character` (`main.c:220-223`, shown). If an unfiltered C1 query elicits continuous terminal replies on `STDIN_FILENO`, the user's exit keystroke can be coalesced with reply bytes (`len > 1`), preventing exit via the escape key (inferred).

### Preconditions under Qubes defaults and unknowns
- Domain types: any PVH qube, HVM qube (attached via `xl console -t pv` or stubdom console), stub domain, or driver domain (`sys-net`, `sys-usb`).
- Dom0 action required: an administrator attaches to the domain console with `xl console` (or `xenconsole`) in a dom0 terminal such as `xfce4-terminal`. Note that Qubes also provides `qvm-console-dispvm` (`qubes-core-admin/qvm-tools/qvm-console-dispvm`), which relays the PTY via `admin.vm.Console` (`socat`) into a DispVM terminal and does not run `xenconsole` in dom0.
- XSM: XSM is disabled by default; no privileged hypercall or xenstore write is required because the guest writes only to its own console ring.
- Could not establish from source alone: whether the exact Fedora 41 `vte291` / `xfce4-terminal` build installed in Qubes OS 4.3.2 dom0 processes UTF-8 C1 sequences (`0xC2 0x9B` CSI, `0xC2 0x9D` OSC, `0xC2 0x90` DCS) with its default settings, and which specific OSC/CSI/DCS queries produce terminal replies back to stdin.

### Decisive observation for a lab test
Attach from a Qubes OS 4.3.2 dom0 `xfce4-terminal` to a test PVH qube using default `xl console <qube>` (without `-r`). Have the qube write a benign marker string containing a 7-bit `0x1b` CSI sequence (as control) and a UTF-8 C1 sequence (`0xC2 0x9B` CSI color/title/status query or `0xC2 0x9D` OSC title change terminated with `0x07` or `0xC2 0x9C`) to `/dev/hvc0`. Confirm that the 7-bit `0x1b` byte is replaced by `.` while the `0xC2 0x9B` / `0xC2 0x9D` bytes pass unchanged through `xenconsole` stdout and are interpreted by `xfce4-terminal` (e.g., changing text color, window title, or emitting a DSR reply on stdin). Also check whether the same bytes appear unmodified in `/var/log/xen/console/guest-<qube>.log` written by `xenconsoled --replace-escape`.

### Duplicate search
- `git log -L 230,270:tools/console/client/main.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes`): last touched by `98b3ff7d31` (`tools/xenconsole: replace ESC char on xenconsole output by default`), which introduced lines 254–259; no later fix exists.
- `git log -- "*1009*"` in `/srv/qubes-lab/repos/qubes-vmm-xen`: only version rebases (`94dd4e3`, `c664a5e`, `735109b`); patch body unchanged.
- `xsa-history.tsv`: lists only `XSA-57` (`39ba2989b10b` + 3 commits in `get_pty_fd`), unrelated to escape filtering.
- Tracker grep (`/srv/qubes-lab/tracker`): `advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md:95,152` mentions that a superseded first-draft commit (`aca3554`, 30 Nov) had attempted to filter bytes `0x80`–`0x9f` alongside fixing the `case 'e':` fallthrough, and that the second-pass rebuild (`patches/qubes-vmm-xen-r4.3.patch` commit `06/13`) dropped the byte filter entirely (noting "the console filter could be bypassed across reads"). `docs/submissions.md` contains no upstream issue or PR for `xenconsole` or `xenconsoled` escape filtering.

### Comparison with `r44`
`diff -u /srv/lanes/xenwave/trees/r43/tools/console/client/main.c /srv/lanes/xenwave/trees/r44/tools/console/client/main.c` produces empty output; `r44` (Xen 4.22.0-1) has the exact same code at lines 254–259.

### Variants checked (`xenidx.py`)
Ran `xenidx.py similar r43:tools/console/client/main.c:console_loop -k 15` and `xenidx.py query --tree r43 "replace or filter terminal escape characters in guest console output" -k 15`:
- **`tools/console/daemon/io.c:229-239` (`do_replace_escape`, query rank 1, score 0.7008) — SAME DEFECT FOUND:** `do_replace_escape()` checks only `if (src[i] == '\033') dest[i] = '.';`. Qubes patch `1004-systemd-enable-xenconsoled-logging-by-default.patch` runs `xenconsoled --replace-escape` by default, so guest-emitted UTF-8 C1, raw 8-bit C1, and C0 controls also survive unfiltered into dom0's `/var/log/xen/console/guest-*.log` files (identical in `r44` at `tools/console/daemon/io.c:229-239`).
- `xen/drivers/char/console.c:622-704` (`guest_console_write`, query rank 2, score 0.6277) — clean: uses a strict allowlist `if ( isprint(c) || c == '\t' )` (`console.c:676`), dropping `0x1b`, C0, DEL, and all bytes `>= 0x80`.
- `xen/arch/x86/hvm/hvm.c:552-586` (`hvm_print_line`, query rank 4, score 0.5896) — clean: uses a strict allowlist `if ( !isprint(c) && (c != '\n') && (c != '\t') )` (`hvm.c:571`).
- `tools/console/daemon/io.c:1015-1055` (`handle_tty_read`, similar rank 7) and `io.c:1298-1314` (`handle_console_tty`, similar rank 3) — relay bytes between PTY and guest ring without filtering; filtering for logs is centralized in `write_all()` -> `do_replace_escape()` (`io.c:229-266`).

### Optional features, modes, and Qubes defaults
- `replace_escape` (controls lines 254–259): default `1` (enabled), set in `tools/console/client/main.c:358` and `tools/xl/xl_console.c:30` by Qubes patch `1009`. Guest cannot change it.
- Guest console device (`hvc0` / PV console 0): default enabled on every VM via `<console type="pty"><target type="xen" port="0"/></console>` in `qubes-core-admin/templates/libvirt/xen.xml`. Guest cannot change the XML, only writes bytes to `hvc0`.
- Dom0 terminal emulator: default `xfce4-terminal` (`qubes-desktop-linux-xfce4/xfce4-keyboard-shortcuts.xml:24`). Guest cannot change it. Whether the shipped Fedora 41 `vte291` build enables UTF-8 C1 control parsing by default is `unknown` until checked on a live Qubes 4.3.2 dom0.
- Console client choice: `qvm-console-dispvm` (`qubes-core-admin/qvm-tools/qvm-console-dispvm`) uses `admin.vm.Console` + `socat` into a DispVM rather than dom0 `xenconsole`; `xl console` runs dom0 `xenconsole`. Guest cannot force dom0 to run `xl console`.

### Ratings
- `defect: high` — Qubes patch `1009` explicitly introduces `replace_escape` to block guest terminal escape sequences from reaching dom0's terminal emulator, yet filters only the single byte `0x1b`, leaving UTF-8 C1 (`0xC2 0x80`–`0xC2 0x9F`), raw 8-bit C1 (`0x80`–`0x9F`), and C0 controls unfiltered (matching the same incomplete single-byte filter in `xenconsoled`'s `do_replace_escape()`).
- `trigger under Qubes defaults: medium` — Any default PVH qube, HVM qube (on PV or stubdom console), stub domain, or driver domain controls its console output stream and hits `main.c:254-259` under default `xl console <domain>` flags, though exploitation requires a dom0 user to open `xl console` in dom0 (rather than `qvm-console-dispvm`) and depends on the dom0 terminal emulator's C1 control behavior.

---

## LEAD X43-0062-02 | tools/console/client/main.c:394 | missing break in getopt case 'e' falls through into case 'r' and disables ESC replacement

### Path from attacker to the line
1. A dom0 administrator or script invokes `xl console -e <escape> <domain>` (`tools/xl/xl_console.c:25-63`) or `xenconsole --escape <escape> <domid>` (`tools/console/client/main.c:332-529`).
2. In `tools/xl/xl_console.c:50-57`, `case 'e':` falls through into `case 'r':`, setting `replace_escape = false` and exporting `XEN_CONSOLE_REPLACE_ESCAPE=0`, and `libxl_console_exec()` (`tools/libs/light/libxl_console.c:92-95`) also passes `--escape <escape>` to `xenconsole`.
3. In `xenconsole` `main()` (`tools/console/client/main.c:362-363, 394-405`), both `XEN_CONSOLE_REPLACE_ESCAPE=0` and the missing `break;` in `case 'e':` set `replace_escape = 0`, which is passed to `console_loop()` at `tools/console/client/main.c:524`.
4. Once attached, any untrusted guest (PVH, HVM, stub domain, or driver domain) writes raw 7-bit `0x1b` (`ESC`) sequences to its console ring -> `xenconsoled` (`tools/console/daemon/io.c:333-335, 1065-1066`) -> PTY -> `console_loop()` (`tools/console/client/main.c:244-261`), bypassing the `if (replace_escape)` block entirely.

### What the attacker controls and what goes wrong
The guest does not control CLI options, but whenever dom0 passes `-e` / `--escape` to select a custom console exit key, the missing `break;` in Qubes patch `1009` silently turns off `replace_escape`:

```c
/* tools/console/client/main.c:394-405 */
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

Consequences:
- **Silent disabling of `replace_escape` on `--escape` / `-e` (shown at `main.c:394-405` and `tools/xl/xl_console.c:50-57`):** Passing `--escape <char>` to `xenconsole` or `-e <char>` to `xl console` without `-r` / `--no-replace-escape` sets `replace_escape = 0` (shown).
- **Full 7-bit `ESC` (`0x1b`) pass-through from guest to dom0 terminal (shown at `main.c:254-261`; terminal impact inferred):** Because `replace_escape` is `0`, `console_loop()` skips lines 254–259 completely and writes unmodified `0x1b` escape sequences (CSI, OSC, DCS, DEC private modes, etc.) from the guest directly to dom0's `STDOUT_FILENO` (shown), exposing dom0's terminal emulator to all 7-bit escape sequences (and defeating any future hardening placed inside `if (replace_escape)`) (inferred).

### Preconditions under Qubes defaults and unknowns
- Domain types: any PVH qube, HVM qube (on PV or stubdom console), stub domain, or driver domain whose console dom0 attaches to.
- Non-default CLI flag required: dom0 must pass `-e <escape>` to `xl console` or `--escape <escape>` to `xenconsole`. The default invocation (`xl console <domain>`) leaves `escape_character == NULL` (`tools/xl/xl_console.c:32`) and does not trigger `case 'e':`.
- XSM: disabled by default; guest requires no privileges beyond writing to its own console.
- Unknowns: none in the C control flow; live terminal impact beyond raw `0x1b` delivery depends on the dom0 terminal emulator (`xfce4-terminal` / VTE).

### Decisive observation for a lab test
Run `xl console -e '^a' <qube>` (or `xenconsole --escape '^a' <domid>`) without `-r` / `--no-replace-escape`, and have the guest write a benign marker containing a 7-bit `0x1b` byte (e.g., an SGR color sequence) to `/dev/hvc0`. Compare against `xl console <qube>` (without `-e`): without `-e`, `0x1b` is replaced with `.`; with `-e '^a'`, `0x1b` is emitted unmodified on `STDOUT_FILENO` (and `xl console -e '^a'` sets `XEN_CONSOLE_REPLACE_ESCAPE=0` in the child environment).

### Duplicate search
- `git log -L 390,410:tools/console/client/main.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes`): introduced by `98b3ff7d31` (`tools/xenconsole: replace ESC char on xenconsole output by default`), inserting `case 'r':` immediately before the existing `break;` of `case 'e':` from `01e0e70c9a`; unfixed in `dev-qubes` and `qubes-vmm-xen`.
- `xsa-history.tsv`: lists only `XSA-57` (unrelated).
- Tracker grep (`/srv/qubes-lab/tracker`): **already tracked in the audit tracker** as `C-04` (`audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:35, 191-203`), item 4 of `advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md:42-45, 133`, with a local unsubmitted fix in `patches/qubes-vmm-xen-r4.3.patch` commit `06/13` (`lines 1356-1416`). `docs/submissions.md` and `08-LOW` confirm it has **not been submitted upstream** and remains unfixed in Qubes OS 4.3 (`r43`) and 4.4 (`r44`).

### Comparison with `r44`
`diff -u /srv/lanes/xenwave/trees/r43/tools/console/client/main.c /srv/lanes/xenwave/trees/r44/tools/console/client/main.c` is empty; `r44` has the exact same missing `break;` at `tools/console/client/main.c:394-405` and in `tools/xl/xl_console.c:50-54`.

### Variants checked (`xenidx.py`)
Ran `xenidx.py similar r43:tools/console/client/main.c:main -k 15` and `xenidx.py query --tree r43 "parse command line escape option with getopt switch case" -k 15`, plus inspected the companion file modified by Qubes patch `1009`:
- **`tools/xl/xl_console.c:50-54` (`main_console`, modified by the same Qubes patch `1009`) — SAME DEFECT FOUND:** `case 'e': escape_character = optarg;` omits `break;` and falls through into `case 'r': replace_escape = false; break;`, exporting `XEN_CONSOLE_REPLACE_ESCAPE=0` (identical in `r44` at `tools/xl/xl_console.c:50-54`).
- `tools/console/daemon/main.c:95-214` (`main`, similar rank 2, score 0.7861) — clean: `case 'e': replace_escape = 1; break;` (`daemon/main.c:173-175`) and all other switch cases have explicit `break;` or `exit()`.
- `tools/xenstored/core.c:2639-2668` (`set_trace_switch`, query rank 12, score 0.6394) — clean: every `switch` branch has `break;` or `return`.

### Optional features, modes, and Qubes defaults
- `--escape` / `-e` CLI option: **off by default** (`escape_character = NULL` in `tools/xl/xl_console.c:32`; `DEFAULT_ESCAPE_CHARACTER = 0x1d` in `tools/console/client/main.c:45, 360`). Must be explicitly passed by a dom0 user or script; guest cannot change it.
- `XEN_CONSOLE_REPLACE_ESCAPE` environment variable: set to `"1"` by default in `tools/xl/xl_console.c:57` (unless `-r` or `-e` triggers fallthrough); defaults to `1` when unset (`tools/console/client/main.c:358, 362-363`). Guest cannot change it.
- Console device (`hvc0`) and dom0 `xl console` vs `qvm-console-dispvm`: same as `X43-0062-01`.

### Ratings
- `defect: high` — Unambiguous missing `break;` in `case 'e':` (`tools/console/client/main.c:394-405` and `tools/xl/xl_console.c:50-54`) introduced by Qubes patch `1009` that silently disables `replace_escape` whenever `--escape` / `-e` is used.
- `trigger under Qubes defaults: low` — Requires a dom0 administrator to pass the non-default `-e` / `--escape` option when attaching via `xl console` / `xenconsole` in dom0; guests cannot force that option (consistent with the Low rating already assigned in tracker item `C-04` / `08-LOW`).
