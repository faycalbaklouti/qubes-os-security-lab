#!/bin/bash
# Does sqv in the Fedora 42 executor image accept a DSA-1024 signature when
# every signature involved uses SHA-512? And how does Sequoia's policy there
# rate the retired DSA-1024 release key in Gentoo's key file?
# usage: dsa1024-probe.sh <new Gentoo key file>
set -u
newkeys=$1
echo "### $(rpm -q sequoia-sqv sequoia-sq gnupg2 | tr '\n' ' ')"
export GNUPGHOME=$(mktemp -d)
gpg --batch --pinentry-mode loopback --passphrase '' --cert-digest-algo SHA512 \
    --quick-generate-key 'dsa1024 probe <probe@example.invalid>' dsa1024 sign never > /dev/null 2>&1
echo probe > /tmp/probe.txt
gpg --batch --yes --pinentry-mode loopback --passphrase '' --digest-algo SHA512 --detach-sign -o /tmp/probe.txt.sig /tmp/probe.txt 2>/dev/null
gpg --batch --export > /tmp/dsa1024.pgp
echo "### hash and key algorithms in the probe key and signature (2 = SHA1, 10 = SHA512, 17 = DSA)"
gpg --batch --list-packets /tmp/dsa1024.pgp 2>/dev/null | grep -E 'public key packet|pkey\[0\]|sigclass|digest algo' | sed 's/^[[:space:]]*//' | head -6
gpg --batch --list-packets /tmp/probe.txt.sig 2>/dev/null | grep -E 'signature packet|digest algo' | sed 's/^[[:space:]]*//'
echo "### sqv on the probe signature"
sqv --keyring /tmp/dsa1024.pgp -- /tmp/probe.txt.sig /tmp/probe.txt; echo "rc=$?"
echo "### gpg --verify on the same signature"
gpg --batch --verify /tmp/probe.txt.sig /tmp/probe.txt 2>&1 | grep -E 'Good|BAD|rejected|weak'; echo "rc=${PIPESTATUS[0]}"
rm -rf "$GNUPGHOME"
echo "### sq inspect of Gentoo's key file: each certificate under this policy"
sq inspect "$newkeys" 2>&1 | grep -E 'OpenPGP Certificate|Fingerprint:|Invalid|Expiration|Public-key algo|Key flags|Subkey:|not alive|because' | head -60
