#!/bin/bash
## Runs the real wrappers and helpers of Whonix/uwt with stand-ins for
## /usr/libexec/uwt/uwtwrapper, for the curl that probes the Tor proxy, and for
## the wait for Tor.
##
## Usage: uwt_harness.sh TREE
## TREE is a checkout of Whonix/uwt. HELPER_SCRIPTS_PATH is a checkout of
## Whonix/helper-scripts. Needs root and flock.

set -o nounset
HARNESS_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib.sh
source "${HARNESS_DIR}/lib.sh"
TREE="$(cd "$1" && pwd)"
enter_namespace "$@"

export HELPER_SCRIPTS_PATH
overlay /usr/libexec /etc
mkdir -p /usr/libexec/uwt /usr/libexec/helper-scripts
printf '%s\n' '#!/bin/bash' 'printf "%s\n" "$@" > "${WORK}/uwt.args"' \
   'printf "%s" "${UWT_DEV_PASSTHROUGH-unset}" > "${WORK}/uwt.passthrough"' > /usr/libexec/uwt/uwtwrapper
printf '%s\n' '#!/bin/bash' 'exit 0' > /usr/libexec/helper-scripts/try-wait-for-tor-service-running
chmod 0755 /usr/libexec/uwt/uwtwrapper /usr/libexec/helper-scripts/try-wait-for-tor-service-running
stub curl.anondist-orig 'exit "${PROBE_RC:-0}"'

## wrap TOOL ARGS...: runs the wrapper, rc in WRAP_RC, what it passed on in uwt.args
wrap() {
   local tool="$1"
   shift
   rm -f "${WORK}/uwt.args" "${WORK}/uwt.passthrough"
   "${TREE}/usr/bin/${tool}.anondist" "$@" > "${WORK}/wrap.out" 2>&1
   WRAP_RC=$?
}
passed_on() { [ -e "${WORK}/uwt.args" ]; }
has_arg() { grep -qxF -- "$1" "${WORK}/uwt.args"; }
has_arg_starting() { grep -q -- "^$1" "${WORK}/uwt.args"; }
not() { ! "$@"; }
isolated_by_wrapper() { has_arg_starting '--proxy-user' && has_arg_starting '<torS0X>'; }
dnf_isolated_by_wrapper() { has_arg_starting '--setopt=proxy_username=<torS0X>'; }

echo "# curl.anondist"
PROBE_RC=0 wrap curl https://example.org/
check "the wrapper passes on the proxy of Tor" has_arg 'socks5h://127.0.0.1:9050/'
check "the wrapper passes on a proxy user for isolation" isolated_by_wrapper

PROBE_RC=7 wrap curl https://example.org/
check "curl does not run when the Tor proxy does not answer" \
   bash -c '! test -e "$1" && [ "$2" -ne 0 ]' _ "${WORK}/uwt.args" "${WRAP_RC}"
PROBE_RC=7 UWT_ALLOW_NO_STREAM_ISOLATION=1 wrap curl https://example.org/
check "UWT_ALLOW_NO_STREAM_ISOLATION=1 still runs curl without the proxy" \
   bash -c 'test -e "$1" && ! grep -q "^--proxy" "$1" && [ "$2" -eq 0 ]' _ "${WORK}/uwt.args" "${WRAP_RC}"

PROBE_RC=0 wrap curl -xexample.net:1080 https://example.org/
check "a proxy given as -xHOST is left alone" not has_arg_starting '--proxy-user'
PROBE_RC=0 wrap curl --proxy=socks5h://example.net:1080 https://example.org/
check "a proxy given as an option with an equals sign is left alone" \
   not has_arg_starting '--proxy-user'
PROBE_RC=0 wrap curl --config=/nonexistent https://example.org/
check "an option with an equals sign for the config file is refused" \
   bash -c '! test -e "$1" && [ "$2" -ne 0 ]' _ "${WORK}/uwt.args" "${WRAP_RC}"
PROBE_RC=0 wrap curl -K/nonexistent https://example.org/
check "-KFILE is refused" \
   bash -c '! test -e "$1" && [ "$2" -ne 0 ]' _ "${WORK}/uwt.args" "${WRAP_RC}"
PROBE_RC=0 no_proxy='*,example.net' wrap curl https://example.org/
noproxy_list="$(grep -A1 -x -- '--noproxy' "${WORK}/uwt.args" | tail -n 1)"
check "a no_proxy of * does not reach the --noproxy list" \
   bash -c '[[ "$1" != *"*"* ]] && [[ "$1" == *example.net* ]]' _ "${noproxy_list}"
PROBE_RC=0 wrap curl -- -x
check "an argument after -- is not taken for an option" isolated_by_wrapper

echo "# dnf-3.anondist"
PROBE_RC=0 wrap dnf-3 install example
check "dnf gets the proxy settings of the wrapper" dnf_isolated_by_wrapper
PROBE_RC=7 wrap dnf-3 install example
check "dnf does not run when the Tor proxy does not answer" \
   bash -c '! test -e "$1" && [ "$2" -ne 0 ]' _ "${WORK}/uwt.args" "${WRAP_RC}"
PROBE_RC=7 UWT_ALLOW_NO_STREAM_ISOLATION=1 wrap dnf-3 install example
check "UWT_ALLOW_NO_STREAM_ISOLATION=1 still runs dnf without the proxy" \
   bash -c 'test -e "$1" && ! grep -q "^--setopt=proxy" "$1" && [ "$2" -eq 0 ]' _ "${WORK}/uwt.args" "${WRAP_RC}"
PROBE_RC=0 wrap dnf-3 --setopt proxy=socks5h://example.net:1080 install example
check "--setopt with the setting in the next word is left alone" \
   bash -c '! grep -q "^--setopt=proxy_username" "$1"' _ "${WORK}/uwt.args"
PROBE_RC=0 wrap dnf-3 --setopt=proxy_auth_method=basic install example
check "any setopt of a proxy setting is left alone" \
   bash -c '! grep -q "^--setopt=proxy_username" "$1"' _ "${WORK}/uwt.args"
PROBE_RC=0 wrap dnf-3 -c /nonexistent.conf install example
check "a config file may set a proxy, so the wrapper adds none" \
   bash -c '! grep -q "^--setopt=proxy_username" "$1"' _ "${WORK}/uwt.args"

echo "# uwt_settings_show"
mkdir -p /etc/uwt.d
cp "${TREE}"/etc/uwt.d/*.conf /etc/uwt.d/
printf '%s\n' 'uwtwrapper["/usr/bin/git"]="0"' > /etc/uwt.d/50_uwt_user.conf
"${TREE}/usr/bin/uwt_settings_show" > "${WORK}/settings.out" 2>&1
check "a per-application override does not print a syntax error" \
   not grep -q 'syntax error' "${WORK}/settings.out"
check "it still prints the state of uwt" grep -q '^uwt INFO' "${WORK}/settings.out"

echo "# time_privacy"
time_privacy() { "${TREE}/usr/bin/time_privacy" "$@"; }
time_privacy -d > "${WORK}/tp.out" 2>&1
tp_rc=$?
check "an option without a value ends with the usage, not an unbound variable" \
   bash -c '[ "$1" -ne 0 ] && ! grep -q "unbound variable" "$2" && grep -q "Usage" "$2"' _ "${tp_rc}" "${WORK}/tp.out"
time_privacy -f "${WORK}/history" not-a-command-of-this-system > "${WORK}/tp.out" 2>&1
tp_rc=$?
check "an argument that is not a command does not end the script" test "${tp_rc}" -eq 0
check "it prints a time" grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]+:[0-9]+:[0-9]+$' "${WORK}/tp.out"

rm -rf "${WORK}/history" "${WORK}/locked" "${WORK}/release"
mkdir -p "${WORK}/history"
(
   exec 8>> "${WORK}/history/lock"
   flock 8
   : > "${WORK}/locked"
   until [ -e "${WORK}/release" ]; do sleep 0.05; done
) &
holder=$!
for _ in $(seq 100); do
   [ -e "${WORK}/locked" ] && break
   sleep 0.05
done
time_privacy -f "${WORK}/history" -i 1 > "${WORK}/tp.out" 2>&1 &
caller=$!
waited_for_lock=yes
for _ in $(seq 20); do
   if ! kill -0 "${caller}" 2> /dev/null; then
      waited_for_lock=no
      break
   fi
   sleep 0.05
done
: > "${WORK}/release"
wait "${caller}" "${holder}"
check "a second call waits while another process holds the lock of the history" \
   test "${waited_for_lock}" = yes

finish
