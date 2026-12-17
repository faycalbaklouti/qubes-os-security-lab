import hashlib, os, shutil, subprocess, sys
L = "/srv/qubes-lab/runs/completion-20261212/EXP-U56-F01-WRITER-A2"
P = L + "/planned/xen-fred-eretu-mail.txt"
KEEP = P + ".before-route-db23e211"
OLD_SHA = "db23e21121bfb19c31b4ef97969c757319f76864f4619b9994bb7750bcae70fc"
URL = "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/30df593d4b5621e0f37277967c9616f3d70324d6/proofs/xen__x86-fred-eretu-event-leak/README.md"
b = open(P, "rb").read()
assert hashlib.sha256(b).hexdigest() == OLD_SHA, "mail changed since the hold answer"
assert b"\r" not in b
t = b.decode("utf-8")
old_hdr = ("To: xen-devel@lists.xenproject.org\n"
           "Cc: security@xenproject.org,\n"
           " Jan Beulich <email>,\n"
           " Andrew Cooper <email>,\n"
           " Roger Pau Monn\u00e9 <email>,\n"
           " Teddy Astie <email>,\n"
           " Marek Marczykowski-G\u00f3recki <marmarek@invisiblethingslab.com>\n")
new_hdr = "To: security@xenproject.org\n"
old_par = ("This research is public from the start, so the report goes to the list\n"
           "and to the security team at the same time. The proof page has the\n"
           "tests, run scripts, logs and steps to reproduce:\n"
           "\n" + URL + "\n\n")
anchor = "not on\nFRED hardware.\n\n"
new_par = ("There is no embargo. I've already published the finding, its proof and\n"
           "the rest of my audit in a public GitHub repository. The proof page has\n"
           "the tests, run scripts, logs and steps to reproduce:\n"
           "\n" + URL + "\n\n")
for name, s in (("old_hdr", old_hdr), ("old_par", old_par), ("anchor", anchor)):
    n = t.count(s)
    assert n == 1, (name, n)
assert t.count(URL) == 1
t2 = t.replace(old_hdr, new_hdr).replace(old_par, "").replace(anchor, anchor + new_par)
assert t2.count(URL) == 1
for bad in ("xen-devel", "lists.xenproject.org", "Cc:", "the list"):
    assert bad not in t2, bad
if not os.path.exists(KEEP):
    shutil.copy2(P, KEEP)
assert hashlib.sha256(open(KEEP, "rb").read()).hexdigest() == OLD_SHA
tmp = P + ".tmp-route"
with open(tmp, "wb") as f:
    f.write(t2.encode("utf-8"))
shutil.copymode(P, tmp)
os.replace(tmp, P)
nb = open(P, "rb").read()
print("old", OLD_SHA)
print("new", hashlib.sha256(nb).hexdigest())
print("lines", t.count("\n"), "->", t2.count("\n"))
print("max body line len (excluding URL, Subject, Models used and log lines):")
for i, line in enumerate(t2.split("\n"), 1):
    if len(line) > 72:
        print(" ", i, len(line), line[:60])
sys.stdout.flush()
subprocess.run(["diff", "-u", KEEP, P])
print("===== word diff =====")
sys.stdout.flush()
subprocess.run(["git", "diff", "--no-index", "--word-diff=plain", "--no-color", KEEP, P])
