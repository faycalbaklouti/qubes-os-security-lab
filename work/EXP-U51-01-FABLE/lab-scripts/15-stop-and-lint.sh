#!/bin/bash
date -u +%FT%TZ
pkill -f 31-arms.sh; pkill -f run-arms.sh; pkill -f gui-permissions-test.sh
for i in $(seq 1 40); do pgrep -f 'salt-call|qubesctl' > /dev/null || break; sleep 2; done
pgrep -af 'salt-call|qubesctl|gui-permissions|run-arms|31-arms' | grep -v 15-stop || echo "no test process left"
echo "== lint of the live include files, include-service mode"
qubes-policy-lint --include-service /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro; echo "exit code: $?"
qubes-policy-lint -i /etc/qubes/policy.d/include/admin-local-rwx; echo "exit code: $?"
echo "== lint of the whole policy directory files"
qubes-policy-lint /etc/qubes/policy.d/*.policy; echo "exit code: $?"
grep -n gui /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
date -u +%FT%TZ
