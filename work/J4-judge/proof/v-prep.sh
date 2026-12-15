# runs in the vault as user: the documented key layout (qubes-ansible-collections README, "Handling keys")
set -e
mkdir -m 0700 -p ~/.ssh/identities.d/work
cd ~/.ssh/identities.d/work
ssh-keygen -q -t ed25519 -N '' -C confirm-each-use -f id_confirm
ssh-keygen -q -t ed25519 -N '' -C lifetime-30s -f id_life
ssh-keygen -q -t ed25519 -N '' -C only-github -f id_dest
echo '-c' > id_confirm.ssh-add-option
echo '-t 30' > id_life.ssh-add-option
echo '-h github.com' > id_dest.ssh-add-option
mkdir -p ~/pub; cp id_confirm.pub id_life.pub id_dest.pub ~/pub/
ls -lZ ~/.ssh/identities.d/work
# same boot hook as the split_ssh Ansible role writes (roles/split_ssh/templates/rc-local-agents.j2)
sudo mkdir -p /rw/config/rc.local.d
printf '#!/bin/sh\nsystemctl --no-block restart split-ssh-agent@work.service\n' | sudo tee /rw/config/rc.local.d/30-split-ssh-vault.rc
sudo chmod 0755 /rw/config/rc.local.d/30-split-ssh-vault.rc
