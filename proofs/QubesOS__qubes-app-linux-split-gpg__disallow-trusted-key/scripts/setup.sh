#!/bin/bash
# One-time setup in dom0: one template per build (clones of fedora-44-xfce),
# the three throwaway qubes without network, their qrexec policy, the third
# party's key and signed message (made in client B's own keyring), sops and
# git in client B, and the stock client binary in client A.
set -eu
cd /root/e2e/SG11398B; . ./lib.sh
header
for arm in stock fix revert; do
    t=$(tpl $arm)
    qvm-clone --quiet fedora-44-xfce "$t"
    qvm-start --quiet "$t"
    qvm-run -q -u root -p "$t" 'cat > /tmp/split.rpm' < rpms/qubes-gpg-split-2.0.89-1.sg11398$arm.fc44.x86_64.rpm
    qvm-run -q -u root -p "$t" 'cat > /tmp/git.rpm' < rpms/git-core.rpm
    qvm-run -q -u root -p "$t" 'rpm -Uvh --oldpackage /tmp/split.rpm /tmp/git.rpm >/dev/null && rm /tmp/split.rpm /tmp/git.rpm && rpm -q qubes-gpg-split git-core'
    qvm-shutdown --wait --quiet "$t"
done
for q in "$V" "$A" "$B"; do
    qvm-create --quiet --class AppVM --template "$(tpl stock)" --label red --prop netvm= "$q"
done
cat > /etc/qubes/policy.d/29-e2e-sg11398.policy <<P
# SG11398 end-to-end test (throwaway qubes); removed after the test
qubes.Gpg * $A @default allow target=$V
qubes.Gpg * $B @default allow target=$V
qubes.Gpg * $A $V allow
qubes.Gpg * $B $V allow
P
qvm-start --quiet "$V" "$A" "$B"
for q in "$A" "$B"; do qvm-run -q -u root -p "$q" "echo $V > /rw/config/gpg-split-domain"; done
qvm-run -q -p "$B" 'bash -s' <<'S'
set -e
mkdir -m 700 ~/tp
gpg --homedir ~/tp --batch --pinentry-mode loopback --passphrase '' --quick-gen-key 'Third Party <third@e2e.test>' default default never 2>/dev/null
echo "release v1.0 is good" | gpg --homedir ~/tp --batch --clearsign > ~/signed-by-third-party.asc
gpg --homedir ~/tp --with-colons --list-keys third@e2e.test | awk -F: '$1=="fpr"{print $10; exit}' > ~/third-party.fpr
# sops calls gpg through this shim, which logs each call
mkdir -p ~/bin
printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> ~/sops-gpg-calls.log\nexec qubes-gpg-client-wrapper "$@"\n' > ~/bin/gpg-shim
chmod 755 ~/bin/gpg-shim
S
qvm-run -q -p "$B" 'gpg --homedir ~/tp --armor --export third@e2e.test' > third-party.pub
qvm-run -q -u root -p "$B" 'cat > /usr/local/bin/sops && chmod 755 /usr/local/bin/sops' < sops-v3.13.3.linux.amd64
qvm-run -q -p "$B" 'sops --version 2>/dev/null | head -1; cat ~/third-party.fpr'
(mkdir -p stockclient && cd stockclient && rpm2cpio ../rpms/qubes-gpg-split-2.0.89-1.sg11398stock.fc44.x86_64.rpm | cpio -idm --quiet ./usr/bin/qubes-gpg-client)
qvm-run -q -u root -p "$A" 'cat > /usr/local/bin/qubes-gpg-client-stock && chmod 755 /usr/local/bin/qubes-gpg-client-stock' < stockclient/usr/bin/qubes-gpg-client
qvm-run -q -p "$A" 'sha256sum /usr/local/bin/qubes-gpg-client-stock | cut -c1-12'
qvm-shutdown --wait --quiet "$V" "$A" "$B"
echo "setup done"
