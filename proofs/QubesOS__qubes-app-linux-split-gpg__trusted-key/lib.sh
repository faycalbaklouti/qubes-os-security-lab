# sourced by the phase scripts (dom0)
D=/root/e2e/K1a; V=e2e-k1a-vault; A=e2e-k1a-gpga; B=e2e-k1a-gpgb; T=e2e-k1a-tpl
say() { echo; echo "### $*"; }
TP=$(qvm-run -q -p $B 'cat ~/third-party.fpr')
vault_reset() { # fresh backend keyring: own key + third party public key, no trust set
  qvm-run -q -p $B 'cat ~/third-party.pub' > $D/sg/third-party.pub
  qvm-run -q -p $V 'gpgconf --kill all; rm -rf ~/.gnupg; gpg --batch --passphrase "" --quick-gen-key "Vault Owner <vault@e2e.test>" default default never 2>/dev/null; gpg --batch --import 2>&1 | grep -v "^gpg: key .*: public key"' < $D/sg/third-party.pub
  qvm-run -q -p $V 'gpg --batch --with-colons -k 2>/dev/null | grep -E "^(pub|uid)" | cut -d: -f1,2,9,10'
}
autoaccept() { qvm-run -q -u root -p $V "mkdir -p /run/qubes-gpg-split; for c in $A $B; do touch -d '+1 day' /run/qubes-gpg-split/stat.\$c; done; chown -R user: /run/qubes-gpg-split"; }
verify_b() { # client B verifies the third party's signature through split-gpg
  echo "\$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'"
  qvm-run -q -p $B 'qubes-gpg-client --status-fd 1 --verify < ~/signed-by-third-party.asc 2>/dev/null | grep -E "GOODSIG|TRUST_"; echo "(exit ${PIPESTATUS[0]})"'
}
vault_trust() { # backend's own view of the third party key
  echo "\$ [vault] gpg --with-colons --list-keys $TP | grep ^pub   (field 2 = validity, field 9 = ownertrust)"
  qvm-run -q -p $V "gpg --batch --with-colons --list-keys $TP 2>/dev/null | grep ^pub"
  echo "\$ [vault] gpg --export-ownertrust | grep -v '^#'"
  qvm-run -q -p $V "gpg --batch --export-ownertrust 2>/dev/null | grep -v '^#'"
}
