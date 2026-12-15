import sys
p = sys.argv[1]
s = open(p).read()
anchor = "# gvfs-open, kde-open, and possibly others"
new = """# Desktop entries are launchers, not documents. On Xfce, xdg-open uses
# exo-open, which runs the Exec= line of a .desktop file instead of opening
# it in a viewer, regardless of the file's permissions.
if [ "$(xdg-mime query filetype "$1" 2>/dev/null)" = application/x-desktop ]; then
    echo "qubes-open: refusing to open a desktop entry: $1" >&2
    exit 1
fi

"""
assert s.count(anchor) == 1
open(p, "w").write(s.replace(anchor, new + anchor))
