set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28
qvm-shutdown --wait --timeout 200 mytcp-service mytcp-service-bis 2>&1 | tail -2; xl info | grep free_memory
