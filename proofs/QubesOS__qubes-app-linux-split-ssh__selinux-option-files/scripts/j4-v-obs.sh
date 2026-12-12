# runs in the vault as user: what does the agent hold, and does it honour the per-key options?
export SSH_AUTH_SOCK=/run/split-ssh/work.sock
echo "getenforce: $(getenforce); service: $(systemctl is-active split-ssh-agent@work.service) since $(systemctl show -p ActiveEnterTimestamp --value split-ssh-agent@work.service); now $(date -u +%T)"
ps -eo label,user,args | grep -E "start-agent|ssh-agent" | grep -v grep
echo "\$ split-ssh list work"; split-ssh list work
cd ~; echo hello > m
for k in confirm life dest; do
  rm -f m.sig
  echo "\$ ssh-keygen -Y sign -f pub/id_$k.pub -n j4 m   # option file: $(cat ~/.ssh/identities.d/work/id_$k.ssh-add-option)"
  timeout 20 ssh-keygen -Y sign -f pub/id_$k.pub -n j4 m </dev/null 2>&1 | grep -v "No private key found"
  if [ -s m.sig ]; then echo "  => SIGNED (m.sig written)"; else echo "  => refused (no m.sig)"; fi
done
