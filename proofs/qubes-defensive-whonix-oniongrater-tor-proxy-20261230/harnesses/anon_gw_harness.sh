#!/bin/bash
## Runs the real scripts of Whonix/anon-gw-anonymizer-config with stand-ins for
## systemctl, sudo, qubesdb-read, basez, setcap, getcap and tshark.
##
## Usage: anon_gw_harness.sh TREE
## TREE is a checkout of Whonix/anon-gw-anonymizer-config. HELPER_SCRIPTS_PATH
## is a checkout of Whonix/helper-scripts. Needs root, openssl, base32.

set -o nounset
HARNESS_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib.sh
source "${HARNESS_DIR}/lib.sh"
TREE="$(cd "$1" && pwd)"
enter_namespace "$@"

export HELPER_SCRIPTS_PATH
overlay /usr/libexec /usr/share /etc
ln -s "${HELPER_SCRIPTS_PATH}/usr/libexec/helper-scripts" /usr/libexec/helper-scripts
export PATH="${PATH}:${HELPER_SCRIPTS_PATH}/usr/bin"

stub systemctl 'exit 0'
stub sudo 'while [ "${1:-}" = "--non-interactive" ] || [ "${1:-}" = "-u" ]; do
   if [ "$1" = "-u" ]; then shift; fi
   shift
done
exec "$@"'
stub safe-rm 'exec rm "$@"'
stub basez 'case "$*" in
   "--base64pem --decode") exec base64 --decode ;;
   "--base32") exec base32 -w0 ;;
esac
exit 1'

QUBES_STUB='printf "%s\n" "10.137.0.7"'

run_autogen() {
   env tor_user=root tor_group=root hsname=test \
      hsdir="${WORK}/tor/test" torconfdir="${WORK}/torrc.d" \
      tor_autogen_root_folder="${WORK}/autogen" \
      tor_autogen_hs_folder="${WORK}/autogen/test" \
      sleep_seconds_after_reload=0 \
      "$@" "${TREE}/usr/bin/anon-auth-autogen" > "${WORK}/autogen.out" 2>&1
}

prepare_autogen() {
   rm -rf "${WORK}/tor" "${WORK}/torrc.d" "${WORK}/autogen"
   mkdir -p "${WORK}/tor/test" "${WORK}/torrc.d"
   printf '%s\n' "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.onion" > "${WORK}/tor/test/hostname"
}

echo "# anon-auth-autogen on Qubes without ip"
stub qubesdb-read "${QUBES_STUB}"
prepare_autogen
umask 022
run_autogen && autogen_rc=0 || autogen_rc=$?
check "it stops with an error when ip is not set" test "${autogen_rc}" -ne 0
check "it names ip in the error" grep -q 'ip' "${WORK}/autogen.out"
check "no HiddenServicePort points at the address of the gateway itself" \
   bash -c '! grep -rqs "10.137.0.7" "$1"' _ "${WORK}/torrc.d"
rm -f "${WORK}/bin/qubesdb-read"

echo "# anon-auth-autogen with ip"
prepare_autogen
spy tee mkdir cp
umask 022
run_autogen ip=10.137.0.100 && autogen_rc=0 || autogen_rc=$?
check "it succeeds with ip set" test "${autogen_rc}" -eq 0
check "HiddenServicePort uses the given address" \
   grep -rq 'HiddenServicePort 80 10.137.0.100:80' "${WORK}/torrc.d"
key_calls="$(grep -E "${WORK}/autogen" "${SPY_LOG}" | grep -cv 'umask=0077' || true)"
check "every tee, mkdir and cp that creates a key or its folder runs with umask 077" \
   test "${key_calls}" -eq 0
check "the key folder is 0700" mode_is "${WORK}/autogen" 700
check "the folder of the service is 0700" mode_is "${WORK}/autogen/test" 700
check "the private keys and the auth_private file are 0600" \
   bash -c 'for f in "$1"/test/*_private_key.* "$1"/test/*.auth_private; do [ "$(stat -c %a "$f")" = 600 ] || exit 1; done' _ "${WORK}/autogen"
check "the file for Tor to read is not wider than 0644" \
   bash -c '[ "$(stat -c %a "$1"/43_test_hs_autogen.conf)" -le 644 ] && [ "$(stat -c %a "$1"/43_test_hs_autogen.conf)" -ge 644 ]' _ "${WORK}/torrc.d"

echo "# anon-server-to-client-install"
rm -rf "${WORK}/torrc.d" "${WORK}/var-lib-tor"
mkdir -p "${WORK}/torrc.d" "${WORK}/var-lib-tor"
printf '%s\n' "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa.onion:descriptor:x25519:KEY" > "${WORK}/1.auth_private"
spy cp install mkdir chmod chown
umask 022
env tor_user=root tor_group=root client=1 sourcefile="${WORK}/1.auth_private" \
   torconfdir="${WORK}/torrc.d" tor_dir="${WORK}/var-lib-tor" \
   "${TREE}/usr/bin/anon-server-to-client-install" > "${WORK}/install.out" 2>&1 && install_rc=0 || install_rc=$?
check "it succeeds" test "${install_rc}" -eq 0
copy_calls="$(grep -E "^(cp|install) .*${WORK}/var-lib-tor" "${SPY_LOG}" | grep -cv 'umask=0077' || true)"
check "the key is copied with umask 077" test "${copy_calls}" -eq 0
check "the folder of the key is 0700" mode_is "${WORK}/var-lib-tor/authdir" 700
check "the key is 0600" mode_is "${WORK}/var-lib-tor/authdir/1.auth_private" 600
check "the file for Tor to read keeps mode 0644" mode_is "${WORK}/torrc.d/43_clientonionauthdir.conf" 644

echo "# anon-gw-leaktest"
stub tshark 'exit 0'
stub str_replace 'exit 0'
leaktest() {
   : > "${WORK}/setcap.log"
   stub getcap "[ -z '$1' ] || printf '%s\n' '$1'; exit 0"
   stub setcap 'printf "%s\n" "$*" >> '"${WORK}/setcap.log"
   "${TREE}/usr/bin/anon-gw-leaktest" > /dev/null 2>&1 || true
}
leaktest ''
check "dumpcap has no capabilities after the run, as before it" \
   test "$(tail -n 1 "${WORK}/setcap.log")" = "-r /usr/bin/dumpcap"
leaktest '/usr/bin/dumpcap cap_net_admin=ep'
check "the capabilities of dumpcap are restored after the run" \
   test "$(tail -n 1 "${WORK}/setcap.log")" = "cap_net_admin=ep /usr/bin/dumpcap"

echo "# AppArmor profile of Tor"
profile="${TREE}/etc/apparmor.d/local/system_tor.anondist"
check "Tor only reads /etc/torrc.d/*" \
   bash -c 'grep -E "^[[:space:]]*/etc/torrc.d/\* " "$1" | grep -qE " r,$"' _ "${profile}"
check "Tor only reads /usr/local/etc/torrc.d/*" \
   bash -c 'grep -E "^[[:space:]]*/usr/local/etc/torrc.d/\* " "$1" | grep -qE " r,$"' _ "${profile}"

echo "# anon-verify and torrc-parser"
rm -f "${WORK}/bin/qubesdb-read"
mkdir -p /usr/libexec/anon-gw-anonymizer-config /usr/libexec/msgcollector /usr/share/tor /etc/tor /etc/torrc.d
cp "${TREE}/usr/libexec/anon-gw-anonymizer-config/torrc-parser" /usr/libexec/anon-gw-anonymizer-config/torrc-parser
printf '%s\n' '#!/bin/bash' 'printf "%s\n" "$1"' > /usr/libexec/msgcollector/br_add.py
chmod 0755 /usr/libexec/msgcollector/br_add.py
printf '%s\n' 'SocksPort 9050' > /usr/share/tor/tor-service-defaults-torrc
printf '%s\n' '# %include /nonexistent/comment' '%include /etc/torrc.d/*.conf' > /etc/tor/torrc
printf '%s\n' 'ControlPort 9051' > /etc/torrc.d/60_user.conf
stub leaprun 'printf "%s\n" "Configuration was valid"; exit 0'
rm -f "${TMPDIR}"/tmp.*
"${TREE}/usr/bin/anon-verify" > "${WORK}/verify.out" 2>&1 || true
check "anon-verify lists the defaults torrc, the torrc and the torrc.d file" \
   bash -c 'grep -q "^/usr/share/tor/tor-service-defaults-torrc$" "$1" && grep -q "^/etc/tor/torrc$" "$1" && grep -q "^/etc/torrc.d/60_user.conf$" "$1"' _ "${WORK}/verify.out"
check "anon-verify reports no invalid file system object" \
   bash -c '! grep -q "invalid file system object" "$1"' _ "${WORK}/verify.out"
check "a comment with %include is not followed" \
   bash -c '! grep -q "nonexistent" "$1"' _ "${WORK}/verify.out"
check "anon-verify leaves no temporary file" \
   bash -c 'ls "$1"/tmp.* >/dev/null 2>&1 && exit 1; exit 0' _ "${TMPDIR}"

finish
