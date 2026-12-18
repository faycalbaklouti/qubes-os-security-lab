import collections
import json
import re
import sys

KEYS = {
    "F01": r"finding-01|xen-iovec|gntshim|granter|dom0-run-two-domain|renderer-keep-guest",
    "F02-F04": r"finding-0[234]|xdomain|cross_domain-",
    "F05": r"finding-05|null-shmem|don-t-touch-shmem",
    "F06": r"finding-06|t2-130|munmap-three-arms",
    "F07": r"finding-07|blob-size|blob_size_unmap|validate-blob_size",
    "fuzzing": r"fz/|fuzzing|fuzz_device|fuzz_drm|campaign|bucket\.py|hangs\.py",
    "reports": r"SUMMARY\.md|covered-clean|trust-map|files-read|not-merged|findings\.json",
}
WRITE_TOOLS = {"write", "edit"}
totals = collections.Counter()
writes = collections.defaultdict(collections.Counter)
runs = collections.defaultdict(collections.Counter)
with open(sys.argv[1]) as f:
    for line in f:
        try:
            o = json.loads(line)
        except ValueError:
            continue
        if o.get("type") != "message_end":
            continue
        m = o.get("message") or {}
        if m.get("role") != "assistant":
            continue
        model = m.get("model") or "?"
        totals[model] += 1
        for part in m.get("content") or []:
            if not isinstance(part, dict) or part.get("type") != "toolCall":
                continue
            args = json.dumps(part.get("arguments"))
            name = part.get("name", "")
            for key, rx in KEYS.items():
                if re.search(rx, args):
                    (writes if name in WRITE_TOOLS else runs)[key][model] += 1
print("assistant messages by model:", dict(totals))
for key in KEYS:
    print(f"{key}: write/edit {dict(writes[key])}; other tool calls {dict(runs[key])}")
