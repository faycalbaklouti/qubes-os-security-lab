#!/bin/bash
# Run as user in the client qube: normal use of real gpg through split-gpg2-client.
# usage: client_use.sh <vault-qube> decrypt|sign-denied|sign-approved
v=$1
case "$2" in
decrypt)
    mkdir -p ~/.config
    echo "SPLIT_GPG2_SERVER_DOMAIN=$v" > ~/.config/split-gpg2-rc
    systemctl --user restart split-gpg2-client.service; sleep 1
    rm -f ~/.gnupg/pubring.kbx* ~/.gnupg/trustdb.gpg
    gpg -q --import ~/sg2-pub.asc 2>&1 | tail -1
    echo hello > ~/m.txt
    for r in vault@example.org default@example.org; do
        gpg -q --batch --yes --trust-model always -e -r $r -o ~/m.gpg ~/m.txt
        echo "decrypt ($r): $(gpg -q --batch -d ~/m.gpg 2>&1 | tr '\n' ' ')"
        gpg -q --batch --yes --trust-model always --throw-keyids -e -r $r -o ~/m2.gpg ~/m.txt
        echo "decrypt --throw-keyids ($r): $(gpg -q --batch -d ~/m2.gpg 2>&1 | tr '\n' ' ')"
    done;;
sign-denied)
    gpg -q --batch --yes -u vault@example.org --detach-sign -o ~/m.sig ~/m.txt
    echo "sign with the prompt denied (vault@example.org): exit=$?";;
sign-approved)
    for u in vault@example.org default@example.org; do
        gpg -q --batch --yes -u $u --detach-sign -o ~/m.sig ~/m.txt
        echo "sign with the prompt approved ($u): exit=$?"
        gpg --verify ~/m.sig ~/m.txt 2>&1 | grep -E 'Good|BAD'
    done;;
esac
