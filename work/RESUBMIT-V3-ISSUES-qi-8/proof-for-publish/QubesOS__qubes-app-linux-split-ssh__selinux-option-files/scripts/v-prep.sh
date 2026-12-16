# runs in the vault as user: three keys with option files (layout from the qubes-ansible-collections README) + one key without
set -e
mkdir -m 0700 -p ~/.ssh/identities.d/work
cd ~/.ssh/identities.d/work
ssh-keygen -q -t ed25519 -N '' -C confirm-each-use -f id_confirm
ssh-keygen -q -t ed25519 -N '' -C lifetime-30s -f id_life
ssh-keygen -q -t ed25519 -N '' -C only-github -f id_dest
ssh-keygen -q -t ed25519 -N '' -C no-options -f id_plain
echo '-c' > id_confirm.ssh-add-option
echo '-t 30' > id_life.ssh-add-option
echo '-h github.com' > id_dest.ssh-add-option
# GitHub's published ed25519 host key, so that "-h github.com" can be applied
echo "github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl" > ~/.ssh/known_hosts
ls -lZ ~/.ssh/identities.d/work
for k in id_confirm id_life id_dest; do echo "$k.ssh-add-option: $(cat $k.ssh-add-option)"; done
# boot hook, as written by the split_ssh Ansible role (roles/split_ssh/templates/rc-local-agents.j2)
sudo mkdir -p /rw/config/rc.local.d
printf '#!/bin/sh\nsystemctl --no-block restart split-ssh-agent@work.service\n' | sudo tee /rw/config/rc.local.d/30-split-ssh-vault.rc
sudo chmod 0755 /rw/config/rc.local.d/30-split-ssh-vault.rc
