
import json, os, glob, re, sys
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
S = "/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT"
out = {}
for f in ["held/IF5-9323-pr.md","held/IF6-core-admin-linux-10392-pr.md","held/IF7-8188-pr.md","held/EXP-U3-ver-xen-efi-install-pr.md","held/REV-255-UKI-revision.md","held/REBASE-1006-revision.md","done/R1-254-keyring-revision-v2.md","held/R1-254-keyring-revision.md","done/L1-1006-pr-body.md","items/RESUBMIT-CODE-core-admin-w2a-1007-withdraw.json","done/EXP-U25-fix7000.md","done/EXP-U9-ver-l01-initramfs-lvm-devices.md","done/EXP-U1b-ver-qvm-template-regular-files-pr.md","items/REV-255-UKI-revision.json","items/REBASE-1006-revision.json"]:
    try:
        out[f] = open(os.path.join(Q,f)).read()
    except Exception as e:
        out[f] = "ERR %s" % e
snap = {}
for name in ["QubesOS__qubes-core-admin-client__545","QubesOS__qubes-core-admin-client__546","QubesOS__qubes-core-admin-client__547","QubesOS__qubes-core-admin-client__548","QubesOS__qubes-core-admin-linux__250","QubesOS__qubes-core-admin-linux__251","QubesOS__qubes-core-admin-linux__253","QubesOS__qubes-core-admin-linux__254","QubesOS__qubes-core-admin-linux__255","QubesOS__qubes-core-admin__1000","QubesOS__qubes-core-admin__1006","QubesOS__qubes-core-admin__1007","QubesOS__qubes-core-admin__1010","QubesOS__qubes-issues__11407","QubesOS__qubes-issues__11348","QubesOS__qubes-issues__11404"]:
    p = os.path.join(S, name + ".json")
    try:
        snap[name] = json.load(open(p))
    except Exception as e:
        snap[name] = {"ERR": str(e)}
json.dump({"queue": out, "snap": snap}, sys.stdout)
