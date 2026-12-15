#!/bin/sh
# Run by the judge only, with the hydroxide swap and the mail lock (JUDGE-QUEUE/README.md).
set -e
cd "$(dirname "$0")"
python3 /home/user/perf2/mail/hsend.py \
    --to xen-devel@lists.xenproject.org \
    --cc 'Anthony PERARD <anthony.perard@vates.tech>' \
    --cc 'Marek Marczykowski-Górecki <marmarek@invisiblethingslab.com>' \
    0001-tools-vchan-socket-proxy-don-t-shrink-the-input-buff.patch "$@"
