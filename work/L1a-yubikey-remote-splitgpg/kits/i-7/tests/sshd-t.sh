#!/bin/bash
# Runs inside fedora:41 as root. Applies the given dom0_sshd_hardening()
# (extracted from the script under test) and prints what sshd will use.
set -e
ssh-keygen -A -q
sudo() { [ "$1" = --non-interactive ] && shift; "$@"; }
eval "$(sed -n "/^dom0_sshd_hardening() {/,/^}/p" "$1")"
echo "before: $(/usr/sbin/sshd -T | grep -E "^(passwordauthentication|kbdinteractiveauthentication|usepam) " | tr "\n" " ")"
dom0_sshd_hardening
echo "after:  $(/usr/sbin/sshd -T | grep -E "^(passwordauthentication|kbdinteractiveauthentication|usepam) " | tr "\n" " ")"
grep -rn "PasswordAuthentication\|KbdInteractiveAuthentication" /etc/ssh/sshd_config /etc/ssh/sshd_config.d/ | grep -v ":#.*  " || true
