#!/srv/lanes/venv-render/bin/python
import os
import sys
from pathlib import Path

os.environ.setdefault("PLAYWRIGHT_BROWSERS_PATH", "/srv/lanes/venv-render/ms-playwright")
from playwright.sync_api import sync_playwright

ROOT = Path(sys.argv[1])
names = sys.argv[2:]
JS = """() => {
  const res = [];
  document.querySelectorAll('.markdown-body table').forEach((t, i) => {
    const over = t.scrollWidth - t.clientWidth;
    if (over <= 0) return;
    const cols = {};
    t.querySelectorAll('tr').forEach(tr => {
      Array.from(tr.children).forEach((c, j) => {
        const probe = document.createElement('div');
        probe.style.cssText = 'position:absolute;visibility:hidden;width:min-content;';
        probe.className = c.className;
        const cs = getComputedStyle(c);
        probe.style.font = cs.font;
        probe.style.padding = cs.padding;
        probe.innerHTML = c.innerHTML;
        c.appendChild(probe);
        const w = probe.getBoundingClientRect().width;
        c.removeChild(probe);
        if (!cols[j] || w > cols[j].w) cols[j] = {w: Math.round(w), text: c.innerText.slice(0, 70)};
      });
    });
    res.push({i, over, cols});
  });
  return res;
}"""
with sync_playwright() as p:
    b = p.chromium.launch()
    for n in names:
        ctx = b.new_context(viewport={"width": 390, "height": 900})
        page = ctx.new_page()
        page.goto((ROOT / n / "page.html").resolve().as_uri(), wait_until="load")
        for t in page.evaluate(JS):
            print(f"== {n} table {t['i']} over {t['over']}")
            for j, c in sorted(t["cols"].items(), key=lambda x: int(x[0])):
                print(f"   col {j}: min {c['w']:4d}px | {c['text']!r}")
        ctx.close()
    b.close()
