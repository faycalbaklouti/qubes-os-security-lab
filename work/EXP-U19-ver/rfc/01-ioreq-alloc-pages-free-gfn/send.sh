#!/bin/sh
# Run by the judge only, with the hydroxide swap and the mail lock (JUDGE-QUEUE/README.md).
set -e
cd "$(dirname "$0")"
python3 /home/user/perf2/mail/hsend.py \
    --to xen-devel@lists.xenproject.org \
    --cc 'Andrew Cooper <andrew.cooper3@citrix.com>' \
    --cc 'Anthony PERARD <anthony.perard@vates.tech>' \
    --cc 'Michal Orzel <michal.orzel@amd.com>' \
    --cc 'Jan Beulich <jbeulich@suse.com>' \
    --cc 'Julien Grall <julien@xen.org>' \
    --cc '"Roger Pau Monné" <roger.pau@amd.com>' \
    --cc 'Stefano Stabellini <sstabellini@kernel.org>' \
    --cc 'security@xenproject.org' \
    0001-xen-ioreq-do-not-free-guest-GFN-page-on-ioreq_server.patch "$@"
