# runs in the CLIENT qube as user: what can a client do with the keys through qrexec (qubes.SshAgent+work)?
export SSH_AUTH_SOCK=$HOME/.split-ssh/work.sock
echo "client $(hostname), forwarder: $(systemctl is-active split-ssh-forwarder@work.service), now $(date -u +%T)"
echo "\$ ssh-add -l"; timeout 20 ssh-add -l
cd ~; echo hello > m; timeout 20 ssh-add -L > all.pub 2>/dev/null
for c in confirm-each-use lifetime-30s only-github; do
  rm -f m.sig k.pub; grep " $c\$" all.pub > k.pub
  if [ ! -s k.pub ]; then echo "key '$c': not offered by the agent"; continue; fi
  echo "\$ ssh-keygen -Y sign -f k.pub -n j4 m   # key '$c'"
  timeout 20 ssh-keygen -Y sign -f k.pub -n j4 m </dev/null 2>&1 | grep -v "No private key found"
  if [ -s m.sig ]; then echo "  => SIGNED for the client (m.sig written)"; else echo "  => refused (no m.sig)"; fi
done
