#!/bin/sh
# DRAFT / HELD: Run by a judge ONLY after 3-arm ASan crash reproduction and
# human policy check against QEMU's AGENTS.md / docs/devel/llm-usage.rst.
# Requires hydroxide swap and mail lock (JUDGE-QUEUE/README.md).
set -e
cd "$(dirname "$0")"
python3 /home/user/perf2/mail/hsend.py \
    --to qemu-devel@nongnu.org \
    --cc 'Paolo Bonzini <pbonzini@redhat.com>' \
    --cc 'Fam Zheng <fam@euphon.net>' \
    --cc 'qemu-stable@nongnu.org' \
    0001-hw-scsi-lsi53c895a-stop-SCRIPTS-execution-when-devic.patch "$@"
