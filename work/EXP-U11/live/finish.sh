#!/bin/bash
cd /root/e2e/EXP-U11
sleep 5
/root/e2e/L7/qw qvm-shutdown --wait --timeout 180 e2e-u11-win e2e-u11-snd
echo "$(date -u +%FT%TZ) end of lane tests: $(qvm-ls --raw-data --fields NAME,STATE | grep u11 | tr '\n' ' '); qubes kept (halted) for the verifier lane, with /etc/qubes/policy.d/29-e2e-u11.policy, which names only these two qubes. No dom0 package or global setting was changed; /root/e2e/LOCK was not needed." >> NOTES.txt
rm -f file-sender-stock.exe file-sender-patched.exe
tar czf /root/e2e/EXP-U11/live-logs.tgz --exclude=live-logs.tgz -C /root/e2e/EXP-U11 .
