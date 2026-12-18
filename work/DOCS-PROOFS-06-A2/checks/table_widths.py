#!/srv/lanes/venv-render/bin/python
import os
import sys

os.environ.setdefault("PLAYWRIGHT_BROWSERS_PATH", "/srv/lanes/venv-render/ms-playwright")
from playwright.sync_api import sync_playwright

JS = """() => {
  const out = [];
  document.querySelectorAll('table').forEach((t, ti) => {
    if (t.scrollWidth <= t.clientWidth + 1) return;
    const clone = t.cloneNode(true);
    clone.style.width = 'min-content';
    clone.style.maxWidth = 'none';
    clone.style.display = 'table';
    t.parentNode.appendChild(clone);
    const cols = [];
    const toks = [];
    clone.querySelectorAll('tr').forEach(r => {
      Array.from(r.children).forEach((c, ci) => {
        cols[ci] = Math.max(cols[ci] || 0, Math.round(c.getBoundingClientRect().width));
        c.innerText.split(/\\s+/).forEach(w => {
          if (!toks[ci] || w.length > toks[ci].length) toks[ci] = w;
        });
      });
    });
    clone.remove();
    const head = (t.querySelector('th') || t).innerText.slice(0, 30);
    out.push({ti: ti, width: t.scrollWidth, cols: cols, toks: toks, head: head});
  });
  return out;
}"""


def main():
    with sync_playwright() as p:
        b = p.chromium.launch()
        for path in sys.argv[1:]:
            pg = b.new_page(viewport={"width": 390, "height": 900})
            pg.goto("file://" + path)
            pg.wait_for_load_state("networkidle")
            for t in pg.evaluate(JS):
                print("%s | table %d (%s) %dpx | cols %s | widest %s" % (
                    path.split("/render/after/")[-1].split("/")[0], t["ti"], t["head"], t["width"], t["cols"],
                    [w[:40] for w in t["toks"]]))
            pg.close()
        b.close()


main()
