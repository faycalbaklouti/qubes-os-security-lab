#!/bin/bash
cd /srv/qubes-lab/repos/qubes-core-admin || exit 1
echo "######## core-admin v4.3.53: qubes-rpc/qubes.GetDate"
git show v4.3.53:qubes-rpc/qubes.GetDate | grep -v '^#' | sed '/^$/d'
echo "######## core-admin v4.3.53: qvm-tools/qvm-sync-clock (non-comment)"
git show v4.3.53:qvm-tools/qvm-sync-clock | grep -v '^#' | sed '/^$/d' | head -80
echo "######## core-admin: policy lines for GetDate"
git grep -n "GetDate" v4.3.53 -- 'qubes-rpc-policy/*' '*.policy' | head
echo "######## main vs v4.3.53 diff for the two files"
git diff --stat v4.3.53 origin/main -- qubes-rpc/qubes.GetDate qvm-tools/qvm-sync-clock
cd /srv/qubes-lab/repos/qubes-core-qrexec
echo "######## qrexec v4.3.15: VCHAN_BUFFER_SIZE and ring sizes"
git grep -n "VCHAN_BUFFER_SIZE\|MAX_DATA_CHUNK\|MAX_QREXEC_COMMAND_LEN\|MAX_SERVICE_NAME_LEN" v4.3.15 -- '*.h' '*.c' | head -30
echo "######## qrexec v4.3.15: daemon params4 and the umask"
git grep -n "params4\|umask(" v4.3.15 -- daemon/qrexec-daemon.c
git show v4.3.15:daemon/qrexec-daemon.c | sed -n '170,190p'
echo "######## qrexec v4.3.15: handle_message_from_agent trigger_service3 part"
git show v4.3.15:daemon/qrexec-daemon.c | grep -n "MSG_TRIGGER_SERVICE3" | head
echo "######## qrexec v4.3.15 policy.d: RegisterArgument, GetDate"
git grep -n "RegisterArgument\|GetDate" v4.3.15 -- 'policy.d/*' '*.policy' | head
echo "######## qrexec v4.3.15: policy.RegisterArgument"
git show v4.3.15:qubes-rpc-dom0/policy.RegisterArgument | grep -v '^#' | sed '/^$/d'
echo "######## diff v4.3.15..main policy.RegisterArgument"
git diff v4.3.15 origin/main -- qubes-rpc-dom0/policy.RegisterArgument | head -60
