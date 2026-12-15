#!/usr/bin/python3
"""EXP-U28: make one doc-fix commit on its own branch from the clone's base commit.
Usage: mkpatch.py spec.json   (spec: branch, base, subject, body, edits:[{file, old, new}])"""
import json, subprocess, sys, pathlib
spec = json.load(open(sys.argv[1]))
run = lambda *a: subprocess.run(a, check=True, capture_output=True, text=True).stdout
run("git", "checkout", "-q", "-B", spec["branch"], spec["base"])
for e in spec["edits"]:
    p = pathlib.Path(e["file"]); t = p.read_text()
    n = t.count(e["old"])
    if n != 1:
        sys.exit("%s: expected exactly one match, found %d for %r" % (e["file"], n, e["old"][:80]))
    p.write_text(t.replace(e["old"], e["new"]))
    run("git", "add", e["file"])
env_id = ["-c", "user.name=faycalbaklouti", "-c", "user.email=133955468+faycalbaklouti@users.noreply.github.com"]
subprocess.run(["git"] + env_id + ["commit", "-q", "--no-gpg-sign", "-m", spec["subject"] + "\n\n" + spec["body"]], check=True)
out = run("git", "format-patch", "-1", "-o", "../patches", "--start-number", str(spec.get("n", 1)))
print(out.strip())
print(run("git", "show", "--stat", "--format=%H %an <%ae>%n%s", "HEAD"))
