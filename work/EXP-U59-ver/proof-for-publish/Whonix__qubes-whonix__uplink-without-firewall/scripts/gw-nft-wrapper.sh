#!/bin/sh
# Fault injection, installed as /usr/local/sbin/nft (persistent /rw/usrlocal) in the throwaway gateway only.
# /rw/config/test-nft-fail-whonix: fail when any caller up the process tree is the Whonix firewall loader.
# /rw/config/test-nft-fail-all: fail for every caller (a broken nft for qubes-firewall and antispoof too).
if [ -e /rw/config/test-nft-fail-all ]; then
    echo "test: injected nft failure (all callers)" >&2
    exit 1
fi
if [ -e /rw/config/test-nft-fail-whonix ]; then
    p=$PPID
    i=0
    while [ "$i" -lt 8 ] && [ -n "$p" ] && [ "$p" -gt 1 ]; do
        c=$(tr '\0' ' ' < "/proc/$p/cmdline" 2>/dev/null)
        case "$c" in
            *enable-firewall*|*whonix_firewall*|*whonix-gateway-firewall*)
                echo "test: injected nft failure for whonix-firewall (caller: $c)" >&2
                exit 1
                ;;
        esac
        p=$(awk '/^PPid:/{print $2}' "/proc/$p/status" 2>/dev/null)
        i=$((i + 1))
    done
fi
exec /usr/sbin/nft "$@"
