import sys, tempfile
from pathlib import Path
sys.path.insert(0, "/srv/lanes/tools")
import render_md as rm
from playwright.sync_api import sync_playwright
root = Path(sys.argv[1])
paths = [root / p for p in sys.argv[2:]]
with sync_playwright() as p:
    browser = p.chromium.launch()
    for path in paths:
        d = rm.parse(path, root)
        with tempfile.TemporaryDirectory(dir="/srv/lanes/tools") as tmp:
            f = Path(tmp) / "page.html"
            f.write_text(rm.page_html(d, "blob"), encoding="utf-8")
            page = browser.new_page(viewport={"width": rm.PHONE, "height": 900})
            page.goto(f.as_uri(), wait_until="domcontentloaded", timeout=60000)
            rows = page.evaluate("[...document.querySelectorAll('table[data-line]')].map(t => [+t.dataset.line, t.scrollWidth, t.clientWidth])")
            page.close()
        wide = [r for r in rows if r[1] > r[2] + 1]
        print(f"{path.parent.name}: {len(rows)} tables, {len(wide)} wider than the phone: " + ", ".join(f"line {l} {sw}/{cw}px" for l, sw, cw in wide))
    browser.close()
