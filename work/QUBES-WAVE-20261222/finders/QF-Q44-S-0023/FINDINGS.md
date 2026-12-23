No leads

## Why Each Bug-Class Sweep Came Back Clean
- **C memory & integer safety (a):** Not applicable; `qubes-core-admin/qvm-tools/qubes-hcl-report` is a Bash script with an embedded `awk` program (`lines 161-240`).
- **Shared memory & double-fetch (b):** No cross-domain shared memory, grant rings, QubesDB, or XenStore reads. The r44 per-boot cache (`lines 28-40, 118-140, 466-490`) is strictly dom0-local (`$XDG_CACHE_HOME` / `$HOME/.cache`) and writes via `mktemp` + `mv`.
- **Path, filename & filesystem safety (c):** `TEMP_DIR` is created with `mktemp --tmpdir -d HCL.XXXXXXXXXX` (`0700`) and normalized for relative paths (`lines 146-147`); `FILENAME` restricts characters to `[[:alnum:]_-]` (`line 312`); `cd --` and `rm -rf --` use `--` and quoting (`lines 502, 539`). No guest-controlled paths reach the filesystem.
- **Protocol framing & escaping (d):** `awk`'s `shellquote()` (`lines 180-185`) properly escapes single quotes before `eval "$decoded_dmi"` (`line 241`), verified on GNU awk 5.2.1; `xl dmesg` (`line 159`) is only matched with fixed `^(XEN)` regexes to emit fixed literals (`yes`/`no`/`""`), never interpolated raw; `qvm-run` uses `--filter-escape-chars` (`lines 515, 520`), which passes `-t -T` to `qrexec-client` and sanitizes both stdout and stderr from the target AppVM via `do_replace_chars()`.
- **Command & option injection (e):** `qvm-check -q -- "$1"` (`line 62`) and `qvm-run ... -- "$COPY2VM"` (`lines 515, 520`) quote variables and include `--`. The script is never exposed over qrexec RPC or `qubesd` Admin API (only run locally in dom0 by the user, `thisdevice_handler.py`, or `dispvm_perf.py`).
- **Policy, authorization & state machine (f):** No qrexec policy evaluation, Admin API authorization, or cross-domain state transitions.
- **Network & firewall (g):** Not applicable; no network/firewall code.
- **Error paths & resource exhaustion (h):** No untrusted qube can trigger `qubes-hcl-report` or cause persistent dom0/daemon DoS. (Minor dom0-local functional quirks noted below are not cross-boundary security issues.)
- **Historical QSB & duplicate check (i):** No prior QSBs or tracker advisories apply to `qubes-hcl-report`; r43 vs r44 diff only adds per-boot `--yaml-only` caching.

## Non-Security Functional / Reliability Quirks Observed (dom0-local only)
These are purely dom0-local CLI/functional bugs with no untrusted-qube trigger and therefore are **not** security leads:
1. `qubes-hcl-report:146, 489` — `--yaml-only` exits at line 489 without removing `$TEMP_DIR` (and there is no `EXIT` trap), leaking a `0700` `/tmp/HCL.XXXXXXXXXX` directory containing collected hardware info on each cache-miss `--yaml-only` run or early `|| exit` failure.
2. `qubes-hcl-report:246` — `if ! [[ "$YAML_ONLY" ]]` tests whether `"0"` or `"1"` is non-empty (always true), so the `"xl dmesg" is incomplete` warning is never printed.
3. `qubes-hcl-report:109` — `if [[ "$#" -gt 0 ]]` after the argument-parsing `while [ $# -gt 0 ]` loop is dead code (`$#` is always `0`), so `--yaml-only <vmname>` fails to trigger the mutual-exclusion error (though it still exits before copying). Similarly, line 72 prints an error for extra positional arguments without exiting.
4. `qubes-hcl-report:287` — The `# NitroPad T430` certified check duplicates `ThinkPad X230` from line 284 instead of checking `ThinkPad T430`.
5. `qubes-hcl-report:152-156` — On systems with multiple NVMe subsystems, `> "$TEMP_DIR/nvme"` overwrites previous iterations instead of appending (`>>`), keeping only the last subsystem.
