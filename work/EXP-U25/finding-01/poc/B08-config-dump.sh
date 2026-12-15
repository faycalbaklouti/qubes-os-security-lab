qvm-shutdown --wait e2e-u25-bq 2>/dev/null; qvm-remove -f e2e-u25-bq2 2>/dev/null; qvm-run -p -u root sys-net 'dd if=/rw/u25/pv.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo RESTORED' 2>&1
bash /root/u25/bin/dom0-config-dump.sh
