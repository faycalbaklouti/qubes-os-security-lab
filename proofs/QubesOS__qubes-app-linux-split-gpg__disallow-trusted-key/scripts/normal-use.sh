# Runs in client B as the user: bash normal-use.sh <backend key> <third party key>
# Normal use through qubes-gpg-client-wrapper, the way applications call it.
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

echo "--- encrypt to the third party key, which the backend doesn't trust"
echo "secret text" | $w -a -e -r "$TP" > t1.asc 2> t1.err; echo "encrypt exit $?"
grep -m1 -o -i 'unusable public key' t1.err
echo "secret text" | $w -a -e -r "$TP" --always-trust > t2.asc; echo "encrypt with --always-trust exit $?"
echo "PGP messages: $(grep -c 'BEGIN PGP MESSAGE' t2.asc)"

echo "--- git commit -S and git verify-commit, with gpg.program = $w"
git init -q r && cd r && git config user.name t && git config user.email vault@e2e.test
git config gpg.program $w && git config user.signingkey "$OWN"
echo a > a && git add a && git commit -q -S -m signed; echo "commit exit $?"
git verify-commit HEAD 2>&1 | grep -E 'Good signature|BAD|error'; echo "verify-commit exit ${PIPESTATUS[0]}"
