#!/bin/sh
set -u
L=u56x
sh /srv/e2e/u56x/boot-u56x.sh || { echo BUNDLE-ABORTED; exit 3; }
sh /srv/e2e/u56x/u56x-ssh-setup.sh | tail -6
F=/srv/e2e/$L/vm/mux/ssh_config
scp -q -F $F /srv/e2e/u56x/collect-bundle.sh dom0:/root/
ssh -F $F dom0 'sh /root/collect-bundle.sh 2>&1 | tail -40'
scp -q -F $F dom0:/root/e2e-exp-u56-bundle.tgz /srv/e2e/u56x/
ls -la /srv/e2e/u56x/e2e-exp-u56-bundle.tgz
sh /srv/e2e/u56x/u56x-stop.sh | tail -3
echo BUNDLE-SCRIPT-END
