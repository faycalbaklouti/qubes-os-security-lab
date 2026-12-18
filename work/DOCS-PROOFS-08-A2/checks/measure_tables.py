#!/srv/lanes/venv-render/bin/python
import os, sys
os.environ.setdefault("PLAYWRIGHT_BROWSERS_PATH", "/srv/lanes/venv-render/ms-playwright")
from playwright.sync_api import sync_playwright

JS = """() => {
  const out = {tables: [], page: {scroll: document.documentElement.scrollWidth, client: document.documentElement.clientWidth}};
  document.querySelectorAll('table').forEach((t, i) => {
    out.tables.push({i: i, scroll: t.scrollWidth, client: t.clientWidth, first: (t.querySelector('th') || t).innerText.slice(0, 40)});
  });
  out.images = Array.from(document.querySelectorAll('article img, .markdown-body img')).map(im => ({src: im.getAttribute('src'), ok: im.complete && im.naturalWidth > 0, w: im.clientWidth}));
  return out;
}"""

def main():
    bad = 0
    with sync_playwright() as p:
        b = p.chromium.launch()
        for path in sys.argv[1:]:
            for width in (390, 1280):
                pg = b.new_page(viewport={'width': width, 'height': 900})
                pg.goto('file://' + path)
                pg.wait_for_load_state('networkidle')
                r = pg.evaluate(JS)
                over = [t for t in r['tables'] if t['scroll'] > t['client'] + 1]
                pageover = r['page']['scroll'] > r['page']['client'] + 1
                broken = [im['src'] for im in r['images'] if not im['ok']]
                status = 'OK ' if not over and not pageover and not broken else 'BAD'
                if status == 'BAD':
                    bad += 1
                print('%s %4dpx tables=%d overflow=%s page_overflow=%s broken_images=%s  %s' % (
                    status, width, len(r['tables']), [(t['i'], t['scroll'], t['client'], t['first']) for t in over], pageover, broken, path))
                pg.close()
        b.close()
    sys.exit(1 if bad else 0)

main()
