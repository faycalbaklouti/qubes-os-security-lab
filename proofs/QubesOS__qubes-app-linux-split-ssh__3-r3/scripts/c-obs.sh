# Runs in the client qube as user: what can the client do with each key through qrexec (qubes.SshAgent+work)?
export SSH_AUTH_SOCK=$HOME/.split-ssh/work.sock
echo "client: forwarder $(systemctl is-active split-ssh-forwarder@work.service), now $(date -u +%T)"
echo "\$ ssh-add -l"; timeout 120 ssh-add -l
cd ~; echo hello > m; timeout 120 ssh-add -L > all.pub 2>/dev/null
for c in confirm-each-use lifetime-60s only-github linked-options no-options; do
  rm -f m.sig k.pub; grep " $c\$" all.pub > k.pub
  if [ ! -s k.pub ]; then echo "key '$c': not offered by the agent"; continue; fi
  echo "\$ ssh-keygen -Y sign -f k.pub -n test m   # key '$c'"
  timeout 120 ssh-keygen -Y sign -f k.pub -n test m </dev/null 2>&1 | grep -v "No private key found"
  if [ -s m.sig ]; then echo "  => SIGNED for the client"; else echo "  => refused"; fi
done
