#!/bin/sh
# Run by the judge only, with the hydroxide swap and the mail lock (JUDGE-QUEUE/README.md).
set -e
cd "$(dirname "$0")"
python3 /home/user/perf2/mail/hsend.py \
    --to xen-devel@lists.xenproject.org \
    --cc 'Jan Beulich <jbeulich@suse.com>' \
    --cc 'Andrew Cooper <andrew.cooper3@citrix.com>' \
    --cc '"Roger Pau Monné" <roger.pau@amd.com>' \
    --cc 'Teddy Astie <teddy.astie@vates.tech>' \
    --cc 'security@xenproject.org' \
    0001-x86-don-t-update-secondary-system-time-for-a-remote-.patch "$@"
