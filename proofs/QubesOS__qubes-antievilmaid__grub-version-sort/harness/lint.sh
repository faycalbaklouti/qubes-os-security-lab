#!/bin/sh
# lint.sh <checkout>: sh -n, shellcheck on the changed script (main and the fix) and the two CI shellcheck jobs,
# each command printed before its complete output.
cd "${1:?checkout}" || exit 1
run() {
    printf '$ %s\n' "$1"
    sh -c "$1" 2>&1
    rc=$?
    [ "$rc" -eq 0 ] || printf '[exit status %s]\n' "$rc"
}
run 'git rev-parse "HEAD^{tree}"'
run 'git log -1 --format=%s'
run 'shellcheck --version | sed -n 2p'
run 'sh -n etc/grub.d/19_linux_xen_tboot'
run 'git show c085d776:etc/grub.d/19_linux_xen_tboot | shellcheck -s sh -f gcc - | grep -o "SC[0-9]*" | sort | uniq -c'
run 'shellcheck -s sh -f gcc etc/grub.d/19_linux_xen_tboot | grep -o "SC[0-9]*" | sort | uniq -c'
run 'cd sbin/ && shellcheck -s bash * ../etc/anti-evil-maid.conf'
run 'cd 90anti-evil-maid/ && shellcheck -s bash anti-evil-maid-unseal ../sbin/anti-evil-maid-lib*'
