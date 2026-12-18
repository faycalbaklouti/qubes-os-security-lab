#!/srv/lanes/venv-render/bin/python
import os
import sys

os.environ.setdefault("PLAYWRIGHT_BROWSERS_PATH", "/srv/lanes/venv-render/ms-playwright")
from playwright.sync_api import sync_playwright

JS = """() => Array.from(document.querySelectorAll('table')).map((t, i) => ({
  i: i, w: t.scrollWidth,
  rows: Array.from(t.rows).map(row => Array.from(row.cells).map(
    c => c.getBoundingClientRect().width.toFixed(0) + ':' + c.innerText.slice(0, 40).split('\\n').join(' ')))
}))"""

with sync_playwright() as p:
    b = p.chromium.launch()
    pg = b.new_page(viewport={"width": 390, "height": 900})
    pg.goto("file://" + sys.argv[1])
    for t in pg.evaluate(JS):
        print(t["i"], t["w"])
        for row in t["rows"]:
            print("   ", row)
    b.close()
