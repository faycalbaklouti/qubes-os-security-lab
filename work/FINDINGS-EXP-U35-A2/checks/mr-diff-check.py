import json
import sys
import urllib.request

API = "https://gitlab.freedesktop.org/api/v4/projects/virgl%2Fvirglrenderer/merge_requests"
for iid in sys.argv[1:]:
    with urllib.request.urlopen(f"{API}/{iid}/changes?access_raw_diffs=true", timeout=120) as resp:
        mr = json.load(resp)
    print(f"== !{iid} {mr['state']} {mr['updated_at'][:16]} {mr['title']}")
    for change in mr["changes"]:
        path = change["new_path"]
        added = [l[1:] for l in change["diff"].splitlines() if l.startswith("+") and not l.startswith("+++")]
        hits = [l.strip() for l in added if "blob_size" in l or "ALIGN_POT" in l]
        if path.startswith("src/drm/amdgpu/") or hits:
            print(f"  {path}: {len(added)} added lines, {len(hits)} with blob_size or ALIGN_POT")
            for h in hits:
                print(f"    + {h}")
