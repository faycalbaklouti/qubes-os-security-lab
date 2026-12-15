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
    0000-cover-letter.patch 0001-VT-d-clear_fault_bits-should-walk-all-fault-recordin.patch 0002-VT-d-check-the-index-before-reading-the-RMRR-device-.patch "$@"
