set -eu
SC=/srv/lanes/REV-1041-BEN/tmp/scratch; S=/srv/lanes/REV-1041-BEN/tmp/src
rm -rf $SC/proto && mkdir -p $SC/proto/whonix $SC/proto/kick
cp -r $S/qubes-core-admin-addon-whonix/qubeswhonix $SC/proto/whonix/
cp -r $S/qubes-core-admin-addon-kicksecure/qubeskicksecure $SC/proto/kick/
python3 - <<'PY'
import re
for path, call in (("/srv/lanes/REV-1041-BEN/tmp/scratch/proto/whonix/qubeswhonix/__init__.py", "self.apply_tags_and_features(vm)"),
                   ("/srv/lanes/REV-1041-BEN/tmp/scratch/proto/kick/qubeskicksecure/__init__.py", "self.apply_tags(vm)")):
    src = open(path).read()
    head, sep, tail = src.rpartition("def on_property_set_template(")
    assert sep
    new_tail = tail.replace("        " + call + "\n",
        "        if event == \"property-set:template\" and not vm.is_halted():\n            return\n        " + call + "\n", 1)
    assert new_tail != tail
    open(path, "w").write(head + sep + new_tail)
PY
diff -u $S/qubes-core-admin-addon-whonix/qubeswhonix/__init__.py $SC/proto/whonix/qubeswhonix/__init__.py || true
diff -u $S/qubes-core-admin-addon-kicksecure/qubeskicksecure/__init__.py $SC/proto/kick/qubeskicksecure/__init__.py || true
cd $S/qubes-core-admin
cp $SC/test_scratch_ext_tags.py qubes/tests/test_scratch_ext_tags.py
for arm in stock proto; do
  if [ $arm = stock ]; then EXT=$S/qubes-core-admin-addon-whonix:$S/qubes-core-admin-addon-kicksecure; else EXT=$SC/proto/whonix:$SC/proto/kick; fi
  echo "==== arm $arm"
  QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:../qubes-core-qrexec:$EXT python3 -m pytest qubes/tests/test_scratch_ext_tags.py -q -s -p no:cacheprovider -k 'running or halted' 2>&1 | grep -oE "CASE .*|[0-9]+ (passed|failed).*" || true
done
rm -f qubes/tests/test_scratch_ext_tags.py
git status --short
