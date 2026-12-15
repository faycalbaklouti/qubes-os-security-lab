import sys, pathlib
sys.path.insert(0, "/srv/qubes-lab/repos/qubes-core-qrexec")
from qrexec.policy import parser
for f in sys.argv[1:]:
    text = pathlib.Path(f).read_text().replace("{% set audiovm = \x27disp-\x27 ~ sls_path %}", "").replace("{{ audiovm }}", "disp-sys-audio")
    try:
        p = parser.StringPolicy(policy={"__main__": text})
        print(f, "OK", len(p.rules), "rules")
    except Exception as e:
        print(f, "ERROR", type(e).__name__, e)
