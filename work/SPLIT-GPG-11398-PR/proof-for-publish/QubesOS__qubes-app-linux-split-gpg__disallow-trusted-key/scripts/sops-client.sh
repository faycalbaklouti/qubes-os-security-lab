# Runs in client B as the user:
#   bash sops-client.sh encrypt <backend key> <third party key> <file>
#   bash sops-client.sh decrypt <file>
# sops calls gpg through ~/bin/gpg-shim, which logs each call and runs
# qubes-gpg-client-wrapper.
mkdir -p ~/nu && cd ~/nu || exit 1
rm -f ~/sops-gpg-calls.log
test -e ~/.gnupg/pubring.gpg && echo "client has a pubring.gpg" || echo "client has no pubring.gpg, so sops has to call gpg"
case $1 in
encrypt)
    printf 'password: <redacted>' > plain.yaml
    echo "\$ [client B] SOPS_GPG_EXEC=~/bin/gpg-shim sops encrypt --pgp <backend key>,<third party key> plain.yaml > $4"
    SOPS_GPG_EXEC=~/bin/gpg-shim sops encrypt --pgp "$2,$3" plain.yaml > "$4" 2> sops.err
    echo "sops encrypt exit $?"
    grep -o -m1 -E 'Forbidden option: [^ "]*' sops.err
    echo "PGP messages in $4: $(grep -c 'BEGIN PGP MESSAGE' "$4")"
    ;;
decrypt)
    echo "\$ [client B] SOPS_GPG_EXEC=~/bin/gpg-shim sops decrypt $2"
    SOPS_GPG_EXEC=~/bin/gpg-shim sops decrypt "$2" 2> sops.err
    echo "sops decrypt exit $?"
    ;;
esac
echo "gpg calls by sops (through the logging shim):"
sed 's/^/  /' ~/sops-gpg-calls.log
