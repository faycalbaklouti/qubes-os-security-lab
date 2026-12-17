#!/bin/bash
# Probes of sqv in the Fedora 42 executor image, as root: whether it takes "--"
# before the file names, whether Fedora's policy accepts a DSA-1024 signature,
# and how it treats the keys in builder-gentoo's keys/.
# usage: sqv-probes.sh <builder-gentoo keys dir> <new Gentoo key file> <real files dir>
set -u
keys=$1
newkeys=$2
real=$3
s=stage3-amd64-systemd-20261213T170451Z.tar.xz
echo "### $(rpm -q sequoia-sqv crypto-policies | tr '\n' ' ')"
echo "### system crypto policy: $(cat /etc/crypto-policies/config 2>/dev/null)"
echo "### sequoia back-end: $(ls -l /etc/crypto-policies/back-ends/sequoia.config 2>&1)"
grep -n -i -E 'dsa|sha1|^\[' /etc/crypto-policies/back-ends/sequoia.config 2>/dev/null | head -20
echo "### 1. real stage3 signature, new key file, with --"
sqv --keyring "$newkeys" -- "$real/$s.asc" "$real/$s"; echo "rc=$?"
echo "### 2. a file named --help after --"
cp "$real/$s.asc" /tmp/--help.asc 2>/dev/null || cp -- "$real/$s.asc" /tmp/--help.asc
cd /tmp && sqv --keyring "$newkeys" -- --help.asc --help; echo "rc=$?"; cd - > /dev/null
echo "### 3. DSA-1024 key made here, SHA-512 detached signature"
export GNUPGHOME=$(mktemp -d)
gpg --batch --pinentry-mode loopback --passphrase '' --quick-generate-key 'dsa1024 probe <probe@example.invalid>' dsa1024 sign never 2>&1 | tail -2
echo probe > /tmp/probe.txt
gpg --batch --yes --pinentry-mode loopback --passphrase '' --digest-algo SHA512 --detach-sign -o /tmp/probe.txt.sig /tmp/probe.txt 2>&1 | tail -2
gpg --batch --export --armor > /tmp/dsa1024.asc
gpg --batch --list-packets /tmp/probe.txt.sig 2>/dev/null | grep -E 'algo|digest' | head -3
sqv --keyring /tmp/dsa1024.asc -- /tmp/probe.txt.sig /tmp/probe.txt; echo "rc=$?"
echo "### 4. the same signature checked with gpg --verify"
gpg --batch --verify /tmp/probe.txt.sig /tmp/probe.txt 2>&1 | tail -2; echo "rc=$?"
echo "### 5. hash algorithms of the self-signatures in keys/9FA64B92F95E706BF28E2CA6484010B5CDC576E2.asc"
gpg --batch --list-packets "$keys/9FA64B92F95E706BF28E2CA6484010B5CDC576E2.asc" 2>/dev/null | grep -E 'sigclass 0x1[0-3]|sigclass 0x18|digest algo' | sed 's/^[[:space:]]*//' | sort | uniq -c | head
rm -rf "$GNUPGHOME"
