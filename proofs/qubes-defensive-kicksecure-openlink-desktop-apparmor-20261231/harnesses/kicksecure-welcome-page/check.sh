#!/bin/bash
# Checks one checkout of kicksecure-welcome-page.
#
#   check.sh CHECKOUT
#
# Prints one PASS or FAIL line per check.

CHECKOUT="$(cd "$1" && pwd)"
PAGE="$CHECKOUT/usr/share/doc/homepage/kicksecure-welcome-page/kicksecure.html"

pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1"; [ -z "${2:-}" ] || echo "    $2"; }

plain="$(grep -c 'href="http://' "$PAGE")"
if [ "$plain" = 0 ]; then pass "no link of the page uses http://"; else fail "no link of the page uses http://" "$plain links"; fi

secure="$(grep -c 'href="https://www.kicksecure.com/wiki/Transparency"' "$PAGE")"
if [ "$secure" = 5 ]; then pass "all five transparency report links use https://"; else fail "all five transparency report links use https://" "$secure links"; fi
