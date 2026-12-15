import json
d = json.load(open("/srv/qubes-lab/runs/completion-20261212/L8-e2e-build-boot/meta/prs.json"))
for k, v in d.items():
    print("**************************************************")
    print("DIFF FOR:", k, "HEAD:", v["head_sha"])
    diff = v["diff"]
    print(diff[:3500])
    if len(diff) > 3500:
        print("... [truncated", len(diff) - 3500, "bytes]")
