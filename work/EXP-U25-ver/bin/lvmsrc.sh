#!/bin/bash
set -u
W=/srv/qubes-lab/runs/EXP-U25-ver; cd $W/src || exit 1
[ -d lvm2/.git ] || git clone -q --depth 1 --branch v2_03_25 https://gitlab.com/lvmteam/lvm2.git lvm2 2>&1 | tail -2
echo "lvm2 HEAD: $(git -C lvm2 rev-parse HEAD) $(git -C lvm2 describe --tags 2>/dev/null)"
echo "### tools/vgimportdevices.c (key part)"; grep -n -E "filter_regex_with_devices_file|filter_deviceid_skip|create_edit_devices_file|rootvg|Not creating|import_vg|devices_file_exists|Added %u devices" lvm2/tools/vgimportdevices.c | head -40
echo "### duplicate VG names"; grep -rn -E "Multiple VGs found with the same name|is used by VGs|has_duplicate_local_vgname|_resolve_duplicate_vgnames" lvm2/lib lvm2/tools | head -20
echo "### Not creating system devices file"; grep -rn "Not creating system devices file" lvm2/lib lvm2/tools | head
