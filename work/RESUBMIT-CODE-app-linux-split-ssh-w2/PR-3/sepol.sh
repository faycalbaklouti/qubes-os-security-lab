#!/bin/sh
# Source-level check (not a live test): query the Fedora 44 targeted policy as packaged.
set -e
dnf -y -q install selinux-policy-targeted setools-console >/dev/null 2>&1
. /etc/os-release; echo "$PRETTY_NAME; $(rpm -q selinux-policy-targeted setools-console | tr '\n' ' ')"
P=$(ls /etc/selinux/targeted/policy/policy.* | tail -1); echo "policy file: $P"
q() { echo; echo "\$ sesearch $*"; sesearch "$@" "$P" 2>&1 | sed 's/^/  /'; }
q -A -s init_t -t ssh_home_t -c file
q -A -s init_t -t ssh_home_t -c dir
q -A -s init_t -t ssh_home_t -c lnk_file
q -T -s init_t -t bin_t -c process
q -T -s init_t -t lib_t -c process
q -T -s init_t -t shell_exec_t -c process
q -A -s unconfined_service_t -t ssh_home_t -c file -p read
q -A -s unconfined_service_t -t lib_t -c file -p entrypoint
echo; echo "\$ default file contexts"
grep -E '^/usr/lib(\(|/|\\)' /etc/selinux/targeted/contexts/files/file_contexts | grep -E '^/usr/lib\(/\.\*\)\?|^/usr/libexec\(/\.\*\)\?' | head
grep -E 'identities|/\\.ssh' /etc/selinux/targeted/contexts/files/file_contexts.homedirs /etc/selinux/targeted/contexts/files/file_contexts 2>/dev/null | head -5
