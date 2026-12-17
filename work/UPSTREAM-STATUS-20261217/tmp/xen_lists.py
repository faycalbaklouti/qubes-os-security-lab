
import json, re, urllib.request, html
UA = "Mozilla/5.0 (upstream-status-check)"
def get(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": UA}), timeout=60).read().decode("utf-8", "replace")
res = {}
d = json.loads(get("https://xenbits.xen.org/xsa/xsa.json"))
items = d[0]["xsas"] if isinstance(d, list) and isinstance(d[0], dict) and "xsas" in d[0] else d
recent = []
for x in items:
    num = x.get("xsa"); title = x.get("title", ""); pub = x.get("public_time", "") or x.get("public", "")
    recent.append((num, pub, title))
recent.sort(key=lambda t: int(t[0]) if str(t[0]).isdigit() else 0)
res["xsa_tail"] = recent[-25:]
for name, u in (("announce", "https://lists.xenproject.org/archives/html/xen-announce/2026-12/threads.html"), ("devel", "https://lists.xenproject.org/archives/html/xen-devel/2026-12/threads.html"), ("winpv", "https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/threads.html")):
    page = get(u)
    subs = re.findall(r'<li><strong><a name="(\d+)" href="([^"]+)">(.*?)</a></strong>,\s*<em>(.*?)</em>', page, re.S)
    res[name] = [(html.unescape(s[2]).strip(), html.unescape(s[3]).strip(), s[1]) for s in subs]
print(json.dumps(res))
