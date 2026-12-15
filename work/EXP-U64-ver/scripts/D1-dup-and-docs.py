#!/usr/bin/env python3
"""EXP-U64-ver: re-run the duplicate searches and save the design-doc and
source excerpts the verdicts rest on. Runs on aws2; reads the tracker, the
judge queue and the AEM clone on aws over ssh. Writes two logs."""
import html
import json
import re
import subprocess
import sys
import time
import urllib.parse
import urllib.request

OUT = sys.argv[1]
W = "/srv/lanes/EXP-U64-ver/work"
CB = W + "/repos/coreboot"
SB = W + "/repos/seabios"
RUNS = "/srv/qubes-lab/runs/completion-20261212"


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "exp-u64-ver-dupcheck"})
    with urllib.request.urlopen(req, timeout=40) as r:
        return r.read().decode("utf-8", "replace")


def gerrit(query, n=50):
    url = "https://review.coreboot.org/changes/?" + urllib.parse.urlencode({"q": query, "n": n})
    body = get(url)
    return json.loads(body.split("\n", 1)[1])


def sh(cmd):
    p = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=120)
    return p.stdout + p.stderr


def section(f, title):
    f.write("\n## " + title + "\n")


now = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
with open(OUT + "/D1-duplicate-check.txt", "w") as f:
    f.write(f"EXP-U64-ver duplicate check, run {now} on {sh('hostname').strip()}\n")

    section(f, "coreboot Gerrit: every change touching src/security/tpm/tspi/crtm.c")
    for c in gerrit('file:"src/security/tpm/tspi/crtm.c"'):
        f.write(f"{c['_number']:>6} {c['status']:<9} {c['updated'][:10]} {c['subject']}\n")

    section(f, "coreboot Gerrit: open changes mentioning CRTM or bootblock measurement")
    for q in ['status:open project:coreboot "crtm"', 'status:open project:coreboot "measure bootblock"']:
        res = gerrit(q)
        f.write(f"query {q!r}: {len(res)} result(s)\n")
        for c in res:
            f.write(f"{c['_number']:>6} {c['status']:<9} {c['updated'][:10]} {c['subject']}\n")

    section(f, "SeaBIOS Gerrit (project seabios): changes whose subject names tpm, tcg, cbfs or payload")
    res = gerrit("project:seabios", n=300)
    f.write(f"{len(res)} changes listed\n")
    for c in res:
        s = c["subject"].lower()
        if any(k in s for k in ("tpm", "tcg", "cbfs", "payload", "measure")):
            f.write(f"{c['_number']:>6} {c['status']:<9} {c['updated'][:10]} {c['subject']}\n")

    section(f, "SeaBIOS list archive (hyperkitty search)")
    hit = re.compile(r'<span class="thread-title">\s*<a name="[^"]+"\s*href="([^"]+)"\s*>([^<]+)</a>'
                     r'\s*</span>\s*<div>\s*by ([^<]+?)\s*</div>')
    for q in ["cbfs_run_payload", "img/ tpm", "tpm payload measure"]:
        rows, page = [], 1
        while True:
            url = "https://mail.coreboot.org/hyperkitty/search?" + urllib.parse.urlencode(
                {"mlist": "seabios@seabios.org", "q": q, "page": page})
            body = get(url)
            found = hit.findall(body)
            rows += found
            if not found or f"page={page + 1}" not in body:
                break
            page += 1
        total = re.search(r"([0-9]+) messages?", body)
        f.write(f"query {q!r}: archive reports {total.group(1) if total else '?'} message(s), "
                f"{len(rows)} extracted\n")
        for href, subject, sender in rows:
            f.write(f"  {html.unescape(' '.join(subject.split()))} | {html.unescape(sender)} | https://mail.coreboot.org{href}\n")

    section(f, "GitHub issue search (anonymous API)")
    for q in ["repo:Dasharo/dasharo-issues MeasureVariables",
              "repo:Dasharo/dasharo-issues SortBuf",
              "repo:Dasharo/dasharo-issues UserAuthentication",
              "repo:Dasharo/dasharo-issues seabios tpm payload",
              "repo:QubesOS/qubes-issues seabios measured",
              "cbfs_run_payload"]:
        url = "https://api.github.com/search/issues?" + urllib.parse.urlencode({"q": q, "per_page": 10})
        try:
            j = json.loads(get(url))
            items = [(i["html_url"], i["title"][:70], i["state"]) for i in j.get("items", [])]
            f.write(f"query {q!r}: total_count={j.get('total_count')} {items}\n")
        except Exception as e:
            f.write(f"query {q!r}: ERROR {e}\n")
        time.sleep(7)

    section(f, "Our own submissions and queue (aws)")
    f.write(sh(f"ssh -o ConnectTimeout=15 aws 'grep -c . /srv/qubes-lab/tracker/docs/submissions.md; "
               f"grep -n -i -E \"seabios|coreboot|dasharo|edk2|cbfs\" /srv/qubes-lab/tracker/docs/submissions.md "
               f"|| echo \"no seabios/coreboot/dasharo/edk2/cbfs line in submissions.md\"; "
               f"cd {RUNS}/JUDGE-QUEUE && ls items claimed done held | grep -i -E \"seabios|coreboot|dasharo|edk2|cbfs|u64\" "
               f"|| echo \"no seabios/coreboot/dasharo/edk2/cbfs/u64 entry in the judge queue\"'"))

with open(OUT + "/D2-design-and-source.txt", "w") as f:
    f.write(f"EXP-U64-ver design docs and source excerpts, collected {now}\n")
    section(f, "coreboot " + sh(f"git -C {CB} log -1 --format='%H %cd'").strip())
    f.write(sh(f"cd {CB} && sed -n 7,19p src/lib/Kconfig.cbfs_verification"))
    f.write(sh(f"cd {CB} && sed -n 70,105p src/security/tpm/tspi/crtm.c"))
    f.write(sh(f"cd {CB} && sed -n 184,196p util/cbfstool/cbfstool.c"))
    section(f, "coreboot CL 89691 (the only change to the bootblock lookup in crtm.c)")
    try:
        body = get("https://review.coreboot.org/changes/89691?o=CURRENT_REVISION&o=CURRENT_COMMIT")
        c = json.loads(body.split("\n", 1)[1])
        rev = c["revisions"][c["current_revision"]]
        f.write(f"status={c['status']} submitted={c.get('submitted', '')[:19]}\n{rev['commit']['message']}\n")
    except Exception as e:
        f.write(f"ERROR {e}\n")
    section(f, "SeaBIOS " + sh(f"git -C {SB} log -1 --format='%H %cd'").strip())
    f.write(sh(f"cd {SB} && sed -n 20,25p docs/Contributing.md"))
    f.write(sh(f"cd {SB} && grep -n -A7 '^boot_cbfs' src/boot.c; sed -n 905,911p src/boot.c; sed -n 932,937p src/boot.c"))
    f.write(sh(f"cd {SB} && sed -n 503,525p src/fw/coreboot.c"))
    f.write(sh(f"cd {SB} && sed -n 134,143p src/optionroms.c"))
    f.write(sh(f"cd {SB} && sed -n 1286,1335p src/tcgbios.c"))
    section(f, "Qubes Anti Evil Maid (qubes-antievilmaid clone on aws)")
    f.write(sh("ssh -o ConnectTimeout=15 aws 'd=/srv/qubes-lab/repos/qubes-antievilmaid; "
               "git -C $d log -1 --format=\"%H %cd\"; sed -n 1,16p $d/etc/anti-evil-maid.conf; "
               "sed -n 1,6p $d/README; sed -n 60,72p $d/README; sed -n 298,305p $d/README'"))
print("ok")
