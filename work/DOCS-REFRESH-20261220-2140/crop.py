#!/srv/lanes/venv-render/bin/python
import json
import os
import sys
from pathlib import Path

os.environ.setdefault("PLAYWRIGHT_BROWSERS_PATH", "/srv/lanes/venv-render/ms-playwright")
from playwright.sync_api import sync_playwright

LANED = Path("/srv/lanes/DOCS-REFRESH-20261220-2140")
OUT = LANED / "renders" / "changed-spots"
OUT.mkdir(parents=True, exist_ok=True)

SPOTS = json.loads(Path(sys.argv[1]).read_text())

JS_FIND = """
([snippet, endSnippet, kinds]) => {
  const els = Array.from(document.querySelectorAll(kinds));
  const a = els.find(e => e.textContent.includes(snippet));
  if (!a) return null;
  const b = endSnippet ? els.find(e => e.textContent.includes(endSnippet)) : a;
  if (!b) return null;
  a.scrollIntoView({block: 'center'});
  const ra = a.getBoundingClientRect(), rb = b.getBoundingClientRect();
  const top = Math.min(ra.top, rb.top) + scrollY, bottom = Math.max(ra.bottom, rb.bottom) + scrollY;
  return {y: top, h: bottom - top};
}
"""

def shot(page, spot, path):
    box = page.evaluate(JS_FIND, [spot["snippet"], spot.get("end"), spot.get("kinds", "p, tr, li, h1, h2, h3")])
    if not box:
        print("NOT FOUND:", spot["snippet"][:60], path.name)
        return
    y = max(0, box["y"] - 40)
    page.screenshot(path=str(path), full_page=True, clip={"x": 0, "y": y, "width": page.viewport_size["width"], "height": box["h"] + 80})
    print("wrote", path.name, "h", round(box["h"]))

with sync_playwright() as p:
    browser = p.chromium.launch()
    for spot in SPOTS:
        uri = (LANED / "renders" / spot["dir"] / spot["state"] / "page.html").resolve().as_uri()
        for label, width, scheme in [("desktop-light", 1280, "light"), ("desktop-dark", 1280, "dark"), ("phone-light", 390, "light"), ("phone-dark", 390, "dark")]:
            if spot.get("only") and label not in spot["only"]:
                continue
            ctx = browser.new_context(viewport={"width": width, "height": 900}, color_scheme=scheme, device_scale_factor=1)
            page = ctx.new_page()
            page.goto(uri, wait_until="domcontentloaded", timeout=60000)
            try:
                page.wait_for_load_state("load", timeout=15000)
            except Exception:
                pass
            page.evaluate("document.fonts.ready.then(() => true)")
            shot(page, spot, OUT / f"{spot['name']}-{spot['state']}-{label}.png")
            ctx.close()
    browser.close()
