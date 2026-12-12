#!/bin/bash
# K1b e2e: Rudd-O/qubes-pass, real vault + client qubes on bare-metal Qubes OS 4.3.2 (bare-metal host).
# usage: pass-run.sh setup | test stock|patched | cleanup
set -u
D=/root/e2e/K1b/pass; V=e2e-k1b-passv; C=e2e-k1b-passc
run() { echo "+ [$1] $2"; qvm-run -q --pass-io --no-gui -u "${3:-user}" "$1" "$2"; }
case "$1" in
setup)
  for q in $V $C; do qvm-create -q --class AppVM --template fedora-44-xfce --label red $q && qvm-prefs -q $q netvm '' ; done
  qvm-start -q $V; qvm-start -q $C
  tar cf $D/deps.tar -C $D/xfer deps
  for q in $V $C; do qvm-run -q --pass-io -u root $q 'cat > /tmp/deps.tar && tar xf /tmp/deps.tar -C /tmp' < $D/deps.tar; done
  run $V 'cd /tmp/deps && dnf -q -y --disablerepo="*" install ./pass-*.rpm ./tree-*.rpm ./qrencode-*.rpm ./git-core-*.rpm 2>&1 | tail -3; rpm -q pass gnupg2' root
  # vault: own key + store; a second key for the sub/ folder whose secret key is then deleted
  run $V 'gpg -q --batch --passphrase "" --quick-gen-key "vault <vault@e2e>" default default never 2>&1;
          gpg -q --batch --passphrase "" --quick-gen-key "gone <gone@e2e>" default default never 2>&1;
          V=$(gpg --with-colons -K vault@e2e | awk -F: "/^fpr/{print \$10; exit}");
          G=$(gpg --with-colons -K gone@e2e | awk -F: "/^fpr/{print \$10; exit}");
          pass init "$V" && pass init -p broken "$G" &&
          echo "s3cret-good" | pass insert -e good &&
          echo "s3cret-broken" | pass insert -e broken/entry &&
          gpg --batch --yes --delete-secret-keys "$G" && echo "secret key of gone@e2e deleted: $G";
          gpg -K --with-colons | grep -c ^sec; find ~/.password-store -name "*.gpg"'
  echo "$V" | qvm-run -q --pass-io -u root $C 'mkdir -p /rw/config && cat > /dev/null'
  ;;
test)
  K=$2
  qvm-run -q --pass-io -u root $V 'cat > /tmp/s.rpm' < $D/xfer/$K/qubes-pass-service-0.1.0-1.fc44.noarch.rpm
  qvm-run -q --pass-io -u root $C 'cat > /tmp/c.rpm' < $D/xfer/$K/qubes-pass-0.1.0-1.fc44.noarch.rpm
  run $V 'rpm -Uvh --replacepkgs /tmp/s.rpm >/dev/null 2>&1; rpm -q qubes-pass-service; sha256sum /tmp/s.rpm /etc/qubes-rpc/ruddo.PassRead; grep -n "^  exit" /etc/qubes-rpc/ruddo.PassRead' root
  run $C 'rpm -Uvh --replacepkgs /tmp/c.rpm >/dev/null 2>&1; rpm -q qubes-pass; sha256sum /tmp/c.rpm' root
  echo "=== [$K] decrypt failure: entry encrypted to a key the vault does not have"
  run $C "qvm-pass -d $V show broken/entry; echo \"exit=\$?\""
  echo "=== [$K] regression: good entry"
  run $C "qvm-pass -d $V show good; echo \"exit=\$?\""
  echo "=== [$K] regression: missing entry"
  run $C "qvm-pass -d $V show nosuch; echo \"exit=\$?\""
  echo "=== [$K] regression: list"
  run $C "qvm-pass -d $V; echo \"exit=\$?\""
  echo "=== [$K] regression: insert a new entry and read it back"
  run $C "printf 'new-$K\nnew-$K\n' | qvm-pass -d $V insert ins-$K; echo \"insert exit=\$?\"; qvm-pass -d $V show ins-$K; echo \"get exit=\$?\""
  ;;
cleanup)
  for q in $V $C; do qvm-kill -q $q 2>/dev/null; qvm-remove -q -f $q; done
  ;;
esac
