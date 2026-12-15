import os
import re
import subprocess
import sys

L = "/srv/qubes-lab/runs/completion-20261212/H1-xenstored"
W = L + "/xen-post"
B = L + "/build"
out = L + "/kits/01-xenstored-release-stubdom-uaf"
base = "fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4"
env = dict(os.environ, GIT_AUTHOR_NAME="faycalbaklouti",
           GIT_AUTHOR_EMAIL="uugzozefng@proton.me")


def git(*a):
    return subprocess.run(["git", "-C", W] + list(a), check=True,
                          capture_output=True, text=True, env=env).stdout


# Rewrite the two commits with the final messages.
git("reset", "-q", "--hard", base)
subprocess.run(["python3", B + "/p1.py", W], check=True)
git("commit", "-qa", "-F", B + "/msgA.txt")
subprocess.run(["python3", B + "/p2.py", W], check=True)
git("commit", "-qa", "-F", B + "/msgB.txt")

os.makedirs(out, exist_ok=True)
for f in os.listdir(out):
    if f.endswith(".patch"):
        os.remove(os.path.join(out, f))
git("format-patch", "-q", "--rfc", "--cover-letter", "--base=" + base,
    "--from=faycalbaklouti <uugzozefng@proton.me>",
    "--to=xen-devel@lists.xenproject.org",
    "--cc=Juergen Gross <jgross@suse.com>",
    "--cc=Julien Grall <julien@xen.org>",
    "--cc=Anthony PERARD <anthony.perard@vates.tech>",
    "--cc=security@xenproject.org",
    "-o", out, base + "..HEAD")

note = open(B + "/note.txt").read()
cover = open(B + "/cover.txt").read()
title, body = cover.split("\n", 1)
for f in sorted(os.listdir(out)):
    p = os.path.join(out, f)
    s = open(p).read()
    if f.startswith("0000-"):
        s = s.replace("*** SUBJECT HERE ***", title)
        s = s.replace("*** BLURB HERE ***", body.strip("\n") + "\n\n" + note)
    else:
        s = s.replace("\n---\n", "\n---\n" + note + "\n", 1)
    open(p, "w").write(s)
    assert "\nSigned-off-by:" not in s, f
    assert "***" not in s, f
print(git("log", "--format=%h %an <%ae> %s", base + "..HEAD"))
print("\n".join(sorted(os.listdir(out))))
