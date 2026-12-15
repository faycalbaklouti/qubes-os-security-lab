#!/bin/bash
set -e
L=/srv/qubes-lab/runs/completion-20261212/EXP-U2-ver
mkdir -p $L/build $L/patches; cd $L/build
for r in qubes-app-linux-usb-proxy qubes-core-admin qubes-core-admin-client qubes-linux-utils qubes-core-admin-linux; do
  [ -d $r ] || git clone -q --no-hardlinks /srv/qubes-lab/repos/$r $r
  (cd $r && git fetch -q /srv/qubes-lab/repos/$r '+refs/remotes/origin/*:refs/remotes/origin/*' '+refs/tags/*:refs/tags/*' && git config user.name u2v && git config user.email u2v@localhost)
done
cd qubes-app-linux-usb-proxy; git log -1 --format='usb-proxy main %h' origin/main; git log -1 --format='v4.3.6 %h' v4.3.6; cd ..
cd qubes-core-admin; git log -1 --format='core-admin main %h' origin/main; git log -1 --format='v4.3.53 %h' v4.3.53; cd ..
cd qubes-core-admin-client; git log -1 --format='client main %h' origin/main; git log -1 --format='v4.3.36 %h' v4.3.36; cd ..
podman images | grep -E "l1-f41-build|builddeps-core-dom0"
