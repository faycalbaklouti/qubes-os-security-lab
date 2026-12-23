# Bug-Class Sweep Checklist: Q43-D-0089

Target: `qubes-core-admin/qvm-tools/qubes-hcl-report:1-473` (tree `r43`, class `R43D`, 473 lines, 1 function `<script-main>`).

## a. C memory & integer safety
- **Checked**: Pure Bash + embedded `awk` script (`qubes-hcl-report:1-473`); no C code in this chunk. Checked integer/numeric parsing (`RAM` line 219, `USB` line 220, `XEN_MAJOR`/`XEN_MINOR` lines 221-222) and downstream native helper `qubes-core-qrexec/libqrexec/replace.c:24-38` (`do_replace_chars`, invoked via `qvm-run --filter-escape-chars` at lines 448 and 453).
- **Found**: Clean. No C memory/integer defects in the chunk.

## b. Shared memory & double-fetch
- **Checked**: No vchan/grant rings, X11 SHM, QubesDB, or XenStore reads in this script. Checked temporary files created in `TEMP_DIR` (`mktemp --tmpdir -d HCL.XXXXXXXXXX`, mode `0700`, line 100) and sysfs TPM check-then-read (`[[ -f "/sys/class/tpm/tpm0/tpm_version_major" && $(< "/sys/class/tpm/tpm0/tpm_version_major") == "2" ]]`, line 304).
- **Found**: Clean. All files are dom0-local (`0700` temp dir or kernel sysfs/procfs) and unreachable by untrusted qubes.

## c. Path, filename & filesystem safety
- **Checked**:
  - `qubes-hcl-report:100-101`: `TEMP_DIR=$(mktemp --tmpdir -d HCL.XXXXXXXXXX) || exit` followed by `case $TEMP_DIR in (/*) :;; (*) TEMP_DIR=./$TEMP_DIR;; esac` prevents symlink/temp-file races and leading-`-` confusion.
  - `qubes-hcl-report:266`: `FILENAME="Qubes-HCL-${BRAND//[^[:alnum:]]/_}-${PRODUCT//[^[:alnum:]]/_}-$DATE"` strips all non-alphanumeric characters (including `/`, `..`, quotes, whitespace, control characters) from `BRAND` and `PRODUCT`.
  - `qubes-hcl-report:428`: `echo -e "$YAML_OUTPUT" >> "$HOME/$FILENAME.yml"` writes in dom0 `$HOME`.
  - `qubes-hcl-report:435-437`: `cd -- "$TEMP_DIR"`, `find -print0 | cpio --quiet -o -H crc --null | gzip > "$HOME/$FILENAME.cpio.gz"`, `cd`.
  - `qubes-hcl-report:470-473`: `if [[ -d $TEMP_DIR ]] then rm -rf -- "$TEMP_DIR" fi`.
- **Found**: Clean for cross-boundary security (no untrusted qube controls `TMPDIR`, `HOME`, `TEMP_DIR`, or `FILENAME`).
  - *Non-security dom0-local hygiene/reliability bugs noted*:
    1. `cd -- "$TEMP_DIR"` (line 435) lacks `|| exit` while `set -e` is disabled (line 20); if `cd` ever failed in dom0, `find -print0 | cpio` would archive the caller's current working directory into `$HOME/$FILENAME.cpio.gz`.
    2. Line 437 uses bare `cd` (changing to `$HOME`) instead of returning to `$OLDPWD`; if dom0 user invoked the script with a relative `TMPDIR`, `TEMP_DIR=./...` (line 101) would point relative to `$HOME` at cleanup (line 472).
    3. `--yaml-only` calls `exit` at line 423 before reaching cleanup at lines 470-473, leaking `/tmp/HCL.XXXXXXXXXX` on every `--yaml-only` run (also leaks on early `|| exit` failures at lines 102, 103, 112, 113, 194).

## d. Protocol framing & escaping
- **Checked**:
  - `qubes-hcl-report:114-195`: `awk` parses `$TEMP_DIR/dmidecode` with `shellquote(s)` (`gsub(/^ */, "", s); gsub(/ *$/, "", s); gsub(/'\''/, "&\\\\&&", s); return ("'\''" s "'\''");`, lines 136-141) before `eval "$decoded_dmi"` (line 195). Verified empirically against single quotes, backslashes, `$(...)`, backticks, `&`, invalid UTF-8 (`0xff`/`0x80`), `\r`, and NUL bytes: `awk` splits records on `\n` and replaces every `'` with `'\''`, keeping every assigned value strictly inside single-quoted shell words; duplicate headers call `fail()` -> `END` exits non-zero -> `|| exit` aborts before `eval`.
  - `qubes-hcl-report:443,448,453`: `escaped_filename=\'${FILENAME//\'/\'\\\'\'}\'` safely single-quotes the already alnum-sanitized `FILENAME` passed into `qvm-run ... "cat > ~/$escaped_filename.{cpio.gz,yml}"`.
  - `qubes-hcl-report:448,453`: Both `qvm-run` calls explicitly pass `--filter-escape-chars`, which maps to `filter_esc=True` -> `qrexec-client -t -T` (`qubes-core-admin/qubes/vm/qubesvm.py:1907`, `qubes-core-qrexec/daemon/qrexec-client.c:218-223`), filtering both stdout and stderr from `$COPY2VM` through `do_replace_chars()` (`qubes-core-qrexec/libqrexec/replace.c:24-38`).
  - `qubes-hcl-report:365-418,422,426,428`: `YAML_OUTPUT` and `READABLE_OUTPUT` interpolate dom0 hardware/firmware fields and are emitted with `echo -e`. `tests/dispvm_perf.py:495` parses stdout with `yaml.safe_load`.
- **Found**: Clean for cross-boundary security. No untrusted qube controls DMI, CPU, PCI, SCSI, NVMe, or TPM strings.
  - *Non-security dom0-local hygiene note*: `echo -e "$YAML_OUTPUT"` (lines 422, 428) and `echo -e "$READABLE_OUTPUT"` (line 426) interpret backslash escape sequences (`\t`, `\n`, `\c`, `\033`, `\x1b`) inside interpolated hardware strings; `YAML_OUTPUT` has no `\t` escapes and does not need `echo -e`.

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - Shebang uses `#!/bin/bash --` (line 1).
  - Option terminators `--` are used on `/usr/bin/qvm-check -q -- "$1"` (line 43), `awk --` (line 115), `cd -- "$TEMP_DIR"` (line 435), `qvm-run -a -q --pass-io --filter-escape-chars -- "$COPY2VM"` (lines 448, 453), and `rm -rf -- "$TEMP_DIR"` (line 472).
  - All variable expansions in command arguments are quoted (`"$1"`, `"$TEMP_DIR/..."`, `"$HOME/$FILENAME..."`, `"$COPY2VM"`, `"$XL_DMESG_PREFIX_REGEX"`), except `[ $XL_DMESG_INCOMPLETE = yes ]` (line 290, only set to `yes`/`no`) and `[[ $XL_VTX ]]` / `[[ $XL_VTD ]]` / `[[ $XL_REMAP ]]` / `[[ -d $TEMP_DIR ]]` (safe inside `[[ ... ]]`).
  - `eval "$decoded_dmi"` (line 195): `decoded_dmi` is explicitly `unset` (line 114), produced only by the embedded `awk` script on dom0 `sudo dmidecode` output with `|| exit` (line 194) and sound single-quote escaping (`shellquote`, lines 136-141).
  - `sudo lspci -nnvk` (line 104) and `sudo dmidecode` (line 111) take only static arguments; no `PATH`/`LD_*`/`QREXEC_*` smuggling across a guest boundary.
- **Found**: Clean for cross-boundary security.
  - *Non-security dom0-local CLI parsing bugs noted*:
    1. Lines 52-54: passing more than one non-option argument prints `ERROR:\tToo many non-option arguments` without `exit 1`, then shifts and accepts the final argument as `COPY2VM`.
    2. Lines 89-93: `if [[ "$#" -gt 0 ]]` runs after `while [ $# -gt 0 ]` has drained `$#` to `0`, so `--yaml-only <vm>` never triggers this mutual-exclusion error (dead code).

## f. Policy, authorization & state machine
- **Checked**:
  - Callers verified via `qubesidx.py callers` and `rg` across all repositories in `r43` and `r44`: only invoked by dom0 CLI users and `qubes-core-admin/tests/dispvm_perf.py:493`. Not reachable via qrexec policy, `qubesd` admin API, or any guest RPC.
  - `qvm-check -q -- "$1"` (line 43) verifies the target VM exists before assigning `COPY2VM`.
  - Hardware certification checks (`lines 229-264`) only set `CERTIFIED=yes|no` in the informational report.
  - `xl dmesg` parsing (`lines 196-204, 226-227, 290-302, 319-324`): even if a guest triggers Xen console messages that wrap the ring buffer, only hardcoded status strings (`HAP`, `HAP_VERBOSE`, `REMAP`) are affected.
- **Found**: Clean for cross-boundary security.
  - *Non-security dom0-local functional bugs noted*:
    1. Line 183: `if (brand == "O.E.M")` never matches because `FS=":"` preserves a leading space in `$2` (`" O.E.M"`), which is only trimmed later inside `shellquote()`.
    2. Line 200: `if ! [[ "$YAML_ONLY" ]]` is always false (`YAML_ONLY` is `"0"` or `"1"`, both non-empty), suppressing the incomplete `xl dmesg` warning.
    3. Line 244: NitroPad T430 branch duplicates `PRODUCT_VERSION = "ThinkPad X230"` from line 241 instead of checking `"ThinkPad T430"`.
    4. Lines 448, 453: `qvm-run` exit codes are not checked before line 458 announces `Qubes HCL Files are copied to: '$COPY2VM'`.

## g. Network & firewall
- **Checked**: Entire script (`qubes-hcl-report:1-473`).
- **Found**: Clean / N/A. Script does not configure, inspect, or alter nftables/iptables/routing/conntrack/DNS/vif+ rules (`NET` at line 212 only extracts PCI adapter lines from `lspci -nnvk`).

## h. Error paths & resource exhaustion
- **Checked**:
  - `set -uo pipefail` (line 20; `-e` not set).
  - Early exits (`|| exit` at lines 97, 100, 102, 103, 112, 113, 194, and `exit` at line 423) bypass cleanup (`rm -rf -- "$TEMP_DIR"`, lines 470-473), leaving `/tmp/HCL.XXXXXXXXXX` directories behind in dom0, but no untrusted qube can trigger `qubes-hcl-report` invocations.
  - Lines 106-110: NVMe loop uses `> "$TEMP_DIR/nvme"` instead of `>>`, overwriting prior drives on multi-NVMe systems (dom0-local functional bug).
  - Lines 448, 453: If a compromised `$COPY2VM` blocks `cat` without reading stdin, it stalls only the single interactive `qubes-hcl-report <AppVM>` invocation in the user's terminal (interruptible with Ctrl-C; no persistent DoS to dom0, `qubesd`, `qrexec-daemon`, or other qubes).
- **Found**: Clean for cross-boundary security.

## i. Historical QSB & duplicate check
- **Checked**:
  - Searched `/srv/lanes/qubeswave/history.tsv` (635 entries) and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-hcl-report`, `hcl`, `dmidecode`, `lspci`, `qvm-tools`, and `do_replace_chars`.
  - Cross-checked `/srv/lanes/qubeswave/trees/r44/qubes-core-admin/qvm-tools/qubes-hcl-report` (v2.6, 540 lines): the only difference from `r43` (v2.5, 473 lines) is boot-ID caching (`--no-cache`, `$CACHE_DIR/report.yaml`) for `--yaml-only` (commits `56b9eff1` and `d52335cc`); the core logic audited in `r43` is otherwise identical.
  - Checked `qubesidx.py similar r44:qubes-core-admin/qvm-tools/qubes-hcl-report:<script-main>` and `qubesidx.py query` on `qubes-hcl-report`, `dmidecode eval shellquote`, and `qvm-run pass-io filter-escape-chars`.
  - Verified against prior audit `ref/tracker/docs/audits/exp-u62-2026-12-15.md` confirming `qvm-run --filter-escape-chars` filters ESC/C1/non-ASCII bytes on both stdout and stderr via `libqrexec/replace.c:do_replace_chars`.
- **Found**: Zero historical QSBs, advisories, or open/closed submissions against `qubes-hcl-report`, and no cross-boundary security regressions in `r43` vs `r44`.
