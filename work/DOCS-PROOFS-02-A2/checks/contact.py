
import os, sys, json
os.environ.setdefault("PLAYWRIGHT_BROWSERS_PATH", "/srv/lanes/venv-render/ms-playwright")
from playwright.sync_api import sync_playwright
L = "/srv/lanes/DOCS-PROOFS-02-A2"
dirs = json.loads(sys.argv[1]); shot = sys.argv[2]; width = int(sys.argv[3]); per = int(sys.argv[4]); outp = sys.argv[5]
os.makedirs(os.path.dirname(outp), exist_ok=True)
with sync_playwright() as p:
    b = p.chromium.launch()
    for k in range(0, len(dirs), per):
        chunk = dirs[k:k+per]
        cells = "".join(f'<div style="display:inline-block;vertical-align:top;width:{width}px;margin:6px;font:12px sans-serif"><div>{d.replace("QubesOS__","")}</div><img style="width:{width}px;border:1px solid #888" src="file://{L}/render-after/{d}/{shot}"></div>' for d in chunk)
        html = f'<html><body style="margin:0;background:#ddd;white-space:nowrap">{cells}</body></html>'
        hp = f"{outp}-{k//per}.html"
        open(hp, "w").write(html)
        pg = b.new_page(viewport={"width": (width + 14) * len(chunk) + 10, "height": 800})
        pg.goto("file://" + hp); pg.wait_for_load_state("networkidle")
        pg.screenshot(path=f"{outp}-{k//per}.png", full_page=True)
        pg.close()
    b.close()
print("ok")
