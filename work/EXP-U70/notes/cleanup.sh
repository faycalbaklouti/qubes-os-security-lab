#!/bin/bash
set -u
L=/srv/qubes-lab/runs/completion-20261212/EXP-U70
cd $L/vm && ./vm-stop.sh
pgrep -af 'qemu-system-x86_64 -name exp-u70' || echo "no lane qemu left"
cd /srv/qubes-lab/forks/linux-next
git worktree remove --force $L/build/linux 2>&1 | tail -1
git worktree remove --force $L/build/linux-fix 2>&1 | tail -1
git worktree prune
git worktree list | grep -c EXP-U70 || true
sudo -n rm -rf $L/build
sudo -n rm -rf $L/vm/rootfs $L/vm/initrd
rm -f $L/vm/rootfs.img $L/vm/guest-initrd.cpio.gz $L/vm/dom0-bzImage-tip $L/vm/dom0-bzImage-fix $L/vm/xen-4.19.6-9.elf $L/vm/qemu.pid $L/vm/lab_key $L/vm/lab_key.pub
cd $L/harness && rm -f pvioreq evtfd_stress gntshare dmabuf_test memhog *.o *.ko *.mod *.mod.c .*.cmd modules.order Module.symvers && rm -rf .tmp_versions
sudo -n podman rmi localhost/exp-u70-rootfs localhost/exp-u70-kbuild 2>&1 | tail -2
sudo -n podman images --format '{{.Repository}}' | grep -c exp-u70 || true
du -sh $L
ls $L $L/vm $L/harness
