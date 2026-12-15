#!/bin/bash
# Finding 02: does a login-shell su ("su -l", PAM service su-l) skip the "group sudo only" rule of wheel-security-misc?
# Run as root inside a Whonix 18 qube. usage: t02.sh
PW='u15-Test-pw-7'
echo "vm=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) debian=$(cat /etc/debian_version)"
dpkg-query -W -f='${Package} ${Version}\n' security-misc-shared util-linux libpam-modules
sha256sum /usr/libexec/security-misc/pam_only_if_su; grep -n 'PAM_SERVICE' /usr/libexec/security-misc/pam_only_if_su | tail -1
echo "--- PAM configuration"
grep -n -E "pam_only_if_su|pam_wheel" /etc/pam.d/common-auth
echo "/etc/pam.d/su-l: $(grep -v '^#' /etc/pam.d/su-l | tr -s '\t ' ' ' | paste -sd';')"
echo "--- the helper on its own (exit 1 = apply pam_wheel, exit 0 = skip it)"
for s in su su-l login sudo; do PAM_SERVICE=$s /usr/libexec/security-misc/pam_only_if_su >/dev/null 2>&1; echo "PAM_SERVICE=$s -> exit $?"; done
echo "--- accounts"
id u15target >/dev/null 2>&1 || useradd -m -s /bin/bash u15target
id u15admin >/dev/null 2>&1 || useradd -m -s /bin/bash -G sudo u15admin
printf '%s\n' "u15target:$PW" "u15admin:$PW" | chpasswd
id user; id u15target; id u15admin
echo "--- su binary: $(ls -l /usr/bin/su | cut -c1-60); statoverride: $(dpkg-statoverride --list /usr/bin/su 2>&1)"
try() {
  local who=$1; shift
  local out rc
  local t0=$SECONDS
  out=$(printf '%s\n' "$PW" | timeout ${T02_LIMIT:-20} runuser -u "$who" -- su "$@" 2>&1); rc=$?
  echo "as $who: su $* -> exit $rc after $((SECONDS - t0)) s: $(printf '%s' "$out" | tr '\n' ' ' | cut -c1-150)"
}
if ! runuser -u user -- test -x /usr/bin/su; then
  echo "--- default state: user cannot run su at all"
  try user u15target -c id
  try user -l u15target -c id
  echo "--- opt-in: allow su again, as /usr/lib/permission-hardener.d/30_default.conf suggests (exactwhitelist)"
  mkdir -p /etc/permission-hardener.d
  printf '%s\n' '/usr/bin/su exactwhitelist' > /etc/permission-hardener.d/20_u15_su.conf
  permission-hardener enable > /run/u15/out/ph.log 2>&1; echo "permission-hardener enable: exit $?"
  if ! runuser -u user -- test -x /usr/bin/su; then
    permission-hardener disable /usr/bin/su >> /run/u15/out/ph.log 2>&1; echo "permission-hardener disable /usr/bin/su: exit $?"
  fi
  echo "su binary now: $(ls -l /usr/bin/su | cut -c1-60)"
fi
J0=$(date +%s)
echo "--- user (not in group sudo), knows u15target's password"
try user u15target -c id
try user -l u15target -c id
try user - u15target -c id
echo "--- u15admin (in group sudo): must keep working"
try u15admin u15target -c id
try u15admin -l u15target -c id
echo "--- pam_wheel in the journal"
journalctl --no-pager -q --since "@$J0" 2>/dev/null | grep -E "pam_wheel|pam_unix\(su" | sed -E 's/^[A-Za-z]+ +[0-9]+ [0-9:]+ [^ ]+ //' | cut -c1-170 | head -12
