# Bug-Class Sweep Checklist: Q44-S-0023

Target: `qubes-core-admin/qvm-tools/qubes-hcl-report:1-540` (tree `r44`, class `S`, 1 function block `<script-main>` lines 20-540).

## Reachability & Trust-Boundary Context
- Installed in dom0 at `/usr/bin/qubes-hcl-report` (`qubes-core-admin/Makefile:175`).
- Callers checked across `trees/r44`, `trees/r43`, `qubesidx.py callers`, and shipped dom0 files:
  - Direct interactive invocation by dom0 user/admin.
  - `qubes_config/global_config/thisdevice_handler.py:114-116` (`["qubes-hcl-report", "-y"]`).
  - `qubes-core-admin/tests/dispvm_perf.py:492-494` (`["qubes-hcl-report", "--yaml-only"]`).
  - Not invoked by any `/etc/qubes-rpc/*` handler, qrexec policy, or `qubesd` Admin API method.
- Cross-boundary interaction points inside the script:
  - `xl dmesg > "$TEMP_DIR/xl-dmesg"` (`qubes-hcl-report:159`): Xen hypervisor ring buffer (potentially containing guest-triggered Xen log lines).
  - `qvm-run -a -q --pass-io --filter-escape-chars -- "$COPY2VM" "cat > ~/$escaped_filename.{cpio.gz,yml}"` (`qubes-hcl-report:515, 520`): dom0 -> user-specified AppVM file transfer.
  - Host hardware/firmware/sysfs/procfs reads (`dmidecode`, `lspci -nnvk`, `/proc/cpuinfo`, `/proc/scsi/scsi`, `/sys/class/nvme-subsystem/...`, `/sys/class/tpm/tpm0/...`) — dom0-local hardware trust domain, not guest-controlled under Qubes defaults.

## Whole-Chunk Bug-Class Sweep

### a. C memory & integer safety
- **Checked:** Whole file `qubes-hcl-report:1-540` (Bash script with embedded `awk` at lines 161-240).
- **Findings:** Not applicable (no C/C++ code in chunk).

### b. Shared memory & double-fetch
- **Checked:** Cache check/read/write flow (`qubes-hcl-report:28-40, 118-140, 466-490`) and `TEMP_DIR` usage (`qubes-hcl-report:146-160, 502-505, 537-540`).
- **Findings:** No cross-domain shared memory, Xen grant ring, QubesDB, or XenStore reads. The new r44 cache writes to `mktemp "$CACHE_DIR/report.XXXXXXXXXX"` and atomically renames to `$CACHE_FILE` (`qubes-hcl-report:476-481`), then writes `$BOOT_ID` to `$CACHE_BOOT_ID_FILE` (`qubes-hcl-report:483`) using `echo "$BOOT_ID" > "$CACHE_BOOT_ID_FILE"` (non-atomic overwrite, but strictly dom0-local same-UID cache under `$XDG_CACHE_HOME` / `$HOME/.cache`; no guest access). No cross-boundary security issue.

### c. Path, filename & filesystem safety
- **Checked:**
  - `CACHE_DIR` construction (`qubes-hcl-report:28-40, 472-486`): uses `$XDG_CACHE_HOME` or `$HOME` in dom0, `mktemp "$CACHE_DIR/report.XXXXXXXXXX"` (`0600`).
  - `TEMP_DIR` creation and cleanup (`qubes-hcl-report:146-147, 502-505, 537-540`): `mktemp --tmpdir -d HCL.XXXXXXXXXX` creates a `0700` directory; relative-path prefixing `case $TEMP_DIR in (/*) :;; (*) TEMP_DIR=./$TEMP_DIR;; esac` protects `cd -- "$TEMP_DIR"` and `rm -rf -- "$TEMP_DIR"`.
  - `FILENAME` construction (`qubes-hcl-report:312`): `FILENAME="Qubes-HCL-${BRAND//[^[:alnum:]]/_}-${PRODUCT//[^[:alnum:]]/_}-$DATE"` strips all non-alphanumeric characters (no `/`, `..`, `-` prefix, control chars, or shell metacharacters).
  - `NVME` loop (`qubes-hcl-report:152-156`): globs `/sys/class/nvme-subsystem/nvme-subsys*/`, overwrites `$TEMP_DIR/nvme` on each iteration (functional quirk if multiple NVMe subsystems exist: only the last one is kept, not a security defect).
  - Early `exit` in `--yaml-only` path (`qubes-hcl-report:489`) and `|| exit` error paths (`qubes-hcl-report:143, 148-149, 158-159, 240`): no `trap` removes `$TEMP_DIR`, so `--yaml-only` leaks an empty-ish `/tmp/HCL.XXXXXXXXXX` directory containing `dmidecode`/`lspci`/`xl-dmesg` on every cache-miss invocation (dom0-local functional/cleanup bug; directory is `0700` owned by invoking dom0 user, not accessible to guests).
  - `echo -e "$YAML_OUTPUT" >> "$HOME/$FILENAME.yml"` (`qubes-hcl-report:494`): uses `>>` instead of `>` (functional quirk if run twice in the same second; dom0-local).
- **Findings:** No cross-boundary path/symlink/temp-file vulnerability.

### d. Protocol framing & escaping
- **Checked:**
  - `awk` `shellquote()` (`qubes-hcl-report:180-185`) feeding `eval "$decoded_dmi"` (`qubes-hcl-report:241`): replaces `'` with `'\''` (`gsub(/'/, "&\\\\&&", s)`) and wraps in single quotes. Verified directly against GNU awk 5.2.1 with single quotes, backticks, `$(...)`, `&`, `\`, and double quotes; `eval` safely assigns literal values without command execution. (Note: `FS = ":"` splits fields at `:`, truncating values containing `:` such as `Version: v1:2:3` -> `v1`; functional quirk only.)
  - `echo -e` on `$YAML_OUTPUT` and `$READABLE_OUTPUT` (`qubes-hcl-report:480, 488, 492, 494`): interprets backslash escapes (e.g., `\n`, `\x1b`) if present in hardware strings (`dmidecode`, `lspci`, `cpuinfo`, `scsi`, `nvme`). Also `YAML_OUTPUT` builds YAML by raw string interpolation (`qubes-hcl-report:404-463`), where newlines or `'` in `$TYPE`/`$BRAND`/etc. could break YAML structure for `yaml.safe_load` in `thisdevice_handler.py:123` or `dispvm_perf.py:495`. However, all interpolated values originate from local host hardware/sysfs/Xen/kernel in dom0, not from untrusted qubes. (`xl dmesg` values are never interpolated into `$YAML_OUTPUT` or `$READABLE_OUTPUT` — only fixed literal strings `yes`/`no`/`""` and `Yes`/`Yes (disabled)`/`No`/`Unknown ("xl dmesg" incomplete)` are derived from `XL_HAP` and `XL_REMAP` at lines 328-364.)
  - `qvm-run` remote command construction (`qubes-hcl-report:510, 515, 520`): `escaped_filename=\'${FILENAME//\'/\'\\\'\'}\'` (plus `$FILENAME` is already `[A-Za-z0-9_-]+`), passed as `"cat > ~/$escaped_filename.cpio.gz"` and `"cat > ~/$escaped_filename.yml"` to the destination VM. Since the destination VM is already the target execution domain, the VM cannot use this to escape back to dom0.
  - `qvm-run` stdout/stderr sanitization (`qubes-hcl-report:515, 520`): explicitly passes `--filter-escape-chars`, which causes `qubesadmin/tools/qvm_run.py:216` -> `qubesadmin/app.py:968-971` -> `qrexec-client -t -T` -> `do_replace_chars()` (`libqrexec/replace.c:24-37`) to sanitize non-printable escape bytes on both remote stdout and remote stderr before they reach dom0's terminal.
- **Findings:** No cross-boundary escaping/framing defect.

### e. Command & option injection (Shell/C/Python)
- **Checked:**
  - Shebang `#!/bin/bash --` (`qubes-hcl-report:1`), `set -uo pipefail` (`qubes-hcl-report:20`).
  - CLI argument parsing (`qubes-hcl-report:42-115`):
    - `/usr/bin/qvm-check -q -- "$1"` (`qubes-hcl-report:62`): `--` option terminator present, `$1` quoted.
    - Functional quirks in arg parser (dom0-local only):
      - `qubes-hcl-report:60-73`: when `$# > 1` on a non-option argument, prints `ERROR: Too many non-option arguments` without `exit 1` and continues looping.
      - `qubes-hcl-report:109`: `if [[ "$#" -gt 0 ]]` after the `while [ $# -gt 0 ]; do ... shift; done` loop is dead code (`$#` is always `0`); `qubes-hcl-report -y work` sets `COPY2VM=work` instead of erroring (though it exits at line 489 before copying).
  - `eval "$decoded_dmi"` (`qubes-hcl-report:241`): safe because `decoded_dmi` is generated exclusively by the `awk` block at lines 161-240 with `shellquote()` (and `unset decoded_dmi` + `|| exit` ensures `eval` never runs stale or failed output).
  - `grep` calls (`qubes-hcl-report:242, 255-271`): fixed patterns, quoted file paths, no guest-controlled pattern or filename.
  - `cd -- "$TEMP_DIR"`, `rm -rf -- "$TEMP_DIR"` (`qubes-hcl-report:502, 539`): `--` terminators and double quotes used.
  - `qvm-run -a -q --pass-io --filter-escape-chars -- "$COPY2VM" ...` (`qubes-hcl-report:515, 520`): `--` separator and quoted `"$COPY2VM"` (validated via `qvm-check`).
  - `sudo lspci -nnvk` (`qubes-hcl-report:150`) and `sudo dmidecode` (`qubes-hcl-report:157`): fixed arguments, dom0-only.
- **Findings:** No cross-boundary command or option injection.

### f. Policy, authorization & state machine
- **Checked:**
  - `qvm-check` validation and `COPY2VM` handling (`qubes-hcl-report:62-70, 508-523`).
  - `CERTIFIED` detection (`qubes-hcl-report:273-310`): compares DMI/PCI/CPU strings (note copy-paste bug at lines 284-289: `NitroPad T430` branch checks `"ThinkPad X230"` identically to `NitroPad X230`; purely functional).
  - `XL_DMESG_INCOMPLETE` warning (`qubes-hcl-report:242-250`): `if ! [[ "$YAML_ONLY" ]]` tests non-emptiness of `"0"`/`"1"`, which is always true, so the warning is never printed (functional bug only).
  - `r44` cache state machine (`qubes-hcl-report:118-140, 466-490`): keys on `/proc/sys/kernel/random/boot_id` and skips caching when `XL_DMESG_INCOMPLETE=yes`.
- **Findings:** No cross-boundary policy/authorization bypass or cross-domain state corruption.

### g. Network & firewall
- **Checked:** Whole file `qubes-hcl-report:1-540`.
- **Findings:** Not applicable (no networking, sockets, routing, or nftables/iptables rules).

### h. Error paths & resource exhaustion
- **Checked:**
  - `qvm-run` to an untrusted destination AppVM (`qubes-hcl-report:515, 520`): if the user explicitly asks `qubes-hcl-report <malicious-vm>` to copy files into a compromised AppVM, the AppVM's `cat` could hang (blocking the user's interactive dom0 terminal until Ctrl+C) or emit large filtered stdout/stderr to the user's dom0 terminal. This is standard `qvm-run --pass-io` behavior when an admin interactively targets a compromised VM, affects only that foreground CLI invocation (not `qubesd`, `qrexec-daemon`, or other qubes), and cannot persist past Ctrl+C.
  - `xl dmesg` ring-buffer overflow (`qubes-hcl-report:159, 242-249, 270-271, 333-344, 360-364`): Xen's console ring buffer is fixed-size and shared across boot and runtime logs. If a guest induces Xen to log enough messages to wrap the ring buffer, `xl dmesg` loses the boot-time `Xen version ` and `HVM: Hardware Assisted Paging (HAP)` / `Interrupt remapping enabled` lines; `qubes-hcl-report` detects `XL_DMESG_INCOMPLETE=yes`, sets `HAP=""` (`Unknown`), does not cache the incomplete YAML (`qubes-hcl-report:471`), and sets `REMAP="no"`. This is a known Xen ring-buffer limitation explicitly handled by the script and does not compromise dom0 security (only makes `qubes-hcl-report` report unknown/no for HAP/remapping until reboot).
  - `TEMP_DIR` leak on `--yaml-only` cache miss (`qubes-hcl-report:146, 489`): leaves `/tmp/HCL.XXXXXXXXXX` (~50-200 KB) behind in dom0 `/tmp` on each cache-miss `--yaml-only` run (only triggered by dom0 user/GUI/tests, not triggerable by a guest; `r44` caching reduces repeated GUI calls to at most once per boot).
  - `qvm-run` return status ignored (`qubes-hcl-report:515, 520, 525`): script prints `Qubes HCL Files are copied to: '$COPY2VM'` even if `qvm-run` failed (dom0-local UX bug).
- **Findings:** No cross-boundary persistent DoS or guest-triggered resource exhaustion.

### i. Historical QSB & duplicate check
- **Checked:**
  - `/srv/lanes/qubeswave/history.tsv` searched for `hcl`, `qubes-hcl-report`, `qvm-tools`, `dmidecode`, `xl dmesg`, `qvm-run`, `filter-escape`. Zero prior QSBs, advisories, or open/merged submissions target `qubes-hcl-report`.
  - `/srv/lanes/qubeswave/ref/tracker/` checked: only style/commit-history stats referencing upstream commits (`56b9eff12c` YAML caching, `d52335cc55` cache write error visibility, `6ca17c42d4`/`9c98c592d2` StarLabs certified entries).
  - Compared `r44` (540 lines) vs `r43` (473 lines): the only delta is the r44 per-boot `--yaml-only` cache (`XDG_CACHE_HOME`/`HOME/.cache/qubes-hcl-report`, `--no-cache`, `BOOT_ID`, atomic `mktemp`+`mv` cache write). Neither tree has cross-boundary security defects.
- **Findings:** Clean; no unpatched QSB regressions or sibling variants in this chunk.
