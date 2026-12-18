#!/srv/lanes/venv-render/bin/python
import os
import sys
from pathlib import Path

os.environ.setdefault("PLAYWRIGHT_BROWSERS_PATH", "/srv/lanes/venv-render/ms-playwright")
from playwright.sync_api import sync_playwright

JS = """() => {
  const out = [];
  document.querySelectorAll('.markdown-body table').forEach((t, i) => {
    const over = t.scrollWidth - t.clientWidth;
    if (over <= 0) return;
    const avail = t.clientWidth;
    t.style.width = '1px';
    const rows = Array.from(t.querySelectorAll('tr'));
    const ncol = Math.max(...rows.map(r => r.children.length));
    const cols = [];
    for (let c = 0; c < ncol; c++) {
      let best = {w: 0, text: ''};
      rows.forEach(r => {
        const cell = r.children[c];
        if (!cell) return;
        const w = cell.getBoundingClientRect().width;
        if (w > best.w) best = {w: Math.round(w), text: cell.innerText.slice(0, 70)};
      });
      cols.push(best);
    }
    const total = Math.round(t.getBoundingClientRect().width);
    t.style.width = '';
    out.push({i, over, avail, minTotal: total, cols});
  });
  return out;
}"""

with sync_playwright() as p:
    browser = p.chromium.launch()
    for html in sys.argv[1:]:
        ctx = browser.new_context(viewport={"width": 390, "height": 900}, device_scale_factor=1)
        page = ctx.new_page()
        page.goto(Path(html).resolve().as_uri(), wait_until="load", timeout=60000)
        res = page.evaluate(JS)
        print("=== " + Path(html).parent.name)
        for t in res:
            print("  table#%d over=%d avail=%d min-content=%d" % (t["i"], t["over"], t["avail"], t["minTotal"]))
            for c, col in enumerate(t["cols"]):
                print("     col%d min=%4d  %r" % (c, col["w"], col["text"]))
        ctx.close()
    browser.close()
