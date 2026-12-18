#!/srv/lanes/venv-render/bin/python
import json
import os
import sys
from pathlib import Path

os.environ.setdefault("PLAYWRIGHT_BROWSERS_PATH", "/srv/lanes/venv-render/ms-playwright")
from playwright.sync_api import sync_playwright

ROOT = Path(sys.argv[1])
JS = """(openDetails) => {
  if (openDetails) document.querySelectorAll('details').forEach(d => d.open = true);
  const out = [];
  document.querySelectorAll('.markdown-body table').forEach((t, i) => {
    const r = t.getBoundingClientRect();
    if (r.width === 0 && r.height === 0) return;
    out.push({i, over: t.scrollWidth - t.clientWidth, head: (t.querySelector('tr') || t).innerText.slice(0, 50)});
  });
  return {tables: out, pageOver: document.documentElement.scrollWidth - window.innerWidth};
}"""

result = {}
with sync_playwright() as p:
    browser = p.chromium.launch()
    for html in sorted(ROOT.glob("*/*/page.html")):
        key = f"{html.parent.parent.name}/{html.parent.name}"
        result[key] = {}
        for label, width, open_details in (("phone", 390, False), ("phone-open", 390, True), ("desktop", 1280, False)):
            ctx = browser.new_context(viewport={"width": width, "height": 900}, device_scale_factor=1)
            page = ctx.new_page()
            page.goto(html.resolve().as_uri(), wait_until="load", timeout=60000)
            result[key][label] = page.evaluate(JS, open_details)
            ctx.close()
    browser.close()

json.dump(result, open(ROOT / "tables.json", "w"), indent=1)
for key, views in result.items():
    worst = {label: max([t["over"] for t in v["tables"]] + [0]) for label, v in views.items()}
    page_over = {label: v["pageOver"] for label, v in views.items()}
    print(f"{key:80s} phone {worst['phone']:5d}  phone-open {worst['phone-open']:5d}  desktop {worst['desktop']:5d}  page-over {page_over}")
