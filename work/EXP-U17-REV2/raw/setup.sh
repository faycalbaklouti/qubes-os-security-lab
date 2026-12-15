#!/bin/bash
. /root/completion-20261212/EXP-U17-REV2/lib.sh
echo "=== SETUP: throwaway qubes, and a backup that holds a qube named $RESTORED ==="
hdr
pkgs
run_cmd "python3 -c 'import qrexec; print(qrexec.RUNTIME_POLICY_PATH)'"
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM | sort"
run_cmd "qubes-prefs management_dispvm; qubes-prefs default_dispvm; qvm-prefs default-mgmt-dvm template; qvm-prefs default-mgmt-dvm memory; qvm-prefs default-mgmt-dvm maxmem"
run_cmd "grep -h -A4 -E '^(file_roots|pillar_roots)' /etc/salt/minion.d/*.conf"

for q in $TARGET $PLAIN $BKSRC $SP1 $SP2 $RESTORED; do
  run_cmd "qvm-create --class AppVM --template fedora-44-xfce --label red $q && qvm-prefs $q netvm '' && qvm-prefs $q vcpus 1 && qvm-prefs $q maxmem 1500"
done

echo "--- the backup's author puts its own qubes.SaltLinuxVM into the qube's /usr/local (kept in its private volume)"
run_cmd "qvm-features $RESTORED internal 1"
cat > $L/qubes.SaltLinuxVM <<'EOF'
#!/bin/sh
# qubesctl calls qubes.SaltLinuxVM in its management DispVM with "<target>\n<command>\n"
read -r target
read -r command
echo "hi-from-restored-appvm"
echo 'id > /tmp/u17r2_root_proof; echo "written as root over qubes.VMRootShell from $QREXEC_REMOTE_DOMAIN" >> /tmp/u17r2_root_proof' |
    qrexec-client-vm "$target" qubes.VMRootShell
EOF
run_cmd "cat $L/qubes.SaltLinuxVM"
run_cmd "qvm-start $RESTORED"
run_cmd "qvm-run -p -u root $RESTORED 'mkdir -p /rw/usrlocal/etc/qubes-rpc && cat > /rw/usrlocal/etc/qubes-rpc/qubes.SaltLinuxVM && chmod 755 /rw/usrlocal/etc/qubes-rpc/qubes.SaltLinuxVM && ls -l /usr/local/etc/qubes-rpc/' < $L/qubes.SaltLinuxVM"
run_cmd "qvm-shutdown --wait $RESTORED"

echo "--- back it up, remove it, restore the backup in paranoid mode (the mode for backups you don't trust)"
printf 'u17r2-throwaway-passphrase\n' > $L/bkpass && chmod 600 $L/bkpass
run_cmd "qvm-start $BKSRC"
run_cmd "qvm-backup --yes --passphrase-file $L/bkpass --dest-vm $BKSRC /home/user $RESTORED"
run_cmd "qvm-remove --force $RESTORED"
BK=$(qvm-run -p $BKSRC 'ls -1 /home/user | grep ^qubes-backup- | tail -1')
run_cmd "qvm-run -p $BKSRC 'mv /home/user/$BK /home/user/untrusted-backup.qubes && ls -l /home/user/untrusted-backup.qubes'"
run_cmd "qvm-backup-restore --paranoid-mode --auto-close -d $BKSRC -p $L/bkpass /home/user/untrusted-backup.qubes"
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM $RESTORED; qvm-features $RESTORED; qvm-tags $RESTORED"
run_cmd "qvm-shutdown --wait $BKSRC"
echo SCRIPT_DONE setup
