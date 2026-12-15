
import os
Q = "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
files = ["done/EXP-U1b-ver-qvm-template-regular-files-pr.md","held/EXP-U1b-ver-vmupdate-agent-archive-pr.md","done/EXP-U25-fix7000.md","held/EXP-U3-ver-xen-efi-install-pr.md","done/EXP-U9-ver-l01-initramfs-lvm-devices.md","done/IF1-10926-pr.md","done/IF1-9890-pr.md","held/IF5-9323-pr.md","held/IF5-9323-pr-spaced.md","held/IF6-core-admin-linux-10392-pr.md","held/IF6-core-admin-linux-10392-pr-spaced.md","held/IF7-8188-pr.md","held/IF7-8188-pr-spaced.md"]
for f in files:
    p = os.path.join(Q,f)
    try:
        t = open(p).read()
    except Exception as e:
        t = "ERR %s" % e
    print("########", f, len(t))
    print(t[:2200])
    print()
