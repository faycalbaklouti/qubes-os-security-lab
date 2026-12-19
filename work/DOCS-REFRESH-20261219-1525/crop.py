#!/srv/lanes/venv-render/bin/python
import json
import os
import sys
from pathlib import Path

os.environ.setdefault("PLAYWRIGHT_BROWSERS_PATH", "/srv/lanes/venv-render/ms-playwright")
from playwright.sync_api import sync_playwright

LANED = Path("/srv/lanes/DOCS-REFRESH-20261219-1525")
OUT = LANED / "renders" / "changed-spots"
OUT.mkdir(parents=True, exist_ok=True)

SPOTS = json.loads(Path(sys.argv[1]).read_text()) if len(sys.argv) > 1 else []

JS_FIND = """
([snippet, kinds]) => {
  const els = Array.from(document.querySelectorAll(kinds));
  const el = els.find(e => e.textContent.includes(snippet));
  if (!el) return null;
  el.scrollIntoView({block: 'center'});
  const r = el.getBoundingClientRect();
  return {x: r.left + scrollX, y: r.top + scrollY, w: r.width, h: r.height};
}
"""

def crop(page, snippet, kinds, path, margin_y=40, margin_x=16, pad_h=0):
    box = page.evaluate(JS_FIND, [snippet, kinds])
    if not box:
        print("NOT FOUND:", snippet[:50], path)
        return False
    width = page.viewport_size["width"]
    x = 0
    y = max(0, box["y"] - margin_y)
    h = box["h"] + 2 * margin_y + pad_h
    page.screenshot(path=str(path), full_page=True, clip={"x": x, "y": y, "width": width, "height": h})
    print("wrote", path.name, "box", {k: round(v) for k, v in box.items()})
    return True

with sync_playwright() as p:
    browser = p.chromium.launch()
    for spot in SPOTS:
        rdir, state, snippet, name, kinds = spot["dir"], spot["state"], spot["snippet"], spot["name"], spot.get("kinds", "p, tr, li, h1, h2, h3")
        uri = (LANED / "renders" / rdir / state / "page.html").resolve().as_uri()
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
            crop(page, snippet, kinds, OUT / f"{name}-{state}-{label}.png", pad_h=spot.get("pad_h", 0))
            ctx.close()
    browser.close()
