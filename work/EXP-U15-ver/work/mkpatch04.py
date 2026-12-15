#!/usr/bin/env python3
import sys

code, test = sys.argv[1], sys.argv[2]
s = open(code).read()
anchor = (
    "        ## Only respect directories that we can access the contents of.\n"
    "        if not path_item.is_dir():\n"
)
assert s.count(anchor) == 1
new = (
    "        ## A symlink can resolve to a path that contains a newline even though\n"
    "        ## the path in the URI did not, so check again.\n"
    "        if \"\\n\" in str(path_item):\n"
    "            print(\n"
    "                \"WARNING: Resolved path contains newlines, skipping. \"\n"
    "                + f\"Path: {stdisplay(str(path_item), sgr=-1)}\",\n"
    "                file=sys.stderr,\n"
    "            )\n"
    "            continue\n"
    "\n"
)
s = s.replace(anchor, new + anchor)
open(code, "w").write(s)

t = open(test).read()
assert t.endswith("\n")
t += (
    "\n"
    "\n"
    "def test_symlink_to_newline_dir_rejected(tmp_path: Path) -> None:\n"
    "    ## A symlink with a harmless name can point to a directory whose\n"
    "    ## name contains a newline. The newline only appears once the path\n"
    "    ## is resolved, so the filter has to look at the resolved path too.\n"
    "    newline_dir = tmp_path / \"a\\nb\"\n"
    "    newline_dir.mkdir()\n"
    "    (newline_dir / \"file\").touch()\n"
    "    link = tmp_path / \"link\"\n"
    "    link.symlink_to(newline_dir, target_is_directory=True)\n"
    "    assert get_path_list_from_uris(\"--show-folders\", [link.as_uri()]) == []\n"
    "    assert get_path_list_from_uris(\n"
    "        \"--show-items\", [(link / \"file\").as_uri()]\n"
    "    ) == []\n"
)
open(test, "w").write(t)
