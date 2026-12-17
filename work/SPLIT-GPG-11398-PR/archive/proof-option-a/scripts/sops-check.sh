# Runs in client B as the user: bash sops-check.sh <backend key> <third party key>
# One sops round trip through qubes-gpg-client-wrapper (via the logging shim).
OWN=$1 TP=$2
mkdir -p ~/nu && cd ~/nu || exit 1
rm -f ~/sops-gpg-calls.log
printf 'password: <redacted>' > m.yaml
SOPS_GPG_EXEC=~/bin/gpg-shim sops encrypt --pgp "$OWN,$TP" m.yaml > m.enc.yaml 2> m.err; echo "sops encrypt exit $?"
grep -o -m1 -E 'Forbidden option: [^ "]*' m.err
if test -s m.enc.yaml; then
    SOPS_GPG_EXEC=~/bin/gpg-shim sops decrypt m.enc.yaml 2>/dev/null; echo "sops decrypt exit $?"
fi
echo "gpg calls by sops (through the logging shim):"
sed 's/^/  /' ~/sops-gpg-calls.log
