#!/bin/bash
# K1a split-gpg end-to-end phase. Usage: bash phase.sh <label>
# Runs in dom0; drives throwaway qubes: backend e2e-k1a-vault, clients e2e-k1a-gpga / e2e-k1a-gpgb.
set -u
cd /root/e2e/K1a/sg; . ./lib.sh
LABEL=$1
say "PHASE $LABEL: versions"
date -u
for q in $V $A $B; do echo "$q: $(qvm-run -q -p $q 'rpm -q qubes-gpg-split gnupg2 | tr "\n" " "; sha256sum /usr/lib/qubes-gpg-split/gpg-server /usr/bin/qubes-gpg-client-wrapper | cut -c1-16 | tr "\n" " "')"; done

say "1. fresh backend keyring (own key + third party's public key, no trust set)"
vault_reset; autoaccept
OWN=$(qvm-run -q -p $V 'gpg --with-colons -k vault@e2e.test | awk -F: "\$1==\"fpr\"{print \$10; exit}"')
echo "own key: $OWN   third party key: $TP"
say "2. client B verifies the third party's signature"
verify_b
say "3. client A sends --trusted-key with a key listing"
echo "\$ [client A] qubes-gpg-client --trusted-key $TP -k >/dev/null; echo \$?"
qvm-run -q -p $A "qubes-gpg-client --trusted-key $TP -k >/dev/null; echo \"exit \$?\""
say "4. client B verifies the same signature again"
verify_b
vault_trust
say "5. self-checks in the backend"
echo "published check (tracker WORKAROUNDS.md section 11):"; qvm-run -q -p $V 'bash -s' < oldcheck.sh; echo "(end of output)"
echo "corrected check (selfcheck.sh):"; qvm-run -q -p $V 'bash -s' < selfcheck.sh; echo "(end of output)"
if [ -n "$(qvm-run -q -p $V 'bash -s' < selfcheck.sh)" ]; then
  say "6. clean-up attempts in the backend"
  echo '$ gpg --batch --update-trustdb'; qvm-run -q -p $V 'gpg --batch --update-trustdb 2>&1; echo "exit $?"'; verify_b
  echo '$ gpg --batch --check-trustdb'; qvm-run -q -p $V 'gpg --batch --check-trustdb 2>&1; echo "exit $?"'; verify_b
  echo '$ <selfcheck> | sed "s/$/:2:/" | gpg --batch --import-ownertrust'
  qvm-run -q -p $V 'bash -s' <<'S'
bash /dev/stdin <<'C' | sed 's/$/:2:/' | gpg --batch --import-ownertrust; echo "exit $?"
# Am I affected? Run as the backend's user in the Split GPG backend qube.
# Prints the fingerprint of every key that GnuPG treats as ultimately
# trusted although the owner never set that trust (no ":6:" entry in
# --export-ownertrust). No output means nothing was planted.
comm -23 \
  <(gpg --batch --with-colons --list-keys 2>/dev/null |
      awk -F: '$1=="pub"{u=($9=="u")} $1=="fpr"&&u{print $10; u=0}' | sort) \
  <(gpg --batch --export-ownertrust 2>/dev/null | awk -F: '$2==6{print $1}' | sort)
C
S
  verify_b
  echo "corrected check after clean-up:"; qvm-run -q -p $V 'bash -s' < selfcheck.sh; echo "(end of output)"
fi

say "7. regression: normal use through split-gpg (fresh backend keyring)"
vault_reset >/dev/null 2>&1; autoaccept
OWN=$(qvm-run -q -p $V 'gpg --with-colons -k vault@e2e.test | awk -F: "\$1==\"fpr\"{print \$10; exit}"')
qvm-run -q -p $A "bash -s" <<S
set -u
cd ~; rm -rf k1a; mkdir k1a; cd k1a
echo "--- sign in A, verify in A"
echo hello | qubes-gpg-client --clearsign -u $OWN > msg.asc; echo "sign exit \$?"
qubes-gpg-client --status-fd 1 --verify < msg.asc 2>/dev/null | grep -E 'GOODSIG|TRUST_'
echo "--- encrypt to own key, decrypt"
echo "secret text" | qubes-gpg-client --armor -e -r $OWN > c.asc; echo "encrypt exit \$?"
qubes-gpg-client -d < c.asc 2>/dev/null; echo "decrypt exit \$?"
echo "--- git commit -S / verify-commit through qubes-gpg-client-wrapper"
git init -q r && cd r && git config user.name t && git config user.email vault@e2e.test
git config gpg.program qubes-gpg-client-wrapper; git config user.signingkey $OWN
echo a > a && git add a && git commit -q -S -m signed && echo "commit -S exit 0"
git verify-commit HEAD 2>&1 | grep -E 'Good signature|BAD|error' ; echo "verify-commit exit \${PIPESTATUS[0]}"
cd ..
echo "--- sops \$(sops --version 2>/dev/null | head -1 | cut -d" " -f2) through the wrapper, recipients: own key + third party key (not trusted)"
printf 'password: <redacted>' > s.yaml
SOPS_GPG_EXEC=qubes-gpg-client-wrapper sops encrypt --pgp $OWN,$TP s.yaml > s.enc.yaml 2> sops.err; echo "sops encrypt exit \$?"; tail -2 sops.err
grep -c 'BEGIN PGP MESSAGE' s.enc.yaml
SOPS_GPG_EXEC=qubes-gpg-client-wrapper sops decrypt s.enc.yaml 2>&1; echo "sops decrypt exit \$?"
S
say "8. after the sops run: did the backend keep trust in the third party key?"
verify_b
echo "corrected check:"; qvm-run -q -p $V 'bash -s' < selfcheck.sh; echo "(end of output)"
say "9. sops calling qubes-gpg-client directly (not the wrapper)"
qvm-run -q -p $A "cd ~/k1a; SOPS_GPG_EXEC=qubes-gpg-client sops encrypt --pgp $OWN,$TP s.yaml > s2.enc.yaml 2> sops2.err; echo \"sops encrypt exit \$?\"; grep -m2 -i -E 'forbidden|error' sops2.err"
