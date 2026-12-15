#!/bin/bash
set -euo pipefail
SCRIPT="$1"
LABEL="${2:-run}"

echo "=== [$LABEL] Script: $SCRIPT ==="

unshare -m bash -s "$SCRIPT" <<'INNER'
set -euo pipefail
SCRIPT="$1"
TMPD=$(mktemp -d /tmp/remount-u15.XXXXXX)
trap 'umount /proc/cmdline 2>/dev/null || true; for m in boot/efi boot var/tmp var/log var/cache var tmp usr home root srv media mnt opt etc; do umount -R -l "$TMPD/$m" 2>/dev/null || true; done; rm -rf "$TMPD" /run/remount-secure 2>/dev/null || true' EXIT

mkdir -p "$TMPD"/{boot/efi,tmp,var/tmp,var/log,var/cache,usr,home,root,srv,media,mnt,opt,etc}
rm -rf /run/remount-secure

# Test 1: remount-secure 1 with NEWROOT=$TMPD (documented level 1 = low: nosuid,nodev, no noexec)
rc1=0
out1=$(NEWROOT="$TMPD" bash "$SCRIPT" 1 2>&1) || rc1=$?
echo "--- Test 1: remount-secure 1 (rc=$rc1) ---"
printf '%s\n' "$out1" | grep -E 'level|syntax error|exit_code:|using noexec' | head -n 10

home_opts=$(findmnt --noheadings --output options -- "$TMPD/home" 2>/dev/null || echo 'NOT_MOUNTED')
tmp_opts=$(findmnt --noheadings --output options -- "$TMPD/tmp" 2>/dev/null || echo 'NOT_MOUNTED')
echo "  $TMPD/home mount options: $home_opts"
echo "  $TMPD/tmp  mount options: $tmp_opts"

# Test 2: remount-secure --check (no level -> must default to level 3/3 and detect missing noexec on /home & /tmp)
rc2=0
out2=$(NEWROOT="$TMPD" bash "$SCRIPT" --check 2>&1) || rc2=$?
echo "--- Test 2: remount-secure --check (no level -> must default to level 3/3) (rc=$rc2) ---"
printf '%s\n' "$out2" | grep -E 'level|using noexec|/home|/tmp' | head -n 10

# Test 3: remount-secure --check 1 (explicit level 1: /home and /tmp mounted at level 1 should be OK)
rc3=0
out3=$(NEWROOT="$TMPD" bash "$SCRIPT" --check 1 2>&1) || rc3=$?
echo "--- Test 3: remount-secure --check 1 (rc=$rc3) ---"
printf '%s\n' "$out3" | grep -E 'level|using noexec|/home|/tmp' | head -n 8

# Test 4: remount-secure with NO args and NO remountsecure= on /proc/cmdline -> must exit 1 with syntax error
rc4=0
out4=$(NEWROOT="$TMPD" bash "$SCRIPT" 2>&1) || rc4=$?
echo "--- Test 4: remount-secure (no args, no cmdline param) (rc=$rc4) ---"
printf '%s\n' "$out4" | grep -E 'syntax error' | head -n 5

# Test 5: /proc/cmdline remountsecure=2 with bare remount-secure (remount-secure.service boot path)
printf 'BOOT_IMAGE=/vmlinuz root=/dev/sda1 remountsecure=2\n' > "$TMPD/fake_cmdline"
mount --bind "$TMPD/fake_cmdline" /proc/cmdline
rm -rf /run/remount-secure
rc5=0
out5=$(NEWROOT="$TMPD" bash "$SCRIPT" --force 2>&1) || rc5=$?
echo "--- Test 5: remount-secure --force with /proc/cmdline remountsecure=2 (rc=$rc5) ---"
printf '%s\n' "$out5" | grep -E 'level|using noexec|unbound variable|syntax error|exit_code:' | head -n 10
home_opts5=$(findmnt --noheadings --output options -- "$TMPD/home" 2>/dev/null || echo 'NOT_MOUNTED')
tmp_opts5=$(findmnt --noheadings --output options -- "$TMPD/tmp" 2>/dev/null || echo 'NOT_MOUNTED')
echo "  $TMPD/home=$home_opts5"
echo "  $TMPD/tmp =$tmp_opts5"

# Test 6: CLI 'remount-secure 1 --force' MUST NOT be overridden by /proc/cmdline remountsecure=2
rm -rf /run/remount-secure
rc6=0
out6=$(NEWROOT="$TMPD" bash "$SCRIPT" 1 --force 2>&1) || rc6=$?
echo "--- Test 6: remount-secure 1 --force with /proc/cmdline remountsecure=2 (rc=$rc6) ---"
printf '%s\n' "$out6" | grep -E 'level|using noexec|unbound variable|syntax error|exit_code:' | head -n 10
umount /proc/cmdline

level1_ok=false
if [ "$rc1" -eq 0 ] && [[ ",$home_opts," == *,nosuid,* ]] && [[ ",$home_opts," == *,nodev,* ]] && [[ ",$home_opts," != *,noexec,* ]] && [[ ",$tmp_opts," != *,noexec,* ]]; then
  level1_ok=true
fi

check_default_is_lvl3=false
if printf '%s\n' "$out2" | grep -q 'INFO: level 3/3 (high)' && printf '%s\n' "$out2" | grep -q 'INFO: using noexec for all: yes' && printf '%s\n' "$out2" | grep -q "DEVIATION: '$TMPD/home' missing 'noexec'"; then
  check_default_is_lvl3=true
fi

check1_ok=false
if printf '%s\n' "$out3" | grep -q "OK: '$TMPD/home' has intended mount options ('nosuid,nodev')" && printf '%s\n' "$out3" | grep -q "OK: '$TMPD/tmp' has intended mount options ('nosuid,nodev')"; then
  check1_ok=true
fi

noarg_ok=false
if [ "$rc4" -ne 0 ] && printf '%s\n' "$out4" | grep -q 'ERROR: syntax error'; then
  noarg_ok=true
fi

cmdline_lvl2_ok=false
if [ "$rc5" -eq 0 ] && printf '%s\n' "$out5" | grep -q 'INFO: level 2/3 (medium)' && [[ ",$tmp_opts5," == *,noexec,* ]] && [[ ",$home_opts5," != *,noexec,* ]]; then
  cmdline_lvl2_ok=true
fi

cli_overrides_cmdline_ok=false
if [ "$rc6" -eq 0 ] && printf '%s\n' "$out6" | grep -q 'INFO: level 1/3 (low)' && printf '%s\n' "$out6" | grep -q 'INFO: using noexec for most: no'; then
  cli_overrides_cmdline_ok=true
fi

echo "Summary: level1_ok=$level1_ok check_default_is_lvl3=$check_default_is_lvl3 check1_ok=$check1_ok noarg_ok=$noarg_ok cmdline_lvl2_ok=$cmdline_lvl2_ok cli_overrides_cmdline_ok=$cli_overrides_cmdline_ok"
if [ "$level1_ok" = true ] && [ "$check_default_is_lvl3" = true ] && [ "$check1_ok" = true ] && [ "$noarg_ok" = true ] && [ "$cmdline_lvl2_ok" = true ] && [ "$cli_overrides_cmdline_ok" = true ]; then
  echo "RESULT: PASS - all 6 remount-secure option and /proc/cmdline checks passed."
  exit 0
else
  echo "RESULT: FAIL - remount-secure parse_options() failed!"
  exit 1
fi
INNER
