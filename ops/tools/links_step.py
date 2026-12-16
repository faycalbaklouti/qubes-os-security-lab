#!/usr/bin/env python3
"""Fill an item's links to other queue items once those are posted, before any judge reads it (16 Dec, #1029: a fix split
across two repositories, whose second PR and whose reply link the PRs posted before them).

An item names them as "fill_links": {"PLACEHOLDER": "<item id>"}; the placeholder text in the item's own files becomes that
item's result URL from its done marker. The pre-judge launcher doesn't list an item while its fill_links map is non-empty."""
import subprocess
import sys

SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
FILL = r'''
import glob, hashlib, json, os, re, sys, time
Q = sys.argv[1] if len(sys.argv) > 1 else "/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE"
RESULT = re.compile(r"^- result: (https://github\.com/\S+)\s*$", re.M)
for p in sorted(glob.glob(Q + "/items/*.json")):
    i = os.path.basename(p)[:-5]
    try:
        it = json.load(open(p))
    except ValueError:
        continue
    links = it.get("fill_links")
    if not isinstance(links, dict) or not links or any(os.path.exists(f"{Q}/{d}/{i}.md") for d in ("done", "held")):
        continue
    urls = {}
    for ph, dep in links.items():
        done = f"{Q}/done/{dep}.md"
        m = RESULT.search(open(done).read()) if os.path.exists(done) else None
        if not m:
            break
        urls[ph] = m.group(1)
    else:
        files = [f for f in [it.get(k) for k in ("body_file", "reply_file", "title_file")] + list(it.get("planned") or [])
                 if isinstance(f, str) and os.path.isfile(f) and not f.endswith(".bundle")]
        for f in dict.fromkeys(files):
            text = open(f).read()
            new = text
            for ph, url in urls.items():
                new = new.replace(ph, url)
            if new != text:
                open(f + ".tmp", "w").write(new)
                os.replace(f + ".tmp", f)
        if it.get("body_sha256") and it.get("body_file") and os.path.isfile(it["body_file"]):
            it["body_sha256"] = hashlib.sha256(open(it["body_file"], "rb").read()).hexdigest()
        it["links_filled"] = urls
        it["fill_links"] = {}
        it["notes"] = (it.get("notes") or "") + " Pipeline (links_step.py, %s): links to the posted items filled: %s; nothing else changed." % (
            time.strftime("%Y-%m-%dT%H:%MZ", time.gmtime()), ", ".join("%s=%s" % kv for kv in urls.items()))
        json.dump(it, open(p + ".tmp", "w"), indent=1)
        os.replace(p + ".tmp", p)
        print("LINKS-FILLED %s %s" % (i, " ".join(urls.values())))
'''


def main():
    p = subprocess.run(SSH + ['aws', 'python3 -'], input=FILL, capture_output=True, text=True, timeout=120)
    sys.stdout.write(p.stdout)
    if p.returncode:
        print('LINKS-FAIL ' + p.stderr.strip()[-300:].replace('\n', ' | '), flush=True)
    return 0


if __name__ == '__main__':
    sys.exit(main())
