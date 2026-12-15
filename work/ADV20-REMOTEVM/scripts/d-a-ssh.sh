qvm-check -q air-drop 2>/dev/null || qvm-create --class RemoteVM --label red --property relayvm=a20-relay --property transport_rpc=qubesair.SSHProxy air-drop
qvm-prefs sys-firewall maxmem 800
bash /root/adv20/run/setup-a-ssh.sh 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIzAbEd2tq/ORWBXvNxY5wkJh1TMx9ApIbjYhRLxUGc6' 2>&1
echo "--- relay: installed test.Relay hash (upstream extract: 1d4cf8f3af0b5ad28e3c5bbe00e0c8f7ac6def2ead117e89787679a2c4887777)"
qvm-run -q -p --no-gui a20-relay 'sha256sum /usr/local/etc/qubes-rpc/test.Relay /usr/local/etc/qubes-rpc/qubesair.SSHProxy' < /dev/null
