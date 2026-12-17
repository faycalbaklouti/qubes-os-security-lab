#!/bin/sh
# Run by the judge only, with the hydroxide swap and the mail lock (JUDGE-QUEUE/README.md).
set -e
cd "$(dirname "$0")"
python3 /home/user/perf2/mail/hsend.py \
    --to xen-devel@lists.xenproject.org \
    --cc 'Andrew Cooper <email>' \
    --cc 'Anthony PERARD <email>' \
    --cc 'Michal Orzel <email>' \
    --cc 'Jan Beulich <email>' \
    --cc 'Julien Grall <email>' \
    --cc '"Roger Pau Monné" <email>' \
    --cc 'Stefano Stabellini <email>' \
    --cc 'security@xenproject.org' \
    0001-xen-ioreq-do-not-free-guest-GFN-page-on-ioreq_server.patch "$@"
