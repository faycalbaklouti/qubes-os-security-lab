import sys
import tempfile
from pathlib import Path

sys.path.insert(0, "/srv/lanes/tools")
import render_md  # noqa: E402
from playwright.sync_api import sync_playwright  # noqa: E402

repo_root = Path(sys.argv[1])
with sync_playwright() as p:
    browser = p.chromium.launch()
    page = browser.new_page(viewport={"width": render_md.PHONE, "height": 900})
    for name in sys.argv[2:]:
        doc = render_md.parse(repo_root / name, repo_root)
        layout = "readme" if doc.path.name.lower() == "readme.md" and doc.path.parent == repo_root else "blob"
        with tempfile.TemporaryDirectory(dir="/srv/lanes/tools") as tmp:
            html = Path(tmp) / "page.html"
            html.write_text(render_md.page_html(doc, layout), encoding="utf-8")
            page.goto(html.as_uri(), wait_until="domcontentloaded", timeout=60000)
            rows = page.evaluate(
                "[...document.querySelectorAll('table[data-line]')].filter(t => t.scrollWidth > t.clientWidth + 1)"
                ".map(t => [+t.dataset.line, t.scrollWidth, t.clientWidth])")
        for line, sw, cw in rows:
            print(f"{name}:{line}: table {sw}px wide at a phone width of {cw}px")
        print(f"checked {name}: {len(rows)} wide tables")
    browser.close()
