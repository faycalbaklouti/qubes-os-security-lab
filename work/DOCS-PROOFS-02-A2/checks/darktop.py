
import os
os.environ.setdefault("PLAYWRIGHT_BROWSERS_PATH", "/srv/lanes/venv-render/ms-playwright")
from playwright.sync_api import sync_playwright
L = "/srv/lanes/DOCS-PROOFS-02-A2"
with sync_playwright() as p:
    b = p.chromium.launch()
    for d in ["QubesOS__qubes-core-admin-addon-whonix__32", "QubesOS__qubes-app-linux-split-gpg__trusted-key"]:
        pg = b.new_page(viewport={"width": 390, "height": 1500}, color_scheme="dark", device_scale_factor=1)
        pg.goto(f"file://{L}/render-after/{d}/page.html"); pg.wait_for_load_state("networkidle")
        pg.screenshot(path=f"{L}/sheets/{d}-phone-dark-top.png", clip={"x": 0, "y": 0, "width": 390, "height": 1500})
        pg.close()
    b.close()
print("ok")
