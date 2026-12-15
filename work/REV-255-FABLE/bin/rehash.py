#!/usr/bin/env python3
import shutil
import subprocess
import sys

lane, old = sys.argv[1], sys.argv[2]
repo = lane + "/src/qubes-core-admin-linux"
new = subprocess.run(["git", "-C", repo, "rev-parse", "fix/dracut-lvm-system-devices"], check=True,
                     capture_output=True, text=True).stdout.strip()
proof = lane + "/proof-for-publish/QubesOS__qubes-core-admin-linux__255-no-hostonly"
council = "/srv/lanes/council/REV-255-FABLE"
files = [lane + "/CONTEXT.md", lane + "/NOTES.md", lane + "/test-results.md", proof + "/logs/checks/environment.txt",
         council + "/round-4/RESPONSES.md", council + "/round-5/RESPONSES.md"]
for path in files:
    text = open(path).read()
    count = text.count(old[:8])
    open(path, "w").write(text.replace(old, new).replace(old[:8], new[:8]))
    print("%d in %s" % (count, path.replace("/srv/lanes/", "")))
name = "0001-dracut-use-an-LVM-devices-file-in-the-initramfs.patch"
shutil.copy(lane + "/" + name, proof + "/patch/" + name)
print("commit %s -> %s" % (old[:8], new[:8]))
