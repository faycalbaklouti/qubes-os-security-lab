#!/bin/bash
## Runs the real scripts of Whonix/anon-ws-disable-stacked-tor.
##
## Usage: anon_ws_harness.sh TREE
## TREE is a checkout of Whonix/anon-ws-disable-stacked-tor. HELPER_SCRIPTS_PATH
## is a checkout of Whonix/helper-scripts. Needs root and setpriv, because the
## unit runs a script as another user.

set -o nounset
HARNESS_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib.sh
source "${HARNESS_DIR}/lib.sh"
TREE="$(cd "$1" && pwd)"
enter_namespace "$@"

TOR_UID=1234
overlay /usr/libexec /usr/share /usr/bin /usr/sbin /usr/local/etc /etc /var/lib /run

echo "# state-files in the unit, with a symlink planted by debian-tor"
unit="${TREE}/usr/lib/systemd/system/anon-ws-disable-stacked-tor.service"
start_pre_user=debian-tor
if grep -q '^PermissionsStartOnly=true' "${unit}"; then
   start_pre_user=root
fi
mkdir -p /usr/share/anon-ws-disable-stacked-tor /run/tor /var/lib/tor
cp "${TREE}/usr/share/anon-ws-disable-stacked-tor/control.authcookie" /usr/share/anon-ws-disable-stacked-tor/
mkdir -p /usr/libexec/anon-ws-disable-stacked-tor
cp "${TREE}/usr/libexec/anon-ws-disable-stacked-tor/state-files" /usr/libexec/anon-ws-disable-stacked-tor/state-files
chown "${TOR_UID}:${TOR_UID}" /run/tor /var/lib/tor
chmod 2755 /run/tor
chmod 2700 /var/lib/tor
printf '%s\n' "root-secret" > /etc/sentinel
chmod 0600 /etc/sentinel
setpriv --reuid="${TOR_UID}" --regid="${TOR_UID}" --clear-groups \
   ln -s /etc/sentinel /var/lib/tor/control_auth_cookie
if [ "${start_pre_user}" = root ]; then
   /usr/libexec/anon-ws-disable-stacked-tor/state-files > /dev/null 2>&1
   state_rc=$?
else
   setpriv --reuid="${TOR_UID}" --regid="${TOR_UID}" --clear-groups \
      /usr/libexec/anon-ws-disable-stacked-tor/state-files > /dev/null 2>&1
   state_rc=$?
fi
check "the unit runs state-files as debian-tor (it ran as ${start_pre_user})" test "${start_pre_user}" = debian-tor
check "state-files succeeds" test "${state_rc}" -eq 0
check "the root-owned file behind the symlink is not overwritten" \
   test "$(cat /etc/sentinel)" = "root-secret"
check "the root-owned file behind the symlink keeps mode 0600" mode_is /etc/sentinel 600
check "the cookie files exist with mode 0640" \
   bash -c 'for f in /run/tor/control.authcookie /run/tor/control_auth_cookie /var/lib/tor/control_auth_cookie; do [ "$(stat -c %a "$f")" = 640 ] || exit 1; done'
check "the cookie in /var/lib/tor is a regular file with the cookie" \
   bash -c '[ ! -L /var/lib/tor/control_auth_cookie ] && cmp -s /var/lib/tor/control_auth_cookie /usr/share/anon-ws-disable-stacked-tor/control.authcookie'
check "the unit lets systemd create the folders it needs" \
   bash -c 'grep -q "^RuntimeDirectory=tor$" "$1" && grep -q "^StateDirectory=tor$" "$1"' _ "${unit}"

echo "# the generator at package build time"
export HELPER_SCRIPTS_PATH
ln -s "${HELPER_SCRIPTS_PATH}/usr/libexec/helper-scripts" /usr/libexec/helper-scripts
export PATH="${PATH}:${HELPER_SCRIPTS_PATH}/usr/bin"
stub safe-rm 'exec rm "$@"'
cp -a "${TREE}" "${WORK}/package"
mkdir -p /usr/local/etc/anon-ws-disable-stacked-tor.d
printf '%s\n' 'GATEWAY_IP=192.0.2.1' > /usr/local/etc/anon-ws-disable-stacked-tor.d/50_build_host.conf
"${WORK}/package/usr/libexec/anon-ws-disable-stacked-tor/systemd-unit-files-generator" > "${WORK}/generator.out" 2>&1 && generator_rc=0 || generator_rc=$?
[ "${generator_rc}" -eq 0 ] || tail -n 5 "${WORK}/generator.out" | sed 's/^/# /'
check "the generator succeeds" test "${generator_rc}" -eq 0
check "a drop-in of the build host does not reach the generated units" \
   bash -c '! grep -q "192.0.2.1" "$1"/usr/lib/systemd/system/anon-ws-disable-stacked-tor_autogen_*.service' _ "${WORK}/package"
mkdir -p "${WORK}/package/usr/local/etc/anon-ws-disable-stacked-tor.d"
printf '%s\n' 'GATEWAY_IP=192.0.2.2' > "${WORK}/package/usr/local/etc/anon-ws-disable-stacked-tor.d/50_package.conf"
"${WORK}/package/usr/libexec/anon-ws-disable-stacked-tor/systemd-unit-files-generator" > "${WORK}/generator.out" 2>&1 || true
check "a drop-in below the package root is used" \
   grep -q "192.0.2.2" "${WORK}/package/usr/lib/systemd/system/anon-ws-disable-stacked-tor_autogen_port_9050.service"

echo "# tor.anondist, the dummy tor"
rm /usr/libexec/helper-scripts
mkdir /usr/libexec/helper-scripts
cat > /usr/libexec/helper-scripts/light_sleep.bsh <<'EOF'
light_sleep() {
   local waited=0
   while [ "$(wc -l < "${WORK}/socat.log")" -lt "${SOCATS_EXPECTED}" ] && [ "${waited}" -lt 60 ]; do
      sleep 0.05
      waited=$((waited + 1))
   done
}
EOF
stub socat 'printf "%s\n" "$*" >> "${WORK}/socat.log"'
export WORK
run_wrapper() {
   : > "${WORK}/socat.log"
   rm -rf "${WORK}/data"
   printf '%b\n' "$1" > "${WORK}/torrc"
   SOCATS_EXPECTED="$2" "${TREE}/usr/bin/tor.anondist" -f "${WORK}/torrc" > "${WORK}/wrapper.out" 2>&1
}
run_wrapper "SocksPort 19050" 1
wrapper_rc=$?
check "a torrc without DataDirectory does not end the wrapper" test "${wrapper_rc}" -eq 0
check "socat gets the port of that torrc" \
   grep -q '^TCP-LISTEN:19050,fork,bind=127.0.0.1 ' "${WORK}/socat.log"
run_wrapper "# SocksPort 9050\n#ControlPort 9051\nDataDirectory ${WORK}/data\nSocksPort 19051" 1
check "only the uncommented SocksPort reaches socat" \
   bash -c '[ "$(wc -l < "$1")" = 1 ] && grep -q "^TCP-LISTEN:19051,fork," "$1"' _ "${WORK}/socat.log"
run_wrapper "DataDirectory ${WORK}/data\nControlPort 127.0.0.1:1234,bind=0.0.0.0" 1
check "a ControlPort with a comma never reaches socat" \
   bash -c '! grep -q "0.0.0.0" "$1"' _ "${WORK}/socat.log"
run_wrapper "DataDirectory ${WORK}/data\nControlSocket ${WORK}/control" 0
wrapper_rc=$?
check "ControlSocket without CookieAuthFile does not end the wrapper" test "${wrapper_rc}" -eq 0

echo "# the wrapper in /usr/sbin"
stub tor 'printf "%s\n" "$*"'
mv "${WORK}/bin/tor" /usr/bin/tor
sbin_out="$("${TREE}/usr/sbin/tor.anondist" --version -f /x 2>&1)"
check "/usr/sbin/tor.anondist passes its arguments on" test "${sbin_out}" = "--version -f /x"

finish
