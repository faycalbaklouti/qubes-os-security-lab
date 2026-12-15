#!/bin/sh
# Review first. Run from this kit directory on the local machine after starting hydroxide serve.
# Remove --dry-run to send.
set -eu
cd "$(dirname "$0")"
python3 /home/user/perf2/mail/hsend.py --dry-run --out-dir ./out \
    --to '26QijF1KPr@proton.me' \
    mail.txt \
    patches/0001-builder-devuan-lock-default-passwords-add-rw-mount-f.patch \
    patches/0002-devuan-qports-keep-sys-firewall-closed-without-qubes.patch
