
import sys, json, io, contextlib, types, os
sys.path.insert(0, "/srv/lanes/xenwave")
import xenidx
idx = xenidx.Index(xenidx.INDEX)
jobs = json.load(open(sys.argv[1]))
out = {}
for jb in jobs:
    buf = io.StringIO()
    try:
        with contextlib.redirect_stdout(buf):
            if jb["kind"] == "similar":
                xenidx.cmd_similar(idx, types.SimpleNamespace(function=jb["arg"], k=12))
            else:
                xenidx.cmd_query(idx, types.SimpleNamespace(text=jb["arg"], tree="r44", k=12))
        res = buf.getvalue()
    except SystemExit as e:
        res = "SYSTEMEXIT " + str(e) + "\n" + buf.getvalue()
    except Exception as e:
        res = "ERROR " + repr(e) + "\n" + buf.getvalue()
    out[jb["lead"] + "|" + jb["kind"]] = {"arg": jb["arg"], "out": res}
    print("done", jb["lead"], jb["kind"], flush=True)
json.dump(out, open(sys.argv[2], "w"), indent=1)
