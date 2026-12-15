import json
import re
import time
import urllib.parse
import urllib.request

tok = open("/home/user/ghub").read().strip()
H = {"Authorization": "token " + tok, "Accept": "application/vnd.github+json"}


def get(u):
    for attempt in range(5):
        try:
            return json.load(urllib.request.urlopen(urllib.request.Request(u, headers=H)))
        except urllib.error.HTTPError as e:
            if e.code in (403, 429):
                time.sleep(30)
                continue
            raise


def pages(u):
    out, page = [], 1
    while True:
        r = get(f"{u}{'&' if '?' in u else '?'}per_page=100&page={page}")
        out += r
        if len(r) < 100:
            return out
        page += 1


REPO = "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/"
A1 = "advisories/01-in-qubes-threat-model-qsb/"
A2 = "advisories/02-outside-threat-model-worth-fixing/"
R = "advisories/retracted/"
MOVES = {}
for n in ["00b-CRITICAL-qemu-stubdom-vram-overflow-and-mapcache-uaf.md", "00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md",
          "00e-CRITICAL-reverse-boundary-xen-netfront-blkfront-usbip-ring0.md", "00f-HIGH-xen-ring-minus-1-guest-host-panics.md",
          "03-HIGH-paranoid-backup-restore-tag-escalation-and-dup-ip.md", "06-MEDIUM-nftables-forward-missing-iifgroup2-vpn-injection.md"]:
    MOVES[A1 + n] = R + "RETRACTED-" + n
MOVES[A2 + "19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md"] = R + "RETRACTED-19-HIGH-OPTIN-sys-gui-device-backend-domain-check.md"
MOVES[A2 + "21-MEDIUM-dom0-appicons-path-traversal.md"] = A2 + "21-LOW-dom0-appicons-path-traversal.md"
MOVES[A2 + "27-HIGH-LOCAL-qubes-guid-setuid-heap-overflow.md"] = A2 + "27-LOW-LOCAL-qubes-guid-setuid-heap-overflow.md"
MOVES[A2 + "28-HIGH-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md"] = A2 + "28-LOW-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md"
MOVES[A2 + "29-HIGH-OPTIN-gui-agent-sys-gui-clipboard-and-window-flags-overflows.md"] = A2 + "29-LOW-OPTIN-gui-agent-sys-gui-clipboard-and-window-flags-overflows.md"
MOVES[A1 + "00a-CRITICAL-xen-ioreq-p2m-host-page-uaf.md"] = A1 + "00a-HIGH-xen-ioreq-p2m-host-page-uaf.md"
MOVES[A1 + "00d-CRITICAL-xen-netback-multiqueue-mcast-double-free-and-panics.md"] = A1 + "06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md"
BASES = {old.split("/")[-1]: (old, new) for old, new in MOVES.items()}

# 1. candidate items
items = {}
for q in ["author:faycalbaklouti qubes-os-security-lab is:issue", "author:faycalbaklouti qubes-os-security-lab is:pr",
          "commenter:faycalbaklouti qubes-os-security-lab is:issue", "commenter:faycalbaklouti qubes-os-security-lab is:pr",
          "author:faycalbaklouti is:issue", "author:faycalbaklouti is:pr org:QubesOS", "commenter:faycalbaklouti org:QubesOS",
          "author:faycalbaklouti is:pr -org:QubesOS -user:algebraSystems -user:algebraSystem -user:dfmbrollins"]:
    page = 1
    while True:
        r = get("https://api.github.com/search/issues?per_page=100&page=%d&q=%s" % (page, urllib.parse.quote(q)))
        for i in r["items"]:
            items[i["html_url"]] = i
        if len(r["items"]) < 100:
            break
        page += 1
    time.sleep(3)
items = {u: i for u, i in items.items() if not any(x in u for x in ("faycalbaklouti/qubes-os-security-lab", "algebraSystem", "dfmbrollins"))}
print("items", len(items))

URLRE = re.compile(r"https?://[^\s)\]>\"'`]+")


def find(text):
    out = []
    for m in URLRE.finditer(text or ""):
        url = m.group(0)
        for base, (old, new) in BASES.items():
            if base in url:
                newurl = url.replace(old, new) if old in url else url.replace(base, new.split("/")[-1]).replace(
                    old.rsplit("/", 1)[0], new.rsplit("/", 1)[0])
                out.append((url, newurl, base))
    for base, (old, new) in BASES.items():
        if base in (text or "") and not any(b == base for _, _, b in out):
            out.append(("(file name in text, no URL)", REPO + new, base))
    return out


hits = []
for url, i in sorted(items.items()):
    repo = i["repository_url"].split("/repos/")[1]
    num = i["number"]
    comments = pages(i["comments_url"])
    review = []
    if "pull_request" in i:
        review = pages(f"https://api.github.com/repos/{repo}/pulls/{num}/comments")
        review += [x for x in pages(f"https://api.github.com/repos/{repo}/pulls/{num}/reviews") if x.get("body")]
    others = [c for c in comments + review if c["user"]["login"] != "faycalbaklouti"]
    sources = []
    if i["user"]["login"] == "faycalbaklouti":
        sources.append(("body", i.get("body") or ""))
    for c in comments + review:
        if c["user"]["login"] == "faycalbaklouti":
            sources.append((f"comment {c['id']} ({c.get('html_url')})", c.get("body") or ""))
    for where, text in sources:
        for old_url, new_url, base in find(text):
            line = next((l for l in text.splitlines() if base in l), "")
            chunks = [line[k:k + 60] for k in range(0, max(len(line) - 60, 1), 30)] if len(line) >= 60 else [line]
            quoted_by = sorted({c["user"]["login"] for c in others
                                if base in (c.get("body") or "") or any(ch and ch in (c.get("body") or "") for ch in chunks)})
            hits.append({"item": f"{repo}#{num}", "state": i["state"], "where": where, "old_url": old_url, "new_url": new_url,
                         "quoted_by_others": quoted_by, "action": "do not edit" if quoted_by else "can be edited"})
    time.sleep(0.5)
json.dump({"checked": "2026-12-12", "query": "author/commenter:faycalbaklouti qubes-os-security-lab (issues and PRs), widened to all issues and PRs by faycalbaklouti and all QubesOS items commented on by faycalbaklouti, because GitHub search matched only 13 items for the narrow query",
           "items_searched": len(items), "moved_paths": MOVES, "hits": hits},
          open("/tmp/opencode/completion-20261212/K/external-old-links.json", "w"), indent=1)
for h in hits:
    print(h["item"], h["where"][:40], h["old_url"][-70:], h["action"], h["quoted_by_others"])
print(len(hits))
