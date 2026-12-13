#!/bin/bash
# End-to-end test for QubesOS/qubes-issues#10688 (Ctrl+Alt+L opens the logout dialog instead of locking)
# Private nested Qubes OS 4.3.2 lab "if9" on lab host (QEMU/KVM, KSM on at L0). Keys and screenshots go through QMP.
set -u
OUT=${OUT:-/srv/qubes-lab/runs/IF9/proof-10688}
QMP="/srv/e2e/scripts/qmp.py if9"
mkdir -p $OUT/screens
exec > >(tee $OUT/e2e.log) 2>&1
ts() { date -u +%FT%TZ; }
d0() { printf '%s\n' "$*" | timeout 150 /srv/e2e/if9/d0 'bash -s'; }
keys() { local j="" k; for k in "$@"; do j="$j{\"type\":\"qcode\",\"data\":\"$k\"},"; done; $QMP cmd "{\"execute\":\"send-key\",\"arguments\":{\"keys\":[${j%,}]}}" >/dev/null; echo "$(ts) keys pressed together: $*"; }
typepw() { $QMP type 'qubeslab\n' >/dev/null; echo "$(ts) typed the user's password and Enter"; }
shot() { $QMP screendump $OUT/screens/$1.ppm >/dev/null && python3 -c "from PIL import Image; Image.open('$OUT/screens/$1.ppm').save('$OUT/screens/$1.png')" && rm -f $OUT/screens/$1.ppm; echo "$(ts) full-screen capture: screens/$1.png"; }
saver() { echo "$(ts) $(d0 /root/if9/h saver)"; }
wait_for() { local i; for i in $(seq 1 $2); do d0 "$1" >/dev/null 2>&1 && return 0; sleep 1; done; echo "$(ts) WARNING: timed out waiting for: $1"; return 1; }
relogin() {
  d0 /root/if9/h logout; wait_for "/root/if9/h at_greeter" 90 && echo "$(ts) logged out, greeter shown"
  [ "${2:-}" = fresh ] && d0 /root/if9/h fresh_profile
  sleep 3; typepw
  wait_for "/root/if9/h session_up $1" 120 && sleep 6 && echo "$(ts) logged in again; update-xfce-config step: $(d0 cat /home/user/.config/qubes-xfce-config-update)"
}
ctrl_alt_l() { keys ctrl alt l; sleep 3; shot "$1"; saver; }
unlock() { keys shift; sleep 2; [ -n "${1:-}" ] && shot "$1"; typepw; sleep 3; saver; }
step() { echo; echo "=== $* ($(ts))"; }

step "Environment"
echo "L0 host $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run): nested lab, KSM on at L0"
d0 /root/if9/h versions
d0 'cd /root/if9/rpms && sha256sum *.rpm'

step "1. Stock xfce4-settings-qubes from the Qubes R4.3 repo, fresh user profile"
d0 /root/if9/h install stock-xfce4-settings-qubes-4.2.5-1.fc41.noarch.rpm --oldpackage
d0 /root/if9/h verify; d0 /root/if9/h pkg
relogin 2 fresh
d0 /root/if9/h shortcuts
ctrl_alt_l 1-stock-ctrl-alt-l
keys esc; sleep 2

step "2. Build of main (ca3b66e, the PR base)"
d0 /root/if9/h install xfce4-settings-qubes-4.2.5-1.0.if9base.fc41.noarch.rpm; d0 /root/if9/h pkg
relogin 3
d0 /root/if9/h shortcuts
ctrl_alt_l 2-main-ctrl-alt-l
keys esc; sleep 2

step "3. Build of the fix (2649e04), same user profile as before"
d0 /root/if9/h install xfce4-settings-qubes-4.2.5-1.1.if9fix.fc41.noarch.rpm; d0 /root/if9/h pkg
relogin 4
d0 /root/if9/h shortcuts
ctrl_alt_l 3-fix-ctrl-alt-l
unlock 3-fix-unlock-prompt

step "4. Regression checks on the fix build"
echo "Ctrl+Alt+Delete still locks:"; keys ctrl alt delete; sleep 3; saver; unlock
echo "The logout dialog still opens from xfce4-session-logout (panel action):"; d0 '(/root/if9/u xfce4-session-logout &); sleep 2'; sleep 1; shot 4-fix-logout-dialog; keys esc; sleep 2
echo "Super+M still opens the Qubes app menu:"; keys meta_l m; sleep 3; shot 4-fix-super-m; keys esc; sleep 2
echo "update-xfce-config keeps a binding the user changed:"; d0 /root/if9/h migration

step "5. Build of the fix, fresh user profile (new install)"
relogin 4 fresh
d0 /root/if9/h shortcuts
ctrl_alt_l 5-fix-fresh-ctrl-alt-l
unlock

step "6. Restore the stock package"
d0 /root/if9/h install stock-xfce4-settings-qubes-4.2.5-1.fc41.noarch.rpm --oldpackage
d0 /root/if9/h verify
relogin 2 fresh
echo "E2E_DONE $(ts)"
