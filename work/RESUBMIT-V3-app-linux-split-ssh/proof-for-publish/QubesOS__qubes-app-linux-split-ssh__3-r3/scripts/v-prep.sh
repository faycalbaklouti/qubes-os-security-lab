# Runs in the vault as user. Key layout from the qubes-ansible-collections README: one directory per agent,
# options in <key>.ssh-add-option. Five keys: three with an option file, one whose option file is a link, one without.
set -e
mkdir -m 0700 -p ~/.ssh/identities.d/work
cd ~/.ssh/identities.d/work
for c in confirm-each-use:id_confirm lifetime-60s:id_life only-github:id_dest linked-options:id_link no-options:id_plain; do
  ssh-keygen -q -t ed25519 -N '' -C "${c%%:*}" -f "${c#*:}"
done
echo '-c' > id_confirm.ssh-add-option
echo '-t 60' > id_life.ssh-add-option
echo '-h github.com' > id_dest.ssh-add-option
echo '-c' > confirm-options
ln -s confirm-options id_link.ssh-add-option
# GitHub's published ed25519 host key, so that "-h github.com" can be applied
echo "github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl" > ~/.ssh/known_hosts
ls -l ~/.ssh/identities.d/work | sed 's/^/  /'
for k in id_confirm id_life id_dest id_link; do echo "$k.ssh-add-option: $(cat $k.ssh-add-option)"; done
# boot hook, as written by the split_ssh Ansible role (roles/split_ssh/templates/rc-local-agents.j2)
sudo mkdir -p /rw/config/rc.local.d
printf '#!/bin/sh\nsystemctl --no-block restart split-ssh-agent@work.service\n' | sudo tee /rw/config/rc.local.d/30-split-ssh-vault.rc
sudo chmod 0755 /rw/config/rc.local.d/30-split-ssh-vault.rc
