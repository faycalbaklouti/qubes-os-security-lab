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
    0001-gnttab-cope-with-EPERM-from-check_get_page_from_gfn.patch "$@"
