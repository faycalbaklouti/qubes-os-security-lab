import json, os, re, socket, urllib.request, urllib.parse, urllib.error, html

BASE = "/srv/qubes-lab/runs/completion-20261212/R3"
ARCH = f"{BASE}/mail-archives"

def http_get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (X11; Linux x86_64; rv:128.0) Gecko/20100101 Firefox/128.0"})
    with urllib.request.urlopen(req, timeout=25) as r:
        return r.status, r.read().decode("utf-8", "replace")

# 1. Parse MHonArc threads.html for xen-devel and win-pv-devel
def parse_mhonarc(list_name, base_url, html_path):
    txt = open(html_path, encoding="utf-8", errors="replace").read()
    # Find lines mentioning faycalbaklouti or any msgNNNNN.html around them
    # Better: parse <li> blocks or find every <a name="NNNNN" href="msgNNNNN.html">Subject</a> ... <em>Author</em>
    entries = []
    for m in re.finditer(r'<a\s+name="(\d+)"\s+href="(msg\d+\.html)">(.*?)</a>.*?<em>(.*?)</em>', txt, re.S):
        num, href, subj, auth = m.groups()
        subj_clean = html.unescape(re.sub(r'<[^>]+>', '', subj)).strip()
        auth_clean = html.unescape(re.sub(r'<[^>]+>', '', auth)).strip()
        entries.append({"num": num, "href": href, "subject": subj_clean, "author": auth_clean, "pos": m.start()})
    # Find all subjects tied to faycalbaklouti (including Re: <subject>)
    our_subjects = set()
    for e in entries:
        if "faycalbaklouti" in e["author"].lower() or "uugzozefng" in e["author"].lower():
            base_s = re.sub(r'^(Re:\s*)+', '', e["subject"], flags=re.I)
            base_s = re.sub(r'^\[RFC PATCH[^\]]*\]\s*', '', base_s, flags=re.I).strip()
            if len(base_s) >= 8:
                our_subjects.add(base_s.lower())
    matched = []
    for e in entries:
        is_ours = "faycalbaklouti" in e["author"].lower() or "uugzozefng" in e["author"].lower()
        s_low = e["subject"].lower()
        matches_subj = any(osub in s_low for osub in our_subjects)
        if is_ours or matches_subj:
            e_copy = dict(e)
            e_copy["is_ours"] = is_ours
            e_copy["url"] = base_url + e["href"]
            if not is_ours:
                try:
                    st, body = http_get(e_copy["url"])
                    with open(f"{ARCH}/{list_name}-{e['href']}", "w") as f:
                        f.write(body)
                    # extract Message-Id and pre body
                    mid_m = re.search(r'<!--X-Message-Id:\s*([^>]+?)\s*-->', body)
                    irt_m = re.search(r'<!--X-Reference:\s*([^>]+?)\s*-->', body)
                    date_m = re.search(r'<!--X-Date:\s*([^>]+?)\s*-->', body)
                    pre_m = re.findall(r'<pre[^>]*>(.*?)</pre>', body, re.S)
                    e_copy["msgid"] = html.unescape(mid_m.group(1)) if mid_m else ""
                    e_copy["ref"] = html.unescape(irt_m.group(1)) if irt_m else ""
                    e_copy["date"] = html.unescape(date_m.group(1)) if date_m else ""
                    e_copy["body_text"] = "\n".join(html.unescape(re.sub(r'<[^>]+>', '', p)) for p in pre_m)[:4000]
                except Exception as ex:
                    e_copy["fetch_error"] = repr(ex)
            matched.append(e_copy)
    return {"total_entries": len(entries), "our_subjects_count": len(our_subjects), "matched": matched}

xen_res = parse_mhonarc("xen-devel", "https://lists.xenproject.org/archives/html/xen-devel/2026-12/", f"{ARCH}/xen-devel-2026-12.dat")
winpv_res = parse_mhonarc("win-pv-devel", "https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/", f"{ARCH}/win-pv-devel-2026-12.dat")

print("=== XEN-DEVEL MATCHED ===")
print(f"Total entries in Dec 2026: {xen_res['total_entries']}, matched: {len(xen_res['matched'])}")
for m in xen_res["matched"]:
    tag = "OURS" if m["is_ours"] else "REPLY"
    print(f"  [{tag}] {m['href']} | {m['author']} | {m['subject']}")
    if not m["is_ours"]:
        print(f"    date={m.get('date')} msgid=<{m.get('msgid')}> ref=<{m.get('ref')}>")
        print("    body:", m.get("body_text", "").replace("\n", "\n    ")[:1500])

print("\n=== WIN-PV-DEVEL MATCHED ===")
print(f"Total entries in Dec 2026: {winpv_res['total_entries']}, matched: {len(winpv_res['matched'])}")
for m in winpv_res["matched"]:
    tag = "OURS" if m["is_ours"] else "REPLY"
    print(f"  [{tag}] {m['href']} | {m['author']} | {m['subject']}")
    if not m["is_ours"]:
        print(f"    date={m.get('date')} msgid=<{m.get('msgid')}> ref=<{m.get('ref')}>")
        print("    body:", m.get("body_text", "").replace("\n", "\n    ")[:1500])

# Also check win-pv-devel entire threads.html for any mention of xencrsh or xenvif in Dec 2026!
winpv_txt = open(f"{ARCH}/win-pv-devel-2026-12.dat", encoding="utf-8", errors="replace").read()
print("\n=== ALL WIN-PV-DEVEL DEC 2026 ENTRIES MENTIONING xencrsh / xenvif / faycalbaklouti ===")
for m in re.finditer(r'<a\s+name="(\d+)"\s+href="(msg\d+\.html)">(.*?)</a>.*?<em>(.*?)</em>', winpv_txt, re.S):
    num, href, subj, auth = m.groups()
    sc = html.unescape(re.sub(r'<[^>]+>', '', subj)).strip()
    ac = html.unescape(re.sub(r'<[^>]+>', '', auth)).strip()
    if any(k in sc.lower() or k in ac.lower() for k in ["xencrsh", "xenvif", "faycal", "gso", "vpd", "blkif"]):
        print(f"  {href} | {ac} | {sc}")

# 2. Check GRUB (GNU + freedesktop lore)
grub_gnu_txt = open(f"{ARCH}/grub-gnu-2026-12.dat", encoding="utf-8", errors="replace").read()
print("\n=== GRUB GNU DEC 2026 MATCHES ===")
for line in grub_gnu_txt.splitlines():
    if any(k in line.lower() for k in ["faycal", "multiboot", "cmdline", "loader fixes", "uugzozefng"]):
        print(" ", line.strip()[:200])

for qurl in [
    "https://lore.freedesktop.org/grub-devel/?q=faycalbaklouti",
    "https://lore.freedesktop.org/grub-devel/?q=multiboot_elfxx",
    "https://lore.freedesktop.org/grub-devel/179706402945.2837119.16591537542667985791@proton.me/",
    "https://lore.freedesktop.org/grub-devel/new.atom",
]:
    try:
        st, body = http_get(qurl)
        print(f"FDO {qurl} -> {st} ({len(body)}B), has_faycal={'faycal' in body.lower()}, has_multiboot={'multiboot' in body.lower()}")
    except Exception as e:
        print(f"FDO {qurl} -> {repr(e)}")

# 3. Check Codeberg wyng-311, waterfish, and tracker proofs for Devuan & Alpine URLs
wyng = json.load(open(f"{ARCH}/codeberg-wyng-311.dat"))
wyng_c = json.load(open(f"{ARCH}/codeberg-wyng-311-comments.dat"))
print("\n=== CODEBERG tasket/wyng-backup#311 ===")
print("state:", wyng.get("state"), "title:", wyng.get("title"), "updated:", wyng.get("updated_at"), "comments:", len(wyng_c))
for c in wyng_c:
    print(f"  [{c.get('created_at')}] {c.get('user',{}).get('login')}: {c.get('body','')[:400]}")

wf_repos = json.load(open(f"{ARCH}/codeberg-waterfish.dat"))
print("\n=== CODEBERG waterfish repos ===")
for r in wf_repos:
    print(f"  {r.get('full_name')} | updated_at={r.get('updated_at')} | open_issues={r.get('open_issues_count')} | open_prs={r.get('open_pr_counter')}")

for pdir in ["waterfish__allinone__mail-series", "ayakael__qports__mail-series"]:
    pfile = f"/srv/qubes-lab/tracker/proofs/{pdir}/README.md"
    if os.path.exists(pfile):
        print(f"\n=== TRACKER PROOF {pdir} (head 25 lines) ===")
        for ln in open(pfile).read().splitlines()[:25]:
            print(" ", ln)

