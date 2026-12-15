#!/bin/sh
# Review first. Run from this kit directory on the local machine after starting hydroxide serve.
# Remove --dry-run to send.
set -eu
cd "$(dirname "$0")"
python3 /home/user/perf2/mail/hsend.py --dry-run --out-dir ./out \
    --to 'Antoine Martin <dev@ayakael.net>' \
    mail.txt \
    patches/qports-main/0001-git-remote-qubes-keep-the-trusted-qrexec-argument.patch \
    patches/qports-main/0002-qubes-vm-core-nftables-firewall-service-DNAT-reload-.patch \
    patches/qports-main/0003-qubes-input-proxy-fix-RPC-name-and-pass-device-argum.patch \
    patches/qports-main/0004-ci-fetch-Alpine-packages-over-HTTPS.patch \
    patches/qubes-builder-alpine-r4.3/0001-Bootstrap-over-HTTPS-with-Alpine-signing-keys-add-mo.patch
