#!/bin/bash
# K2 end-to-end run for the split-ssh agent filter on bare-metal Qubes OS 4.3.2.
# usage: ssh.sh <phase: main|filter>   (the matching qubes-split-ssh RPM must be installed in e2e-k2-tpl)
P=$1; D=/root/e2e/K2; T=e2e-k2-tpl
V=e2e-k2-vault; A=e2e-k2-a; B=e2e-k2-b; S=e2e-k2-sshd
POL=/etc/qubes/policy.d/30-e2e-k2.policy
exec > $D/ssh-$P.log 2>&1
u(){ timeout 180 qvm-run -p --no-gui $1 "$2" 2>&1; }
r(){ timeout 180 qvm-run -p --no-gui -u root $1 "$2" 2>&1; }
t(){ echo; echo "### $1"; }
cmd(){ echo "[$1]\$ $2"; u $1 "$2"; }
cleanup(){ echo; echo "## cleanup $(date -u)"; for q in $V $A $B $S; do qvm-kill $q >/dev/null 2>&1; done; sleep 2
  for q in $V $A $B $S; do qvm-remove -f $q >/dev/null 2>&1; done
  rm -f $POL; ls $POL 2>&1; qvm-ls --raw-list | grep -c '^e2e-k2-\(vault\|a\|b\|sshd\)$'; echo CLEANUP_DONE; }
trap cleanup EXIT
echo "## phase $P  $(date -u)"
echo "## dom0: $(cat /etc/qubes-release); $(rpm -q xen-hypervisor qubes-core-dom0 | tr '\n' ' ')"
for q in $V $A $B $S; do qvm-create --class AppVM --template $T --label red --property netvm= $q >/dev/null || exit 1; done
sh -c "cat > $POL" <<POLICY
qubes.SshAgent +work $A $V allow
qubes.SshAgent +work $B $V allow
qubes.ConnectTCP +22 $A $S allow
qubes.ConnectTCP +22 $B $S allow
qubes.ConnectTCP +2022 $B $S allow
POLICY
echo "## dom0 policy $POL:"; cat $POL
for q in $V $A $B $S; do timeout 300 qvm-start $q >/dev/null 2>&1 || echo "start $q failed"; done
echo "## packages (all four qubes use $T):"
u $V 'rpm -q qubes-split-ssh openssh-clients openssh-server softhsm socat python3; rpm -ql qubes-split-ssh | grep -E "filter|SshAgent"; tail -1 /etc/qubes-rpc/qubes.SshAgent'

# --- ssh server qube: sshd on 22 (host "target") and a second sshd on 2022 (host "other") with its own host key
r $S 'ssh-keygen -A >/dev/null; echo "MaxStartups 100" > /etc/ssh/sshd_config.d/50-k2.conf; ssh-keygen -q -t ed25519 -N "" -f /etc/ssh/other_host_key; systemctl start sshd && /usr/sbin/sshd -p 2022 -h /etc/ssh/other_host_key -o PidFile=/run/sshd-other.pid && echo "sshd up: $(ss -ltn | grep -cE ":(22|2022) ")"'
H1=$(r $S 'cut -d" " -f1,2 /etc/ssh/ssh_host_ed25519_key.pub'); H2=$(r $S 'cut -d" " -f1,2 /etc/ssh/other_host_key.pub')

# --- vault: three keys in agent "work"; id_dest is destination-constrained to "target" via .ssh-add-option
u $V 'mkdir -p ~/.ssh/identities.d/work && cd ~/.ssh/identities.d/work && ssh-keygen -q -t ed25519 -N "" -C vault-ed25519 -f id_ed && ssh-keygen -q -t rsa -b 3072 -N "" -C vault-rsa -f id_rsa && ssh-keygen -q -t ed25519 -N "" -C vault-dest-constrained -f id_dest && echo "-h target" > id_dest.ssh-add-option && echo "-t 3600" > id_rsa.ssh-add-option'
echo "target $H1" | u $V 'cat > ~/.ssh/known_hosts'
# softhsm token in the vault (for the PKCS#11 request test); the client never gets the PIN-protected key itself
r $V 'softhsm2-util --init-token --free --label k2tok --pin 1234 --so-pin 5678 >/dev/null && chmod 0755 /var/lib/softhsm && ssh-keygen -q -t rsa -b 2048 -m PKCS8 -N "" -f /root/tok.pem && softhsm2-util --import /root/tok.pem --token k2tok --label tokkey --id 01 --pin 1234 >/dev/null && chown -R user:user /var/lib/softhsm/tokens && ls /usr/lib64/pkcs11/libsofthsm2.so'
r $V 'systemctl start split-ssh-agent@work; sleep 3; systemctl is-active split-ssh-agent@work'
# start-agent cannot read .ssh-add-option files under SELinux (see selinux-ssh-add-option.log), so load the keys again as the vault user
RELOAD='split-ssh reload work 2>&1 | grep -v "^Identity added"'
cmd $V "$RELOAD"
cmd $V 'split-ssh list work'
PUBS=$(u $V 'cat ~/.ssh/identities.d/work/*.pub')
echo "$PUBS" | u $S 'mkdir -p -m 700 ~/.ssh && cat > ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys && echo "$(wc -l < ~/.ssh/authorized_keys) authorized keys"'

# --- clients A and B: forwarder to the vault, qubes.ConnectTCP to the ssh server
for c in $A $B; do
  r $c "echo $V > /rw/config/split-ssh-vault && echo work > /rw/config/split-ssh-default-agent && systemctl start split-ssh-forwarder@work && sleep 1 && systemctl is-active split-ssh-forwarder@work"
  u $c 'setsid -f qvm-connect-tcp 2222:e2e-k2-sshd:22 >/dev/null 2>&1; setsid -f qvm-connect-tcp 2223:e2e-k2-sshd:2022 >/dev/null 2>&1; sleep 1; mkdir -p -m 700 ~/.ssh'
  printf 'target %s\nother %s\n' "$H1" "$H2" | u $c 'cat > ~/.ssh/known_hosts'
  u $V 'cd ~/.ssh/identities.d/work && tar cf - *.pub' | u $c 'tar xf - -C ~/.ssh'
  u $c 'cat > ~/.ssh/config' <<'CFG'
Host *
  User user
  IdentityAgent ~/.split-ssh/work.sock
  IdentitiesOnly yes
  BatchMode yes
  StrictHostKeyChecking yes
  ConnectTimeout 20
Host target-*
  HostName 127.0.0.1
  Port 2222
  HostKeyAlias target
Host other-*
  HostName 127.0.0.1
  Port 2223
  HostKeyAlias other
Host *-ed
  IdentityFile ~/.ssh/id_ed
Host *-rsa
  IdentityFile ~/.ssh/id_rsa
Host *-dest
  IdentityFile ~/.ssh/id_dest
CFG
done
printf '#!/bin/sh\necho 1234\n' | u $A 'cat > ~/pin.sh && chmod +x ~/pin.sh'
printf '#!/bin/sh\necho lockpw\n' | u $A 'cat > ~/lockpw.sh && chmod +x ~/lockpw.sh'
AS='export SSH_AUTH_SOCK=$HOME/.split-ssh/work.sock;'
LOGIN='ssh target-ed "echo LOGIN-OK \$(hostname)" 2>&1; echo "ssh exit: $?"'

t "T1: client B lists the vault keys"
cmd $B "$AS ssh-add -l"
t "T2: client B real ssh login, ed25519 key"
cmd $B "$LOGIN"
t "T3: client B real ssh login, RSA key (loaded with -t 3600)"
cmd $B 'ssh target-rsa "echo LOGIN-OK \$(hostname)" 2>&1; echo "ssh exit: $?"'
t "T4: client B, destination-constrained key (ssh-add -h target), login to target"
cmd $B 'ssh target-dest "echo LOGIN-OK \$(hostname)" 2>&1; echo "ssh exit: $?"'
t "T5: client B, same constrained key, login to other (different host key) must be refused"
cmd $B 'ssh other-dest "echo LOGIN-OK \$(hostname)" 2>&1; echo "ssh exit: $?"'
t "T6: client B scp through the agent"
cmd $B 'head -c 100000 /dev/urandom > /tmp/blob && scp -q /tmp/blob target-ed:/tmp/blob && ssh target-ed sha256sum /tmp/blob | cut -c1-16; sha256sum /tmp/blob | cut -c1-16'
t "T7: client B, 8 parallel ssh logins"
cmd $B 'for i in $(seq 8); do ssh target-ed true & done; ok=0; for j in $(jobs -p); do wait $j && ok=$((ok+1)); done; echo "$ok/8 logins ok"'
t "T7b: client B, 20 parallel ssh logins (each login makes two qrexec calls)"
cmd $B 'for i in $(seq 20); do ssh target-ed true & done; ok=0; for j in $(jobs -p); do wait $j && ok=$((ok+1)); done; echo "$ok/20 logins ok"'

t "T8: client A adds its own key to the shared agent"
cmd $A "$AS ssh-keygen -q -t ed25519 -N '' -C key-from-client-A -f ~/own && ssh-add ~/own 2>&1; echo \"ssh-add exit: \$?\""
cmd $B "$AS ssh-add -l"
t "T9: client A asks the vault agent to load a PKCS#11 library (vault's /usr/lib64/pkcs11/libsofthsm2.so)"
cmd $A "$AS SSH_ASKPASS=\$HOME/pin.sh SSH_ASKPASS_REQUIRE=force DISPLAY=:0 ssh-add -s /usr/lib64/pkcs11/libsofthsm2.so 2>&1; echo \"ssh-add exit: \$?\""
cmd $B "$AS ssh-add -l"
cmd $V 'pgrep -a ssh-pkcs11-help || echo "no ssh-pkcs11-helper running in the vault"'

t "T10: client A removes all keys (ssh-add -D); then client B"
cmd $A "$AS ssh-add -D 2>&1; echo \"ssh-add exit: \$?\""
cmd $B "$AS ssh-add -l 2>&1"
cmd $B "$LOGIN"
r $V 'systemctl restart split-ssh-agent@work; sleep 3'; echo "(vault: split-ssh-agent@work restarted)"; cmd $V "$RELOAD"
t "T11: client A locks the agent (ssh-add -x); then client B"
cmd $A "$AS SSH_ASKPASS=\$HOME/lockpw.sh SSH_ASKPASS_REQUIRE=force DISPLAY=:0 ssh-add -x 2>&1; echo \"ssh-add exit: \$?\""
cmd $B "$AS ssh-add -l 2>&1"
cmd $B "$LOGIN"
r $V 'systemctl restart split-ssh-agent@work; sleep 3'; echo "(vault: split-ssh-agent@work restarted)"; cmd $V "$RELOAD"
t "T12: vault-side commands (direct socket, not through qubes.SshAgent)"
cmd $V 'split-ssh reload work 2>&1 | tail -3; split-ssh add work 2>&1 | tail -3; split-ssh list work'
cmd $B "$LOGIN"
t "T13: vault journal lines from qubes.SshAgent"
r $V 'journalctl -b --no-pager -o cat | grep -E "split-SSH|ssh-agent-filter|Traceback" | sort | uniq -c'
echo "## done $(date -u)"
