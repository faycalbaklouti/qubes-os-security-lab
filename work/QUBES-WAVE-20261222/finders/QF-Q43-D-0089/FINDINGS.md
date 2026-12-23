No leads

## Summary of Bug-Class Sweep

All 473 lines of `qubes-core-admin/qvm-tools/qubes-hcl-report` (`<script-main>`, lines 20-473, tree `r43`) were audited in source order against the Qubes OS cross-boundary threat model. The script is a dom0-only CLI tool (`/usr/bin/qubes-hcl-report`) invoked interactively by the dom0 user or by `qubes-core-admin/tests/dispvm_perf.py:493`; `qubesidx.py callers` and repository-wide `rg` across `r43` and `r44` confirmed no guest, qrexec RPC, `qubesd` admin API, or GUI-daemon path invokes it.

Each bug-class sweep came back clean for cross-boundary security defects:

- **C memory & integer safety**: Pure Bash/awk script with no C code; downstream `libqrexec/replace.c:do_replace_chars` (used by `qvm-run --filter-escape-chars`) has no OOB access.
- **Shared memory & double-fetch**: No vchan/grant/SHM/QubesDB/XenStore reads; temporary files live inside a private `0700` `mktemp --tmpdir -d` directory in dom0.
- **Path, filename & filesystem safety**: `TEMP_DIR` is created atomically via `mktemp --tmpdir -d` and normalized against leading `-` (lines 100-101); `FILENAME` strips all non-alphanumeric characters from `BRAND`/`PRODUCT` (line 266); no untrusted qube controls any dom0 path.
- **Protocol framing & escaping**: Both cross-boundary `qvm-run` calls (lines 448, 453) pass `--filter-escape-chars` (which sets `-t -T` on `qrexec-client`, running `libqrexec/replace.c:do_replace_chars` on both stdout and stderr from `$COPY2VM`, blocking terminal escape sequences) and single-quote `escaped_filename` (line 443). `awk`'s `shellquote()` (lines 136-141) safely single-quotes all DMI fields before `eval "$decoded_dmi"` (line 195), and host SMBIOS/DMI tables are inside the dom0/firmware TCB.
- **Command & option injection**: All external invocations taking variable arguments use `--` terminators (`qvm-check` line 43, `awk` line 115, `cd` line 435, `qvm-run` lines 448/453, `rm` line 472) and proper double-quoting.
- **Policy, authorization & state machine**: Not exposed over qrexec or `qubesd`; `qvm-check` validates `COPY2VM`; `xl dmesg` is only matched with anchored `grep` patterns (lines 196, 226-227) producing hardcoded strings, so even guest-induced Xen ring-buffer wraparound causes no security impact.
- **Network & firewall**: Script does not touch network or firewall rules; `lspci -nnvk` only resolves PCI IDs via local `pci.ids` and kernel driver names.
- **Error paths & resource exhaustion**: A compromised `$COPY2VM` blocking `cat` on lines 448/453 can only stall that single interactive CLI invocation, not dom0 services or other qubes.
- **Historical QSB & duplicate / r44 check**: No QSBs, advisories, or submissions in `history.tsv` or `ref/tracker/` affect `qubes-hcl-report`. Comparing `r43` (v2.5) against `r44` (v2.6) shows only the addition of `--no-cache` / `$CACHE_DIR/report.yaml` boot-ID caching in `r44`, with no missing security fix in `r43`.

## Non-Security Dom0-Local Functional Bugs Noted (Out of Security Scope)

For completeness (per prompt guidance for clear functional/reliability bugs with no untrusted-qube trigger):
1. Lines 52-54: Extra non-option arguments print an error without exiting and fall through to accept the last argument as `COPY2VM`.
2. Lines 89-93: `if [[ "$#" -gt 0 ]]` after `while [ $# -gt 0 ]` is dead code (`$#` is always `0`), so `--yaml-only <vm>` does not error.
3. Lines 106-110: NVMe loop uses `>` instead of `>>`, overwriting earlier NVMe subsystems.
4. Line 183: `if (brand == "O.E.M")` never matches due to the leading space left by `FS = ":"` before `shellquote()` trims whitespace.
5. Line 200: `if ! [[ "$YAML_ONLY" ]]` is always false (`YAML_ONLY` is `"0"` or `"1"`), suppressing the incomplete `xl dmesg` warning.
6. Line 244: NitroPad T430 certification branch duplicates `PRODUCT_VERSION = "ThinkPad X230"` from line 241.
7. Lines 420-424: `--yaml-only` exits before line 470 cleanup, leaking `/tmp/HCL.XXXXXXXXXX` (likewise on early `|| exit` paths).
8. Lines 422, 426, 428: `echo -e` expands backslash sequences in interpolated hardware strings (`YAML_OUTPUT` does not require `-e`).
9. Lines 435-437: `cd -- "$TEMP_DIR"` lacks `|| exit` (with `set -e` off), and bare `cd` changes to `$HOME` rather than restoring `$OLDPWD`.
10. Lines 448, 453: `qvm-run` exit status is unchecked before line 458 reports copy success.
