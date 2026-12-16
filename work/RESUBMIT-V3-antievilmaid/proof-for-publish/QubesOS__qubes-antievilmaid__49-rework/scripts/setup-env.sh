#!/bin/bash
# Build the throwaway AEM test environment: container with QEMU + swtpm, Fedora 41 cloud image, cloud-init seed.
set -euxo pipefail
E=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-antievilmaid/e2e
mkdir -p $E/seed $E/rpms
cd $E
cp /srv/qubes-lab/runs/completion-20261212/P-fix-prs/aemvm/Containerfile .
podman build -q -t localhost/rv3-aemvm:f44 -f Containerfile .
IMG=Fedora-Cloud-Base-Generic-41-1.4.x86_64.qcow2
BASE=https://archives.fedoraproject.org/pub/archive/fedora/linux/releases/41/Cloud/x86_64/images
[ -e $IMG ] || curl -sSfLO $BASE/$IMG
curl -sSfL $BASE/Fedora-Cloud-41-1.4-x86_64-CHECKSUM -o CHECKSUM
grep "$IMG" CHECKSUM | grep SHA256 | sed -E 's/^SHA256 \((.*)\) = (.*)$/\2  \1/' | sha256sum -c -
[ -e id_vm ] || ssh-keygen -q -t ed25519 -N '' -C rv3-aem-e2e -f id_vm
printf 'instance-id: rv3-aem-e2e\nlocal-hostname: aem-e2e\n' > seed/meta-data
printf '#cloud-config\ndisable_root: false\nusers:\n  - name: root\n    lock_passwd: false\n    ssh_authorized_keys:\n      - %s\nssh_pwauth: false\n' "$(cat id_vm.pub)" > seed/user-data
podman run --rm -v $E:$E:Z -w $E localhost/rv3-aemvm:f44 bash -c "
  xorriso -as mkisofs -quiet -o seed.iso -V cidata -J -r seed &&
  qemu-img create -q -f qcow2 -b $IMG -F qcow2 sys0.qcow2 20G &&
  qemu-img create -q -f qcow2 luksroot.qcow2 20G"
R43=https://yum.qubes-os.org/r4.3/current/host/fc41/rpm
cd rpms
for p in anti-evil-maid-4.2.1-1.fc41.noarch.rpm tpm-extra-4.2.1-1.fc41.x86_64.rpm trousers-changer-4.2.2-1.fc41.noarch.rpm scrypt-1.3.3-1.fc41.x86_64.rpm; do [ -e $p ] || curl -sSfO $R43/$p; done
curl -sSfL https://keys.qubes-os.org/keys/qubes-release-4.3-signing-key.asc -o qubes-4.3.asc
sha256sum *.rpm
echo SETUP-DONE
