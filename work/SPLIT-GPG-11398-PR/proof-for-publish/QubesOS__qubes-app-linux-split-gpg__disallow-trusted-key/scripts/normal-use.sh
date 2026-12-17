# Runs in client B as the user: bash normal-use.sh <backend key> <third party key>
# Normal use through qubes-gpg-client-wrapper, the way applications call it.
# The --trusted-key step comes last: on the stock build it changes the trust.
OWN=$1 TP=$2
cd ~ && rm -rf nu && mkdir nu && cd nu || exit 1
w=qubes-gpg-client-wrapper

echo "--- clearsign, then verify"
echo hello | $w --clearsign -u "$OWN" > msg.asc; echo "sign exit $?"
$w --status-fd 1 --verify msg.asc 2>/dev/null | grep -E 'GOODSIG|TRUST_'; echo "verify exit ${PIPESTATUS[0]}"

echo "--- detached signature, then verify"
echo hello > data; $w -a -b -u "$OWN" data > data.asc; echo "sign exit $?"
$w --verify data.asc data 2>&1 | grep -E 'Good signature|BAD'; echo "verify exit ${PIPESTATUS[0]}"

echo "--- encrypt to the backend's key, then decrypt"
echo "secret text" | $w -a -e -r "$OWN" > c.asc; echo "encrypt exit $?"
$w -d c.asc 2>/dev/null; echo "decrypt exit $?"

echo "--- git commit -S and git verify-commit, with gpg.program = $w"
git init -q r && cd r && git config user.name t && git config user.email <email>
git config gpg.program $w && git config user.signingkey "$OWN"
echo a > a && git add a && git commit -q -S -m signed; echo "commit exit $?"
git verify-commit HEAD 2>&1 | grep -E 'Good signature|BAD|error'; echo "verify-commit exit ${PIPESTATUS[0]}"
cd ..

echo "--- sops $(sops --version 2>/dev/null | head -1 | cut -d' ' -f2): recipients are the backend's key and the third party key (no trust set)"
test -e ~/.gnupg/pubring.gpg && echo "client has a pubring.gpg" || echo "client has no pubring.gpg, so sops has to call gpg"
rm -f ~/sops-gpg-calls.log
printf 'password: <redacted>' > s.yaml
SOPS_GPG_EXEC=~/bin/gpg-shim sops encrypt --pgp "$OWN,$TP" s.yaml > s.enc.yaml 2> sops.err; echo "sops encrypt exit $?"
grep -m3 -i -E 'error|forbidden' sops.err
echo "PGP messages in the file: $(grep -c 'BEGIN PGP MESSAGE' s.enc.yaml)"
SOPS_GPG_EXEC=~/bin/gpg-shim sops decrypt s.enc.yaml 2>sops2.err; echo "sops decrypt exit $?"
echo "gpg calls by sops (through the logging shim):"
sed 's/^/  /' ~/sops-gpg-calls.log

echo "--- after sops: client B checks the third party's signature"
qubes-gpg-client --status-fd 1 --verify < ~/signed-by-third-party.asc 2>/dev/null | grep -E 'GOODSIG|TRUST_'

echo "--- --trusted-key with a command that doesn't encrypt"
$w --trusted-key "$TP" -k >/dev/null; echo "exit $?"
