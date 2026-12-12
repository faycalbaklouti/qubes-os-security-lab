#!/bin/bash
# K2 end-to-end run for the split-ssh agent filter on bare-metal Qubes OS 4.3.2.
# usage: ssh.sh <phase: main|filter>   (the matching qubes-split-ssh RPM must be installed in e2e-k2-tpl)
P=$1; D=/root/e2e/K2; T=e2e-k2-tpl
V=e2e-k2-vault; A=e2e-k2-a; B=e2e-k2-b; S=e2e-k2-sshd
POL=/etc/qubes/policy.d/30-e2e-k2.policy
exec > $D/ab-$P.log 2>&1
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

# ---- A/B in the same qubes: swap only the vault's /etc/qubes-rpc/qubes.SshAgent between upstream main (socat) and the filter
printf '%s\n' 'exec socat - "UNIX-CONNECT:$sock"' | r $V 'head -n -1 /etc/qubes-rpc/qubes.SshAgent > /root/agent.stock; cat >> /root/agent.stock; cp /etc/qubes-rpc/qubes.SshAgent /root/agent.filter; sed "s/^ALLOWED_EXTENSIONS = .*/ALLOWED_EXTENSIONS = set()/" /usr/lib/split-ssh/ssh-agent-filter > /root/filter-nobind; chmod 755 /root/filter-nobind; head -n -1 /etc/qubes-rpc/qubes.SshAgent > /root/agent.nobind; echo "exec /root/filter-nobind \"\$sock\"" >> /root/agent.nobind; chmod 755 /root/agent.*; diff /root/agent.stock /root/agent.filter; diff /usr/lib/split-ssh/ssh-agent-filter /root/filter-nobind'
swap(){ r $V "install -m 755 /root/agent.$1 /etc/qubes-rpc/qubes.SshAgent && echo \"vault qubes.SshAgent -> $1: \$(tail -1 /etc/qubes-rpc/qubes.SshAgent)\""; }
t "AB1: destination-constrained key with the filter WITHOUT the session-bind extension (patch 1 only), to show why patch 2 is needed"
swap nobind
cmd $B 'ssh target-dest "echo LOGIN-OK \$(hostname)" 2>&1; echo "ssh exit: $?"'
cmd $B 'ssh other-dest "echo LOGIN-OK \$(hostname)" 2>&1; echo "ssh exit: $?"'
for m in stock filter; do
  swap $m
  cmd $B 'ssh other-dest "echo LOGIN-OK \$(hostname)" 2>&1; echo "ssh exit: $?"'
done
t "AB2: 20 parallel logins and 10 sequential logins, alternating stock/filter, 3 rounds each"
for round in 1 2 3; do for m in stock filter; do
  swap $m >/dev/null
  res=$(u $B 'for i in $(seq 20); do ssh target-ed true 2>/dev/null & done; ok=0; for j in $(jobs -p); do wait $j && ok=$((ok+1)); done; s=$(date +%s.%N); for i in $(seq 10); do ssh target-ed true || echo FAIL; done; e=$(date +%s.%N); echo "parallel $ok/20 ok; 10 sequential logins $(echo "$e - $s" | bc 2>/dev/null || python3 -c "print(round($e-$s,2))") s"')
  echo "round $round $m: $res"
done; done
swap filter
echo "## done $(date -u)"
