#!/usr/bin/python3
# Round-2: the REAL qfsd binary (Rust, p9 0.3.3) behind the REAL ruddo.ConnectToFolder of each tree,
# authorised by the REAL dom0-side Python of the same tree. Only the qrexec hop is a stand-in.
# The "client qube" is this script speaking 9P2000.L (see p9.py). The service runs as the unprivileged account "user".
import errno, os, shutil, subprocess, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from p9 import Session, P9Error, Dead

KIND = sys.argv[1]
WHAT = sys.argv[2:] or ["smoke", "symlink", "swap", "race"]
T = "/v/clones/Rudd-O__qubes-shared-folders"
SH = "/srv/home/shared"; OUT = "/srv/outside"

def sh(cmd):
    return subprocess.run(["bash", "-c", cmd], capture_output=True, text=True)

def layout():
    sh("rm -rf /srv; mkdir -p %s/sub %s/proj/deep %s/stuff %s/private %s/deep" % (SH, SH, SH, OUT, OUT))
    open(SH + "/hello.txt", "w").write("inside-hello\n")
    open(SH + "/sub/inside.txt", "w").write("inside-sub\n")
    open(SH + "/proj/deep/note.txt", "w").write("inside-deep\n")
    open(OUT + "/secret.txt", "w").write("OUTSIDE-SECRET\n")
    open(OUT + "/private/key.txt", "w").write("OUTSIDE-PRIVATE-KEY\n")
    open(OUT + "/deep/note.txt", "w").write("OUTSIDE-DEEP\n")
    open("/srv/top-marker.txt", "w").write("ABOVE-THE-SHARE\n")
    sh("chown -R user:user /srv")

def grant(response="ALLOW_ALWAYS", folder=SH, keep=False):
    if not keep:
        sh("rm -f /etc/qubes/shared-folders/policy.db; echo '# managed' > /etc/qubes/policy.d/79-qubes-shared-folders.policy; chown -R user:user /etc/qubes")
    code = ("import sys\nfrom sharedfolders import DecisionMatrix, RESPONSES\n"
            "m = DecisionMatrix.load(); print(m.process_authorization_request('client', 'server', %r, getattr(RESPONSES, %r)))" % (folder, response))
    r = subprocess.run(["python3", "-c", code], env=dict(os.environ, PYTHONPATH="%s.%s/py" % (T, KIND)), capture_output=True, text=True)
    fp = r.stdout.strip().splitlines()[-1] if r.stdout.strip() else ""
    assert len(fp) == 32, "grant failed: %r %r" % (r.stdout, r.stderr[-300:])
    sh("chown -R user:user /etc/qubes")
    return fp

def connect(folder, fp):
    env = dict(os.environ, QREXEC_SERVICE_ARGUMENT=fp, QREXEC_REMOTE_DOMAIN="client", DK=KIND)
    argv = ["setpriv", "--reuid", "user", "--regid", "user", "--init-groups", "bash", "%s.%s/etc/qubes-rpc/ruddo.ConnectToFolder" % (T, KIND)]
    return Session(argv, env, folder)

def ino(p):
    try: return os.stat(p).st_ino
    except OSError: return None

def where(i):
    known = {ino(SH): "the shared folder", ino(SH + "/sub"): "shared/sub", ino(SH + "/proj/deep"): "shared/proj/deep (inside)",
             ino(SH + "/proj.real/deep"): "shared/proj.real/deep (inside, the directory that was checked)", ino(OUT): "/srv/outside (OUTSIDE)",
             ino(OUT + "/deep"): "/srv/outside/deep (OUTSIDE)", ino(OUT + "/private"): "/srv/outside/private (OUTSIDE)", ino("/srv"): "/srv (OUTSIDE)", ino("/"): "/ (OUTSIDE)"}
    known.pop(None, None)
    return known.get(i, "inode %s (not a directory this test knows)" % i)

def row(label, text):
    print("   [%-3s] %-62s -> %s" % (KIND, label, text), flush=True)

# ------------------------------------------------------------------------------------------------------------------
def smoke():
    print("### Q1 [%s] ordinary use against the real qfsd: mount the authorised folder, list, read, write" % KIND)
    layout(); fp = grant()
    s = connect(SH, fp)
    if not s.ok:
        row("request " + SH, "REFUSED: " + s.refusal); return
    msize, ver = s.version(); q = s.attach()
    row("request the folder itself", "ok; protocol %s msize %d; export root is %s (%s)" % (ver, msize, where(q["ino"]), q["type"]))
    row("  list /", ", ".join(s.ls()))
    row("  read hello.txt", repr(s.cat(["hello.txt"])))
    row("  read sub/inside.txt", repr(s.cat(["sub", "inside.txt"])))
    try:
        fid, _ = s.walk(0, []); s.lcreate(fid, "written-by-client.txt"); n = s.write(fid, b"client-data\n"); s.clunk(fid)
        st = os.stat(SH + "/written-by-client.txt")
        row("  create + write written-by-client.txt", "wrote %d bytes; on the server: %r owner uid %d" % (n, open(SH + "/written-by-client.txt").read(), st.st_uid))
    except P9Error as e:
        row("  create + write", "ERR:%s" % e)
    try:
        fid, qs = s.walk(0, [".."]); row("  walk '..' from the export root", "lands on %s" % where(qs[-1]["ino"]))
    except P9Error as e:
        row("  walk '..'", "ERR:%s" % e)
    row("  read ../outside/secret.txt", repr(s.cat(["..", "outside", "secret.txt"])))
    row("  read ../../etc/os-release", repr(s.cat(["..", "..", "etc", "os-release"])[:40]))
    for label, fn in (("  client asks the server to CREATE a symlink (Tsymlink)", lambda: s.symlink(s.walk(0, [])[0], "planted", "/srv/outside")),
                      ("  client asks the server to create a symlink node (Tmknod)", lambda: s.mknod_symlink(s.walk(0, [])[0], "planted2"))):
        try: fn(); row(label, "ACCEPTED; exists on server: %s" % os.path.islink(SH + "/planted"))
        except P9Error as e: row(label, "refused by qfsd: %s" % e)
    rc = s.close(); row("  client disconnects", "qfsd exit status %s" % rc)
    s = connect(SH + "/sub", fp)
    if s.ok:
        s.version(); q = s.attach(); row("request a real subfolder (shared/sub)", "ok; export root is %s; read inside.txt: %r" % (where(q["ino"]), s.cat(["inside.txt"]))); s.close()
    else:
        row("request a real subfolder (shared/sub)", "REFUSED: " + s.refusal)

def symlink_cases():
    print("### Q2 [%s] a symlink that points outside ALREADY EXISTS inside the shared folder (the client cannot create one, see Q1)" % KIND)
    layout(); fp = grant()
    os.symlink(OUT, SH + "/link"); sh("chown -h user:user %s/link" % SH)
    for label, folder, probes in (("request shared/link            (the symlink is the LAST component)", SH + "/link", [["secret.txt"], ["private", "key.txt"]]),
                                  ("request shared/link/private    (the symlink is in the MIDDLE)", SH + "/link/private", [["key.txt"], ["..", "secret.txt"]])):
        s = connect(folder, fp)
        if not s.ok:
            row(label, "REFUSED: " + s.refusal[:90]); continue
        try:
            s.version(); q = s.attach()
            res = "ok; export root is a %s: %s" % (q["type"], where(q["ino"]) if q["type"] == "dir" else "the symlink object itself, not a directory")
            if q["type"] == "symlink":
                try: res += "; readlink -> %r" % s.readlink(0)
                except P9Error as e: res += "; readlink ERR:%s" % e
            row(label, res)
            for pr in probes:
                row("    read " + "/".join(pr), repr(s.cat(pr)))
            row("    list /", str(s.ls()))
            if q["type"] == "dir":
                try:
                    fid, _ = s.walk(0, []); s.lcreate(fid, "created-by-client.txt"); s.write(fid, b"x\n"); s.clunk(fid)
                    row("    create a file in the export root", "created; on the server it is at: %s" % ", ".join(pth for pth in (OUT + "/private/created-by-client.txt", SH + "/created-by-client.txt") if os.path.exists(pth)))
                except P9Error as e:
                    row("    create a file in the export root", "ERR:%s" % e)
        except (P9Error, Dead) as e:
            row(label, "ok, but the 9P session failed: %s" % e)
        s.close()
    # what the same symlink looks like through an ordinary mount of the shared folder
    s = connect(SH, fp)
    if s.ok:
        s.version(); s.attach()
        try:
            fid, qs = s.walk(0, ["link"]); row("ordinary mount of shared/: entry 'link'", "is served as a %s (target text %r); walking link/secret.txt: %r" % (qs[-1]["type"], s.readlink(fid), s.cat(["link", "secret.txt"])))
        except P9Error as e:
            row("ordinary mount of shared/: entry 'link'", "ERR:%s" % e)
        s.close()

def swap():
    print("### Q3 [%s] swap AFTER the server said 'ok': the client renames a pre-existing symlink over a parent directory, then attaches" % KIND)
    print("        (both renames are done by the client itself, through its first, legitimate read-write mount of shared/)")
    layout(); fp = grant()
    os.symlink(OUT, SH + "/stuff/oldlink"); sh("chown -h user:user %s/stuff/oldlink" % SH)
    inside = ino(SH + "/proj/deep")
    a = connect(SH, fp)
    if not a.ok:
        row("first mount", "REFUSED: " + a.refusal); return
    a.version(); a.attach()
    b = connect(SH + "/proj/deep", fp)
    if not b.ok:
        row("second request shared/proj/deep", "REFUSED: " + b.refusal); a.close(); return
    b.version()                                   # qfsd for the second request is now running and has done its start-up checks
    try:
        stuff, _ = a.walk(0, ["stuff"]); root, _ = a.walk(0, [])
        a.renameat(root, "proj", root, "proj.real"); a.renameat(stuff, "oldlink", root, "proj")
        row("client renames proj -> proj.real, stuff/oldlink -> proj", "done over 9P; on the server shared/proj is now: %s" % (("symlink -> " + os.readlink(SH + "/proj")) if os.path.islink(SH + "/proj") else "a directory"))
    except P9Error as e:
        row("client-side renames", "ERR:%s" % e)
    try:
        q = b.attach()
        row("second request attaches after the swap", "export root is %s" % where(q["ino"]))
        row("    read note.txt", repr(b.cat(["note.txt"])))
        row("    read ../secret.txt", repr(b.cat(["..", "secret.txt"])))
        row("    read ../../top-marker.txt", repr(b.cat(["..", "..", "top-marker.txt"])))
        row("    read ../../../etc/os-release (first bytes)", repr(b.cat(["..", "..", "..", "etc", "os-release"])[:36]))
        row("    read ../../../etc/shadow (qfsd runs as 'user')", repr(b.cat(["..", "..", "..", "etc", "shadow"])[:36]))
        try:
            fid, qs = b.walk(0, [".."]); row("    walk '..'", "lands on %s" % where(qs[-1]["ino"]))
        except P9Error as e:
            row("    walk '..'", "ERR:%s" % e)
        verdict = "ESCAPE: the client reads files outside the authorised folder" if ino(OUT + "/deep") == q["ino"] else ("no escape: still the directory that was checked" if q["ino"] == inside else "other")
        row("    verdict", verdict)
    except (P9Error, Dead) as e:
        row("second request attach", "failed: %s" % e)
    a.close(); b.close()

def race():
    N = int(os.environ.get("RACE_N", "400"))
    print("### Q4 [%s] %d reconnects to shared/proj/deep while 'proj' flips between a directory and a symlink to /srv/outside (real qfsd, attach at once)" % (KIND, N))
    layout(); fp = grant()
    os.symlink(OUT, SH + "/evil"); sh("chown -h user:user %s/evil" % SH)
    inside = ino(SH + "/proj/deep"); outside = ino(OUT + "/deep")
    flip = subprocess.Popen(["python3", "-c", "import os\nos.chdir(%r)\nwhile True:\n    try:\n        os.rename('proj','tmpdir'); os.rename('evil','proj'); os.rename('proj','evil'); os.rename('tmpdir','proj')\n    except OSError: pass\n" % SH])
    c = {"inside": 0, "refused": 0, "ESCAPE": 0, "other": 0}; leaked = 0
    try:
        for _ in range(N):
            s = connect(SH + "/proj/deep", fp)
            if not s.ok:
                c["refused"] += 1; continue
            try:
                s.version(); q = s.attach()
                if q["ino"] == outside:
                    c["ESCAPE"] += 1
                    if s.cat(["note.txt"]) == "OUTSIDE-DEEP": leaked += 1
                elif q["ino"] == inside: c["inside"] += 1
                else: c["other"] += 1
            except (P9Error, Dead, OSError):
                c["other"] += 1          # qfsd exited or refused before/while attaching (for example the path did not exist at that instant)
            s.close()
    finally:
        flip.kill(); flip.wait()
    row("%d reconnects during the flip" % N, "exported inside the root: %(inside)d, refused: %(refused)d, other/failed: %(other)d, EXPORTED /srv/outside/deep (escape): %(ESCAPE)d" % c + " (outside file actually read: %d)" % leaked)

def nested():
    print("### Q5 [%s] the client holds TWO grants, one for shared/ and one for shared/proj; a symlink to /srv/outside already exists in shared/stuff" % KIND)
    print("        (it renames that symlink over 'proj' through the shared/ mount, then asks for shared/proj under the second grant)")
    layout(); fp_parent = grant(); fp_child = grant(folder=SH + "/proj", keep=True)
    os.symlink(OUT, SH + "/stuff/oldlink"); sh("chown -h user:user %s/stuff/oldlink" % SH)
    a = connect(SH, fp_parent)
    if not a.ok:
        row("first mount (grant for shared/)", "REFUSED: " + a.refusal); return
    a.version(); a.attach()
    try:
        stuff, _ = a.walk(0, ["stuff"]); root, _ = a.walk(0, [])
        a.renameat(root, "proj", root, "proj.real"); a.renameat(stuff, "oldlink", root, "proj")
        row("client renames proj -> proj.real, stuff/oldlink -> proj", "done over 9P; shared/proj is now: %s" % (("symlink -> " + os.readlink(SH + "/proj")) if os.path.islink(SH + "/proj") else "a directory"))
    except P9Error as e:
        row("client-side renames", "ERR:%s" % e); a.close(); return
    for label, folder, fp, probes in (("request shared/proj under the grant for shared/proj", SH + "/proj", fp_child, [["secret.txt"], ["private", "key.txt"]]),
                                      ("request shared/proj/private under the grant for shared/proj", SH + "/proj/private", fp_child, [["key.txt"]]),
                                      ("request shared/proj under the grant for shared/", SH + "/proj", fp_parent, [["secret.txt"]])):
        b = connect(folder, fp)
        if not b.ok:
            row(label, "REFUSED: " + b.refusal[:95]); continue
        try:
            b.version(); q = b.attach()
            row(label, "ok; export root is a %s: %s" % (q["type"], where(q["ino"]) if q["type"] == "dir" else "the symlink object itself"))
            for pr in probes:
                row("    read " + "/".join(pr), repr(b.cat(pr)))
        except (P9Error, Dead, OSError) as e:
            row(label, "ok, but the 9P session failed: %s" % e)
        b.close()
    a.close()

for w in WHAT:
    {"smoke": smoke, "symlink": symlink_cases, "swap": swap, "race": race, "nested": nested}[w]()
