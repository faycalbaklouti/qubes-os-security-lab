# Bug-Class Sweep Checklist — Chunk `Q44-G-0168`

Target tree: `/srv/lanes/qubeswave/trees/r44` (`qubes-app-linux-split-gpg2`, commit `c72f19c`, version `1.1.17`).
Comparison tree `/srv/lanes/qubeswave/trees/r43` does not include `qubes-app-linux-split-gpg2` (also absent from `/srv/lanes/qubeswave/r43-delta.tsv`).

Files audited in full (68 lines total, 3 `<script-main>` blocks):
- `qubes-app-linux-split-gpg2/gpg-agent-placeholder:1-16`
- `qubes-app-linux-split-gpg2/qubes.Gpg2.service:1-21`
- `qubes-app-linux-split-gpg2/split-gpg2-client:1-31`

## a. C memory & integer safety
- **Checked**: All three files are Bash shell scripts (`lang=sh`); there is no C/C++ code, manual buffer handling, integer arithmetic, or binary parsing inside chunk `Q44-G-0168`.
- **Result**: Clean (not applicable to shell wrappers; downstream C/Python components are outside this chunk).

## b. Shared memory & double-fetch
- **Checked**: All three scripts for vchan/grant ring access, X11 SHM, QubesDB/XenStore reads, or cross-domain TOCTOU checks.
  - `gpg-agent-placeholder:6` tests `-e /run/qubes-service/split-gpg2-client`, which is a root-owned tmpfs flag created at boot from dom0-configured QubesDB service state.
  - `qubes.Gpg2.service:3-8` and `split-gpg2-client:5-10` test `-r "$rc_file"` then `. "$rc_file"` on VM-local `/etc/split-gpg2-rc` and `${XDG_CONFIG_HOME:-$HOME/.config}/split-gpg2-rc`.
- **Result**: Clean (no cross-domain shared memory or cross-boundary TOCTOU).

## c. Path, filename & filesystem safety
- **Checked**:
  - `gpg-agent-placeholder:6-16`: checks `/run/qubes-service/split-gpg2-client`; double-quotes `$HOME` inside `*"--homedir $HOME/.gnupg "*)` (verified in Bash that glob metacharacters in `$HOME` are matched literally); extracts built-in `gpg-agent` path from `gpgconf --list-components` (verified unaffected by `gpg.conf`'s `agent-program` override) and executes `exec "$gpgagent" "$@"`.
  - `qubes.Gpg2.service:3-8`: quotes `"$rc_file"` and `"${XDG_CONFIG_HOME:-$HOME/.config}"`; paths are local to the VaultVM and cannot be influenced by the calling client qube via qrexec (`libqrexec/exec.c:66-214`).
  - `qubes.Gpg2.service:12-19`: mitigates Python CWD module-import hijacking from `$HOME` by testing `/usr/bin/python3 -P -c ''` (safe-path mode, omitting CWD from `sys.path`) and falling back to `cd /` when `-P` is unsupported.
  - `split-gpg2-client:23-30`: restricts `agent_socket` via `grep '^agent-socket:/[A-Za-z0-9/+_.-]\+$'` (must be absolute; rejects spaces, quotes, commas, colons, backslashes, and control characters) and single-quotes it in `socat "unix-listen:'$agent_socket',fork,unlink-early"`. The socket resides inside the client user's `0700` gnupg runtime/home directory; `unlink-early` acts only on the client user's own socket path.
  - Packaging note (`Makefile:28-31`): `split-gpg2-client` is installed mode `0775` (while `gpg-agent-placeholder` and `qubes.Gpg2.service` are `0755`), owned by `root:root` in RPM/DEB packages, so no non-root write access exists.
- **Result**: Clean.

## d. Protocol framing & escaping
- **Checked**:
  - `qubes.Gpg2.service:1-21`: does not read from stdin or write to stdout before invoking `$p -m splitgpg2`; the `python3 -P -c '' 2>/dev/null` probe on line 13 does not touch stdin/stdout, so Assuan framing on stdin/stdout passes unmodified to `splitgpg2`.
  - `split-gpg2-client:30-31`: `socat` bridges raw bytes between the local Unix socket and `qrexec-client-vm` stdin/stdout without parsing or rewriting Assuan traffic.
  - `split-gpg2-client:15,31` (functional/escaping note, non-security): `SPLIT_GPG2_SERVER_DOMAIN` allows `:` (for targets such as `@dispvm:vault` or `@tag:gpg`), but line 31 passes `"exec:qrexec-client-vm $SPLIT_GPG2_SERVER_DOMAIN qubes.Gpg2"` to `socat` without escaping `:` (`\:`) or single-quoting the command string. Verified with `socat <redacted-ip>`: on each connection the forked child fails closed with `E exec: wrong number of parameters (2 instead of 1): usage: exec:<command-line>`. Because `SPLIT_GPG2_SERVER_DOMAIN` is trusted client-local config and the error fails closed without injecting options or commands, this is an intra-VM functional bug rather than a security defect.
- **Result**: Clean for security; one intra-VM fail-closed `socat` escaping bug noted at `split-gpg2-client:15,31`.

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - `gpg-agent-placeholder:1-16`: `set -euo pipefail` (line 2); `"$gpgagent"` and `"$@"` properly quoted in `exec "$gpgagent" "$@"` (line 16); invoked by `gpg` via fixed absolute path `/usr/share/split-gpg2/gpg-agent-placeholder` with fixed GnuPG flags (no attacker-controlled OpenPGP data reaches argv).
  - `qubes.Gpg2.service:1-21`: invoked via absolute path `/etc/qubes-rpc/qubes.Gpg2`; never expands `$1`, `$@`, `$*`, `QREXEC_SERVICE_ARGUMENT`, `QREXEC_SERVICE_FULL_NAME`, `QREXEC_REMOTE_DOMAIN`, or `QREXEC_REQUESTED_TARGET*`. `p=/usr/bin/python3` is assigned after sourcing `split-gpg2-rc` (line 12); unquoted `$p` on lines 13 and 21 splits only on whitespace in the fixed string `/usr/bin/python3 -P`. Note: if a non-default wildcard policy (`qubes.Gpg2 *`) passes a service argument, `. "$rc_file"` inherits `$1` in Bash, though no shipped `split-gpg2-rc` exists or reads `$1`, and `qubes.Gpg2.policy` recommends `+` (empty argument).
  - `split-gpg2-client:1-31`: `#!/bin/bash --` (line 1) blocks argv[0] option injection; `SPLIT_GPG2_SERVER_DOMAIN` is validated against `^[A-Za-z@][:0-9A-Za-z_-]*$` (line 15), preventing leading `-` option injection into `qrexec-client-vm`, whitespace argument splitting, and `,`/`'`/`"`/`\` `socat` option injection; `socat` uses `exec:` (direct `execvp`, no shell) rather than `system:`; `printf` uses `%q` safely on line 19.
- **Result**: Clean.

## f. Policy, authorization & state machine
- **Checked**:
  - Trust boundary enforcement relies on dom0 qrexec policy (`qubes.Gpg2.policy`: recommended `qubes.Gpg2 + gpg-client-vm @default allow target=gpg-server-vm`) and the VaultVM Python Assuan filter (`splitgpg2/__init__.py`, audited in chunks `Q44-G-0169`/`Q44-G-0170`).
  - `split-gpg2-client:15` (functional note, non-security): rejects `.` in `$SPLIT_GPG2_SERVER_DOMAIN` even though `qubes-core-admin/qubes/vm/__init__.py:validate_name` allows `[a-zA-Z][a-zA-Z0-9_.-]*`; fails closed with exit 1 (previously noted in tracker S6-13).
  - `gpg-agent-placeholder:6-12` (functional edge case, non-security): on a client qube with `/run/qubes-service/split-gpg2-client`, `case "$@"` matches `*"--homedir $HOME/.gnupg "*)`; if `--homedir $HOME/.gnupg` is the final argument (no trailing space), includes a trailing slash (`$HOME/.gnupg/`), or `IFS` does not start with space, it falls through and launches a local `gpg-agent` in the client qube (which has no VaultVM keys). If `HOME` is unset on a client qube, `set -u` aborts.
  - `qubes.Gpg2.service:3-8`: sourcing `split-gpg2-rc` cannot be bypassed or steered by a client qube; in the `for` loop, `"${XDG_CONFIG_HOME:-$HOME/.config}"` is evaluated before `/etc/split-gpg2-rc` runs (local config precedence detail only).
- **Result**: Clean for security.

## g. Network & firewall
- **Checked**: None of the three scripts configure network interfaces, nftables/iptables rules, routing, DNS, or TCP/UDP sockets. `split-gpg2-client:30-31` listens only on a local AF_UNIX socket (`unix-listen`) and invokes `qrexec-client-vm`.
- **Result**: Clean (not applicable).

## h. Error paths & resource exhaustion
- **Checked**:
  - `gpg-agent-placeholder:2,15-16`: `set -euo pipefail` ensures failure of `gpgconf` or `awk` aborts cleanly instead of executing an empty/corrupt path.
  - `qubes.Gpg2.service:13-21`: if `/usr/bin/python3 -P -c ''` fails for any reason (old Python or transient failure), line 18 runs `cd /` so module import still avoids `$HOME`. Line 21 runs `$p -m splitgpg2` without `exec`, keeping one extra `bash` parent process per active `qubes.Gpg2` connection; verified in `qubes-core-qrexec/libqrexec/process_io.c:383-402` and `splitgpg2/test_termination.py:test_001_close` that qrexec closes stdin/stdout/stderr on disconnect and `splitgpg2` exits on stdin EOF, so processes are reaped cleanly (replacing line 21 with `exec $p -m splitgpg2` would halve per-connection process count, but concurrent RPC flooding is a general qrexec-policy property rather than a bug specific to this script).
  - `split-gpg2-client:3,23-28`: `set -o pipefail` plus explicit `rc="$?"` and `-z "$agent_socket"` check prevents invoking `socat` with an empty or failed socket path. `socat` runs in the client AppVM itself, so local fork exhaustion affects only the client AppVM (which is already the untrusted side).
- **Result**: Clean.

## i. Historical QSB & duplicate check
- **Checked** `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/`, and `/srv/lanes/qubeswave/ref/tracker/`:
  - **QSB-124** (`qsb-124-2026.txt`, fixed in `split-gpg2` 1.1.16): Assuan `%` -> `%25` length-expansion filtering bypass in `splitgpg2/__init__.py` (outside chunk `Q44-G-0168`).
  - **QSB-071** & **QSB-084** (`qsb-071-2021.txt`, `qsb-084-2022.txt`): Split-GPG1 (`qubes-app-linux-split-gpg`) option/FD filtering flaws; `split-gpg2` does not pass untrusted CLI options to `gpg`.
  - **Prior tracker items** (`ADV:14-LOW`, `ADV:50-LOW`, `ADV:58-HIGH-OPTIN`, `QubesOS/qubes-issues#11366`, `QubesOS/qubes-app-linux-split-gpg2#43`, saturation patch `s6-ipc-unpacker-usb-auth/qubes-app-linux-split-gpg2-main.patch`):
    - Almost all prior findings target `splitgpg2/__init__.py` (RSA `PKDECRYPT` signing-subkey bypass, `estream_unescape`, `GENKEY` curve check, backpressure, post-close command dispatch, `_parse_sexpr` recursion, `setup_subkey_keyring` pipes).
    - The only chunk `Q44-G-0168` item in prior tracker work is the dotted-VM-name regex fix in `split-gpg2-client:15` (S6-13, non-QSB functional fix).
    - No historical QSB or open security finding applies to `gpg-agent-placeholder`, `qubes.Gpg2.service`, or `split-gpg2-client`, and no sibling variants of QSB-124/071/084 exist in these three shell scripts.
- **Result**: Clean.
