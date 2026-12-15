
import json, os, glob, re
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
S = "/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT"
keys = ["EXP-U1b-ver-qvm-template-regular-files-pr","EXP-U1b-ver-vmupdate-agent-archive-pr","EXP-U25-fix7000","EXP-U3-ver-xen-efi-install-pr","EXP-U9-ver-l01-initramfs-lvm-devices","IF1-10926-pr","IF1-9890-pr","IF5-9323-pr","IF5-9323-pr-spaced","IF6-core-admin-linux-10392-pr","IF6-core-admin-linux-10392-pr-spaced","IF7-8188-pr","IF7-8188-pr-spaced","L1-1006-pr-body","R1-254-keyring-revision","R1-254-keyring-revision-v2","REBASE-1006-revision","RESUBMIT-CODE-core-admin-w2a-1007-withdraw","REV-255-UKI-revision"]
for k in keys:
    where = []
    for d in ["items","claimed","done","held","verdicts","prejudge"]:
        for p in glob.glob(os.path.join(Q,d,k+"*")):
            where.append(os.path.relpath(p,Q))
    print("==", k, "->", ", ".join(sorted(where)))
print()
idx = json.load(open(os.path.join(S,"INDEX.json")))
print("snapshot taken_at", idx["taken_at"], "items", len(idx["items"]))
want = re.compile(r"qubes-core-admin-client/pull/(545|546|547|548)$|qubes-core-admin-linux/pull/(250|251|253|254|255)$|qubes-core-admin/pull/(1000|1005|1006|1007|1010)$|qubes-issues/issues/(11348|11407|11404|11413)$")
for it in idx["items"]:
    if want.search(it.get("url","")):
        print(it.get("url"), "|", it.get("type"), "|", it.get("title"), "|", it.get("updatedAt"), "|", it.get("file"))
