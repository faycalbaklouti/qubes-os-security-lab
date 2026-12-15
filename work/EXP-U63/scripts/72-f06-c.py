import sys, time
sys.path.insert(0, '/root/u63')
from u63lib import *
LOG, S1, S2 = 'logvm', 'work', 'sndr2'
POLICY = '/etc/qubes/policy.d/30-u63-qubes-log.policy'
header('EXP-U63 finding 06 part C: journal unit of qubes.Log entries, relative file path, then cleanup')
guest(LOG, 's=$(cat /tmp/l5start); echo "entries from sndr2 in the journal since the flood: $(journalctl --since @$s -o cat SYSLOG_IDENTIFIER=qubes.Log\\(sndr2\\) | wc -l)"; journalctl --since @$s -o verbose SYSLOG_IDENTIFIER=qubes.Log\\(work\\) -n 1 | grep -E "_SYSTEMD_(UNIT|SLICE|USER_UNIT|SESSION)|_UID=|SYSLOG_IDENTIFIER"; journalctl --since @$s -o verbose SYSLOG_IDENTIFIER=qubes.Log\\(sndr2\\) -n 1 | grep -E "_SYSTEMD_(UNIT|SLICE|USER_UNIT|SESSION)" || echo "(no sndr2 entry to inspect)"; journalctl --since @$s --no-pager -o short-iso _COMM=systemd-journal | grep -i -E "suppress|rate" | tail -5; journalctl --since @$s --no-pager -o short-iso | grep -i "Suppressed" | tail -5', user='root', timeout=120)
run(f'qvm-features {LOG} vm-config.log-backend file://relative.log')
print(guest_call(S1, LOG, 'qubes.Log', stdin='relative path test line\n'))
guest(LOG, 'ls -la /home/user/relative.log 2>&1; cat /home/user/relative.log 2>&1 | head -3; ls -la /proc/self/cwd', user='user')
run(f'rm -f {POLICY}; ls /etc/qubes/policy.d/')
pol('qubes.Log', S1, LOG)
for vm in (LOG, S2, S1):
    shutdown(vm)
run(f'qvm-remove -f {LOG} {S2}', timeout=300)
run('qvm-ls --raw-data --fields NAME,STATE,CLASS')
