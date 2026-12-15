#!/usr/bin/env python3
"""Finding 04: get_path_list_from_uris() from the installed fm_shim_frontend package, fed a symlink whose target
directory has a newline in its name. Run as user inside a Whonix 18 qube."""
import os, pathlib, shutil, sys, tempfile
import fm_shim_frontend.fm_shim_frontend as m
print("module:", m.__file__)
base = pathlib.Path(tempfile.mkdtemp(prefix="u15-fm-"))
real = base / "innocent\n" / "home" / "user" / "Documents"
real.mkdir(parents=True)
(real / "file.txt").write_text("x")
link = base / "link"
link.symlink_to(real, target_is_directory=True)
normal = base / "normal"; normal.mkdir()
nlink = base / "normal-link"; nlink.symlink_to(normal, target_is_directory=True)
def show(label, mode, uri):
    out = m.get_path_list_from_uris(mode, [uri])
    print("%-46s -> %r" % (label, [str(p) for p in out]))
    return out
sys.stderr = open(os.devnull, "w")
show("direct URI with %0A (--show-folders)", "--show-folders", "file://" + str(base) + "/innocent%0A/home/user/Documents")
o1 = show("symlink to that directory (--show-folders)", "--show-folders", link.as_uri())
o2 = show("file below the symlink (--show-items)", "--show-items", (link / "file.txt").as_uri())
show("ordinary directory", "--show-folders", normal.as_uri())
show("ordinary symlink", "--show-folders", nlink.as_uri())
if o1:
    print("what the dialog lists for that one path:")
    for line in "\n".join(str(p) for p in o1).split("\n"):
        print("    " + line)
print("RESULT:", "newline path returned (invariant broken)" if (o1 or o2) else "newline path rejected")
shutil.rmtree(base)
