set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28

W=/root/completion-20261212/EXP-U28/backup; mkdir -p $W/out; cd $W
printf 'u28-backup-pass-1\n' > pass.txt
qvm-backup --yes --passphrase-file pass.txt --compress $W/out e2e-u28-bk 2>&1 | head -40; echo "[qvm-backup exit ${PIPESTATUS[0]}]"
ls -la out/

