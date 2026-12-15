set -u
mkdir -p /root/adv20/files
tail -n 6 /root/adv20/setup-a.log | cut -c1-200
cd /root/adv20/files
# upstream qubes-core-admin TC_10_RemoteVM relay service, verbatim (qubes/tests/integ/misc.py)
cat > test.Relay <<'EOS'
#!/bin/sh

arg="$1"
target="${arg%%+*}"
target="${target%-remote}"
service="${arg#*+}"

exec qrexec-client-vm \
    --source-qube="$QREXEC_REMOTE_DOMAIN-remote" -- \
    "$target" "$service"
EOS
cat > test.Where <<'EOS'
#!/bin/sh
echo "ran-in=$(hostname) source-seen=$QREXEC_REMOTE_DOMAIN"
EOS
cat > test.WhoAmI <<'EOS'
#!/bin/sh
echo "ran-in=dom0 source-seen=$QREXEC_REMOTE_DOMAIN"
EOS
install -m 755 test.WhoAmI /etc/qubes-rpc/test.WhoAmI
push() { # vm file dest
  qvm-run -q -u root -p "$1" "mkdir -p /usr/local/etc/qubes-rpc && cat > $3 && chmod 755 $3" < "$2"
}
push a20-relay test.Relay /usr/local/etc/qubes-rpc/test.Relay
for q in a20-vault a20-drop a20-dvm; do push $q test.Where /usr/local/etc/qubes-rpc/test.Where; done
echo "--- installed"
for q in a20-relay a20-vault a20-drop; do echo "== $q"; qvm-run -q -p $q 'hostname; ls -la /usr/local/etc/qubes-rpc/; rpm -q qubes-core-qrexec qubes-core-agent socat openssh-clients openssh-server 2>&1'; done
qvm-run -q -p a20-relay 'cat /usr/local/etc/qubes-rpc/test.Relay'
qvm-shutdown --wait a20-dvm 2>/dev/null
qvm-ls --running --raw-data --fields NAME,STATE,MEMORY; xl info | grep free_memory
