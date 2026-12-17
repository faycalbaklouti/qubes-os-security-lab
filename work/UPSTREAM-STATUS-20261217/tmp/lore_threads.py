
import json, sys, urllib.request, re, time
mids = json.load(sys.stdin)
UA = "upstream-status-check/1.0 (+lore thread status)"
out = {}
for fid, lst in mids.items():
    for mid in lst:
        url = f"https://lore.kernel.org/all/{mid}/t.atom"
        try:
            req = urllib.request.Request(url, headers={"User-Agent": UA})
            data = urllib.request.urlopen(req, timeout=60).read().decode("utf-8", "replace")
        except Exception as e:
            out.setdefault(fid, []).append({"mid": mid, "error": str(e)[:120]}); continue
        entries = re.findall(r"<entry>(.*?)</entry>", data, re.S)
        ents = []
        for e in entries:
            name = re.search(r"<name>(.*?)</name>", e, re.S)
            upd = re.search(r"<updated>(.*?)</updated>", e)
            title = re.search(r"<title>(.*?)</title>", e, re.S)
            link = re.search(r'<link\s+href="([^"]+)"', e)
            ents.append({"name": (name.group(1).strip() if name else "?"), "updated": (upd.group(1) if upd else ""), "title": (title.group(1).strip()[:120] if title else ""), "link": (link.group(1) if link else "")})
        out.setdefault(fid, []).append({"mid": mid, "title": (re.search(r"<title>(.*?)</title>", data, re.S) or [None, ""])[1][:120] if re.search(r"<title>(.*?)</title>", data, re.S) else "", "entries": ents})
        time.sleep(1)
print(json.dumps(out))
