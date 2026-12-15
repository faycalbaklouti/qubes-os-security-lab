#!/bin/sh
# Run by the judge only, with the hydroxide swap and the mail lock (JUDGE-QUEUE/README.md).
set -e
cd "$(dirname "$0")"
python3 /home/user/perf2/mail/hsend.py \
    --to xen-devel@lists.xenproject.org \
    --cc 'Anthony PERARD <anthony.perard@vates.tech>' \
    --cc 'Juergen Gross <jgross@suse.com>' \
    --cc 'Xen Security Team <security@xenproject.org>' \
    0001-libxl-read-disk-eject-backend-pointer-and-vdev-from-.patch \
    0002-libxl-validate-backend-path-devid-and-vdev-in-disk-e.patch "$@"
