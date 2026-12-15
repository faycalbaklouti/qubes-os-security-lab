import urllib.request, urllib.error, json, os, re, socket

os.makedirs("/srv/qubes-lab/runs/completion-20261212/R3/mail-archives", exist_ok=True)

URLS = {
    "xen-devel-2026-12": "https://lists.xenproject.org/archives/html/xen-devel/2026-12/threads.html",
    "xen-devel-2026-12-idx": "https://lists.xenproject.org/archives/html/xen-devel/2026-12/index.html",
    "win-pv-devel-2026-12": "https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/threads.html",
    "lore-test-once": "https://lore.kernel.org/all/179702178325.2144882.12541772547559263173@proton.me/",
    "grub-gnu-2026-12": "https://lists.gnu.org/archive/html/grub-devel/2026-12/threads.html",
    "grub-fdo-lore": "https://lore.freedesktop.org/grub-devel/",
    "grub-fdo-pipermail": "https://lists.freedesktop.org/archives/grub-devel/",
    "devuan-lists": "https://mailinglists.dyne.org/cgi-bin/mailman/listinfo",
    "alpine-lists": "https://lists.alpinelinux.org/archives/list/",
    "codeberg-wyng-311": "https://codeberg.org/api/v1/repos/tasket/wyng-backup/issues/311",
    "codeberg-wyng-311-comments": "https://codeberg.org/api/v1/repos/tasket/wyng-backup/issues/311/comments",
    "codeberg-waterfish": "https://codeberg.org/api/v1/users/waterfish/repos",
}

results = {}
for name, url in URLS.items():
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (X11; Linux x86_64; rv:128.0) Gecko/20100101 Firefox/128.0"})
    try:
        with urllib.request.urlopen(req, timeout=25) as resp:
            body = resp.read()
            path = f"/srv/qubes-lab/runs/completion-20261212/R3/mail-archives/{name}.dat"
            with open(path, "wb") as f:
                f.write(body)
            txt = body.decode("utf-8", "replace")
            results[name] = {
                "status": resp.status,
                "final_url": resp.geturl(),
                "bytes": len(body),
                "anubis": ("anubis" in txt.lower() or "making sure you're not a bot" in txt.lower()),
                "sample": txt[:300].replace("\n", " "),
            }
    except urllib.error.HTTPError as e:
        body = e.read()
        txt = body.decode("utf-8", "replace")
        results[name] = {
            "status": e.code,
            "error": str(e),
            "bytes": len(body),
            "anubis": ("anubis" in txt.lower() or "making sure you're not a bot" in txt.lower()),
            "sample": txt[:300].replace("\n", " "),
        }
    except Exception as e:
        results[name] = {"error": repr(e)}

print(json.dumps(results, indent=2))

