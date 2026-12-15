#!/bin/sh
# Run by the judge only, with the hydroxide swap and the mail lock (JUDGE-QUEUE/README.md).
set -e
cd "$(dirname "$0")"
python3 /home/user/perf2/mail/hsend.py \
    --to xen-devel@lists.xenproject.org \
    --cc 'Juergen Gross <jgross@suse.com>' \
    0001-hypfs-don-t-share-the-path-buffer-between-concurrent.patch "$@"
