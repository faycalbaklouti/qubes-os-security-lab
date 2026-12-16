#!/bin/bash
# dom0: why signing with the ed25519 key fails through split-gpg2 (stock vault).
set -u
v=sg2-vault-stock c=sg2-client
echo "== diag $(date -u +%FT%TZ), boot_id $(cat /proc/sys/kernel/random/boot_id)"
qvm-start -q "$v" 2>/dev/null; qvm-start -q $c 2>/dev/null
echo "$v: $(qvm-run -q --pass-io "$v" 'rpm -q split-gpg2')"
echo "--- local signing in the vault, without split-gpg2"
qvm-run -q --pass-io "$v" 'echo hi > /tmp/l.txt; gpg -q --batch --yes -u default@example.org --detach-sign -o /tmp/l.sig /tmp/l.txt; echo "local sign exit=$?"; gpg --verify /tmp/l.sig /tmp/l.txt 2>&1 | grep -E "Good|BAD"'
qvm-run -q --pass-io "$v" 'printf "debug_log = /home/user/sg2-debug.log\n" >> ~/.config/qubes-split-gpg2/qubes-split-gpg2.conf; rm -f ~/sg2-debug.log; echo yes > ~/sg2-answer'
qvm-run -q --pass-io $c "echo SPLIT_GPG2_SERVER_DOMAIN=$v > ~/.config/split-gpg2-rc; systemctl --user restart split-gpg2-client.service; sleep 1; gpg --batch --yes -u default@example.org --detach-sign -o ~/d.sig ~/m.txt; echo \"client sign exit=\$?\""
echo "--- vault debug log (commands and agent answers)"
qvm-run -q --pass-io "$v" 'grep -a -E "(C >>>|A >>>|C <<<|A <<<).*(SIGKEY|SETKEY|HAVEKEY|KEYINFO|PKSIGN|SETHASH|ERR|OPTION)" ~/sg2-debug.log | cut -c1-160 | head -40'
qvm-run -q --pass-io "$v" 'sed -i "/^debug_log/d" ~/.config/qubes-split-gpg2/qubes-split-gpg2.conf; echo no > ~/sg2-answer'
qvm-shutdown -q --wait $c "$v"
echo "== diag done $(date -u +%FT%TZ)"
