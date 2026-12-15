import sys, lxml.html
src, out, label = sys.argv[1:4]
doc = lxml.html.parse(src).getroot()
dt = doc.get_element_by_id("qubes.vm.qubesvm.QubesVM.get_power_state")
dl = dt.getparent()
head = "".join(lxml.html.tostring(e, encoding="unicode") for e in doc.head if e.tag == "link" and e.get("rel") == "stylesheet")
html = "<html><head><meta charset=utf-8>%s<style>body{background:#fff;margin:16px;max-width:900px} .lbl{font:bold 15px sans-serif;color:#333;border-bottom:1px solid #ccc;margin-bottom:8px}</style></head><body><div class=lbl>%s</div><div class=body role=main>%s</div></body></html>" % (head, label, lxml.html.tostring(dl, encoding="unicode"))
open(out, "w").write(html)
