# EXP-U15-05: `remount-secure` `parse_options()` regressions break level 1, `--check` default level 3, and `/proc/cmdline` `remountsecure=N`

On upstream `Kicksecure/security-misc` `main`, three regressions in `remount-secure`'s `parse_options()` break explicit level 1 (`remount-secure 1` exits 1 with a syntax error), leave bare `remount-secure --check` auditing level 1 instead of level 3, and crash the `/proc/cmdline` `remountsecure=0|1|2|3` boot path unconditionally with `BASH_REMATCH[3]: unbound variable`.

## Affected versions and configuration

- Upstream: `Kicksecure/security-misc` `main` at `3e4f1daed7ed948a8f8736bf43e70fae9c16368c` (`usr/bin/remount-secure#security-misc-shared`, lines 92-210).
- Shipped Qubes OS 4.3.2 (`whonix-gateway-18`, verified read-only in `live-sys-whonix-readonly.txt`): `security-misc-shared 3:53.0-1` has the older pre-refactor `remount-secure` without `level_to_mount_options()` or `--check`, so this is a regression on upstream `main`.
- Configuration: functional / hardening-audit regression (no untrusted attacker boundary; `remount-secure.service` is disabled by default in `50-security-misc.preset`). Marked `tracker-only (code analysis, no user report)` per the qubes-devel steer (related open issue: `Kicksecure/security-misc#203`).

## Root cause

Three interacting defects in `parse_options()` / `level_to_mount_options()`:

1. **Level 1 never sets `parsed=true`:** `level_to_mount_options 1` prints `INFO: level 1/3 (low)` and leaves both `home_noexec_maybe` and `most_noexec_maybe` empty without setting `parsed='true'`. Control falls through to `/proc/cmdline` parsing and exits 1 with `ERROR: syntax error` (when `remountsecure` is absent from `/proc/cmdline`) or crashes in bug 3 (when `remountsecure=N` is present).
2. **`--check` prematurely sets `parsed=true` (dead code at lines 176-178):** The `--check)` case sets `parsed=true` at line 131, so `if [ "${parsed}" = 'false' ]; then if [ "${option_check}" = 'true' ]; then level_to_mount_options 3` is unreachable dead code. Bare `remount-secure --check` therefore audits level 1 (`noexec` disabled) instead of level 3.
3. **`BASH_REMATCH[3]` clobber crashes `/proc/cmdline` parsing:** Line 187 matches `remountsecure=([^ ]*)` into `BASH_REMATCH[3]`, then line 189 runs a second regex `[[ "${BASH_REMATCH[3]}" =~ ^(0|1|2|3)$ ]]`, which overwrites `BASH_REMATCH` with only indices 0 and 1. Line 190 then evaluates `level_to_mount_options "${BASH_REMATCH[3]}"` under `set -o nounset`, aborting with `line 190: BASH_REMATCH[3]: unbound variable` on every boot using `remountsecure=0|1|2|3`.

Additionally, the `INFO: using noexec ...` log lines ran before the fallback `if [ "${parsed}" = 'false' ]` block, printing `using noexec for all: no` even when the fallback selected level 3.

## Defensive reproduction and fix verification

Evidence tier: isolated Linux mount namespace (`unshare -m`) with scratch `NEWROOT` and bind-mounted fake `/proc/cmdline` (`finding-05/poc/repro_remount.sh`).

| Test case | Pre-fix (`3e4f1dae`) | Post-fix (`0001-...patch`) |
|---|---|---|
| `remount-secure 1` | `rc=1` (`ERROR: syntax error`), `/home` `NOT_MOUNTED` | `rc=0`, `/home` & `/tmp` mounted `nosuid,nodev` (no `noexec`) |
| `remount-secure --check` (no level) | Audited level 1 (`using noexec for all: no`) | Audited level 3 (`INFO: level 3/3 (high)`), flagged `/home` missing `noexec` |
| `remount-secure --check 1` | `rc=1` (nothing mounted by Test 1) | `rc=0`, `OK` for `/home` and `/tmp` (`nosuid,nodev`) |
| `remount-secure` (no args, no cmdline) | `rc=1` (`ERROR: syntax error`) | `rc=1` (`ERROR: syntax error`) |
| `remount-secure --force` with `/proc/cmdline` `remountsecure=2` | `rc=1` (`BASH_REMATCH[3]: unbound variable`) | `rc=0`, level 2 (`/tmp` `noexec`, `/home` without `noexec`) |
| `remount-secure 1 --force` with `/proc/cmdline` `remountsecure=2` | `rc=1` (`BASH_REMATCH[3]: unbound variable`) | `rc=0`, honored CLI level 1 (no `noexec`) |

The patch (`finding-05/patch/0001-remount-secure-fix-level-1-check-default-and-cmdline.patch`) sets `parsed='true'` inside `level_to_mount_options()`, removes the premature `parsed=true` from `--check`, copies `BASH_REMATCH[3]` to `cmdline_level` before the second `=~` match, and resolves defaults before logging mount options. `git apply --check`, `bash -n`, and `shellcheck -x` pass cleanly.

### Verbatim pre-fix output (`finding-05/poc/before.txt`)

```text
=== [PRE-FIX] Script: /srv/qubes-lab/runs/completion-20261212/EXP-U15/src/security-misc/usr/bin/remount-secure#security-misc-shared ===
--- Test 1: remount-secure 1 (rc=1) ---
INFO: level 1/3 (low)
INFO: using noexec for all: no
INFO: using noexec for most: no
ERROR: syntax error. use either:
  /tmp/remount-u15.93OZhV/home mount options: NOT_MOUNTED
  /tmp/remount-u15.93OZhV/tmp  mount options: NOT_MOUNTED
--- Test 2: remount-secure --check (no level -> must default to level 3/3) (rc=1) ---
INFO: dracut detected: yes - NEWROOT: '/tmp/remount-u15.93OZhV'
INFO: using noexec for all: no
INFO: using noexec for most: no
DEVIATION: '/tmp/remount-u15.93OZhV/boot' missing 'nosuid,nodev,noexec' (have: 'rw,relatime,mb_optimize_scan=0')
DEVIATION: '/tmp/remount-u15.93OZhV/boot/efi' missing 'nosuid,nodev,noexec' (have: 'rw,relatime,mb_optimize_scan=0')
DEVIATION: '/tmp/remount-u15.93OZhV/tmp' missing 'nosuid,nodev' (have: 'rw,relatime,mb_optimize_scan=0')
DEVIATION: '/tmp/remount-u15.93OZhV/var/tmp' missing 'nosuid,nodev' (have: 'rw,relatime,mb_optimize_scan=0')
DEVIATION: '/tmp/remount-u15.93OZhV/var/log' missing 'nosuid,nodev,noexec' (have: 'rw,relatime,mb_optimize_scan=0')
DEVIATION: '/tmp/remount-u15.93OZhV/var/cache' missing 'nosuid,nodev' (have: 'rw,relatime,mb_optimize_scan=0')
DEVIATION: '/tmp/remount-u15.93OZhV/var' missing 'nosuid,nodev' (have: 'rw,relatime,mb_optimize_scan=0')
--- Test 3: remount-secure --check 1 (rc=1) ---
INFO: dracut detected: yes - NEWROOT: '/tmp/remount-u15.93OZhV'
INFO: level 1/3 (low)
INFO: using noexec for all: no
INFO: using noexec for most: no
DEVIATION: '/tmp/remount-u15.93OZhV/boot' missing 'nosuid,nodev,noexec' (have: 'rw,relatime,mb_optimize_scan=0')
DEVIATION: '/tmp/remount-u15.93OZhV/boot/efi' missing 'nosuid,nodev,noexec' (have: 'rw,relatime,mb_optimize_scan=0')
DEVIATION: '/tmp/remount-u15.93OZhV/tmp' missing 'nosuid,nodev' (have: 'rw,relatime,mb_optimize_scan=0')
DEVIATION: '/tmp/remount-u15.93OZhV/var/tmp' missing 'nosuid,nodev' (have: 'rw,relatime,mb_optimize_scan=0')
--- Test 4: remount-secure (no args, no cmdline param) (rc=1) ---
ERROR: syntax error. use either:
--- Test 5: remount-secure --force with /proc/cmdline remountsecure=2 (rc=1) ---
INFO: using noexec for all: no
INFO: using noexec for most: no
/srv/qubes-lab/runs/completion-20261212/EXP-U15/src/security-misc/usr/bin/remount-secure#security-misc-shared: line 190: BASH_REMATCH[3]: unbound variable
  /tmp/remount-u15.93OZhV/home=NOT_MOUNTED
  /tmp/remount-u15.93OZhV/tmp =NOT_MOUNTED
--- Test 6: remount-secure 1 --force with /proc/cmdline remountsecure=2 (rc=1) ---
INFO: level 1/3 (low)
INFO: using noexec for all: no
INFO: using noexec for most: no
/srv/qubes-lab/runs/completion-20261212/EXP-U15/src/security-misc/usr/bin/remount-secure#security-misc-shared: line 190: BASH_REMATCH[3]: unbound variable
Summary: level1_ok=false check_default_is_lvl3=false check1_ok=false noarg_ok=true cmdline_lvl2_ok=false cli_overrides_cmdline_ok=false
RESULT: FAIL - remount-secure parse_options() failed!
```

### Verbatim post-fix output (`finding-05/poc/after.txt`)

```text
=== [POST-FIX] Script: /srv/qubes-lab/runs/completion-20261212/EXP-U15/work/patched/sm-f05/usr/bin/remount-secure#security-misc-shared ===
--- Test 1: remount-secure 1 (rc=0) ---
INFO: level 1/3 (low)
INFO: using noexec for all: no
INFO: using noexec for most: no
INFO: exit_code: 0
  /tmp/remount-u15.L0kyPQ/home mount options: rw,nosuid,nodev,relatime,mb_optimize_scan=0
  /tmp/remount-u15.L0kyPQ/tmp  mount options: rw,nosuid,nodev,relatime,mb_optimize_scan=0
--- Test 2: remount-secure --check (no level -> must default to level 3/3) (rc=1) ---
INFO: dracut detected: yes - NEWROOT: '/tmp/remount-u15.L0kyPQ'
INFO: level 3/3 (high)
INFO: using noexec for all: yes
OK: '/tmp/remount-u15.L0kyPQ/boot' has intended mount options ('nosuid,nodev,noexec')
OK: '/tmp/remount-u15.L0kyPQ/boot/efi' has intended mount options ('nosuid,nodev,noexec')
DEVIATION: '/tmp/remount-u15.L0kyPQ/tmp' missing 'noexec' (have: 'rw,nosuid,nodev,relatime,mb_optimize_scan=0')
DEVIATION: '/tmp/remount-u15.L0kyPQ/var/tmp' missing 'noexec' (have: 'rw,nosuid,nodev,relatime,mb_optimize_scan=0')
OK: '/tmp/remount-u15.L0kyPQ/var/log' has intended mount options ('nosuid,nodev,noexec')
DEVIATION: '/tmp/remount-u15.L0kyPQ/var/cache' missing 'noexec' (have: 'rw,nosuid,nodev,relatime,mb_optimize_scan=0')
OK: '/tmp/remount-u15.L0kyPQ/var' has intended mount options ('nosuid,nodev')
--- Test 3: remount-secure --check 1 (rc=0) ---
INFO: dracut detected: yes - NEWROOT: '/tmp/remount-u15.L0kyPQ'
INFO: level 1/3 (low)
INFO: using noexec for all: no
INFO: using noexec for most: no
OK: '/tmp/remount-u15.L0kyPQ/boot' has intended mount options ('nosuid,nodev,noexec')
OK: '/tmp/remount-u15.L0kyPQ/boot/efi' has intended mount options ('nosuid,nodev,noexec')
OK: '/tmp/remount-u15.L0kyPQ/tmp' has intended mount options ('nosuid,nodev')
OK: '/tmp/remount-u15.L0kyPQ/var/tmp' has intended mount options ('nosuid,nodev')
--- Test 4: remount-secure (no args, no cmdline param) (rc=1) ---
ERROR: syntax error. use either:
--- Test 5: remount-secure --force with /proc/cmdline remountsecure=2 (rc=0) ---
INFO: level 2/3 (medium)
INFO: using noexec for all: no
INFO: using noexec for most (not all): yes
INFO: exit_code: 0
  /tmp/remount-u15.L0kyPQ/home=rw,nosuid,nodev,relatime,mb_optimize_scan=0
  /tmp/remount-u15.L0kyPQ/tmp =rw,nosuid,nodev,noexec,relatime,mb_optimize_scan=0
--- Test 6: remount-secure 1 --force with /proc/cmdline remountsecure=2 (rc=0) ---
INFO: level 1/3 (low)
INFO: using noexec for all: no
INFO: using noexec for most: no
INFO: exit_code: 0
Summary: level1_ok=true check_default_is_lvl3=true check1_ok=true noarg_ok=true cmdline_lvl2_ok=true cli_overrides_cmdline_ok=true
RESULT: PASS - all 6 remount-secure option and /proc/cmdline checks passed.
```
