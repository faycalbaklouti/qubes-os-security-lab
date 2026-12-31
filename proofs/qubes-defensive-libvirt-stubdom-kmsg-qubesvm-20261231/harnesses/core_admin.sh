#!/bin/bash
# qubes-core-admin: the new tests pass with the patches and fail without the
# source changes; the touched test modules pass as a whole; black is clean.
set -euo pipefail
cd "$RUN/qubes-core-admin"
base="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["qubes-core-admin"]["base"])' "$OUT/trees.json")"
export QUBES_TEST=1
export PYTHONPATH="test-packages:$REPOS_DIR/qubes-core-qrexec"
python3 setup.py -q egg_info --egg-base test-packages
modules="qubes/tests/vm/qubesvm.py qubes/tests/vm/mix/net.py"
new_tests="test_601_libvirt_xml_hvm_graphics_guivm test_612_libvirt_xml_network_fake_addresses test_152_visible_netmask test_613_libvirt_xml_memory test_651_reboot_during_shutdown test_615_libvirt_xml_block_targets test_614_memory_hotplug_with_pci"
expr="$(echo $new_tests | sed 's/ / or /g')"

echo "== patched tree: touched test modules"
python3 -m pytest $modules -q -p no:cacheprovider 2>&1 | tail -n 3
python3 -m pytest $modules -q -p no:cacheprovider > "$RUN/green.log" 2>&1
echo "== patched tree: black"
black -q -l80 --check qubes/vm/qubesvm.py qubes/vm/mix/net.py qubes/tests/vm/qubesvm.py qubes/tests/vm/mix/net.py
echo "black: clean"

echo "== base sources with the new tests (expected to fail)"
git checkout -q "$base" -- qubes/vm templates
set +e
python3 -m pytest $modules -q -p no:cacheprovider -rf -k "$expr" > "$RUN/red.log" 2>&1
rc=$?
set -e
git checkout -q HEAD -- qubes/vm templates
tail -n 12 "$RUN/red.log" | grep -E "^FAILED|failed|passed" || true
if [ "$rc" -eq 0 ]; then
    echo "FAIL: new tests passed without the fixes"
    exit 1
fi
for t in $new_tests; do
    if ! grep -q "^FAILED .*::$t" "$RUN/red.log"; then
        echo "FAIL: $t did not fail on the base sources"
        exit 1
    fi
done
echo "all 7 new tests fail on the base sources and pass with the patches"
