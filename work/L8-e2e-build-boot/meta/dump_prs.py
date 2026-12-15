import json
d = json.load(open("/srv/qubes-lab/runs/completion-20261212/L8-e2e-build-boot/meta/prs.json"))
for k, v in d.items():
    print("==========================================")
    print("PR:", k)
    print("Title:", v["title"])
    print("Head:", v["head_sha"], "Repo:", v["head_repo"], "Ref:", v["head_ref"], "Base:", v["base_ref"])
    print("CI:", v["ci_state"])
    for f in v["files"]:
        print("  File:", f["filename"], "+" + str(f["additions"]) + "/-" + str(f["deletions"]))
    print("--- BODY ---")
    print(v["body"])
