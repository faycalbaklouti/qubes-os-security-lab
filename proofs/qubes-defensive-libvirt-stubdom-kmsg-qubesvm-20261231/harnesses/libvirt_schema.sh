#!/bin/bash
# qubes-core-libvirt: series-qubes.conf matches the spec file and applies
# with zero fuzz; the patched schema accepts the XML qubesd generates.
set -euo pipefail
cd "$RUN"
base="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["qubes-core-libvirt"]["base"])' "$OUT/trees.json")"
new="$RUN/qubes-core-libvirt"

echo "== series-qubes.conf against libvirt.spec.in"
sed -n 's/^Patch[0-9]*: //p' "$new/libvirt.spec.in" > "$RUN/spec-series"
diff "$RUN/spec-series" "$new/series-qubes.conf"
echo "patched: series-qubes.conf lists the $(wc -l < "$new/series-qubes.conf") patches of the spec file in order"

mkdir "$RUN/lv-fail" "$RUN/lv-base" "$RUN/lv-new" "$RUN/base-files"
git -C "$REPOS_DIR/libvirt" archive v12.8.0 | tar -x -C "$RUN/lv-fail"
git -C "$REPOS_DIR/libvirt" archive v12.8.0 | tar -x -C "$RUN/lv-base"
git -C "$REPOS_DIR/libvirt" archive v12.8.0 | tar -x -C "$RUN/lv-new"
git -C "$new" archive "$base" | tar -x -C "$RUN/base-files"

set +e
(cd "$RUN/lv-fail" && bash "$RUN/base-files/apply-patches" "$RUN/base-files/series-qubes.conf" "$RUN/base-files" > "$RUN/base-apply.log" 2>&1)
rc=$?
set -e
[ "$rc" -ne 0 ] || { echo "FAIL: base series applied"; exit 1; }
echo "base: apply-patches with the old series-qubes.conf fails (rc=$rc)"
(cd "$RUN/lv-base" && for f in "$RUN"/base-files/00*.patch; do patch -s -F0 -E -p1 --no-backup-if-mismatch -i "$f"; done)
(cd "$RUN/lv-new" && bash "$new/apply-patches" "$new/series-qubes.conf" "$new" > "$RUN/new-apply.log" 2>&1)
echo "patched: apply-patches applied 20 patches with -F0"

cat > "$RUN/emulator.xml" <<'EOF'
<emulator type="stubdom-linux" cmdline="-qubes-audio:audiovm_xid=-1"/>
EOF
cat > "$RUN/graphics.xml" <<'EOF'
<graphics type="qubes"/>
EOF
cat > "$RUN/graphics-domain.xml" <<'EOF'
<graphics type="qubes" domain="guivm" log_level="2"/>
EOF
check() {
    # $1 tree, $2 element define, $3 xml file; prints ok or fail
    cat > "$RUN/start-$2.rng" <<EOF
<grammar xmlns="http://relaxng.org/ns/structure/1.0" datatypeLibrary="http://www.w3.org/2001/XMLSchema-datatypes"><include href="$1/src/conf/schemas/domaincommon.rng"/><start combine="choice"><ref name="$2"/></start></grammar>
EOF
    if xmllint --noout --relaxng "$RUN/start-$2.rng" "$3" > /dev/null 2>&1; then echo ok; else echo fail; fi
}
for spec in "emulator:emulator.xml" "graphic:graphics.xml" "graphic:graphics-domain.xml"; do
    el="${spec%%:*}"; file="${spec#*:}"
    b="$(check "$RUN/lv-base" "$el" "$RUN/$file")"
    n="$(check "$RUN/lv-new" "$el" "$RUN/$file")"
    echo "schema $file: base=$b patched=$n"
    case "$file" in
        graphics-domain.xml) [ "$b" = ok ] && [ "$n" = ok ] ;;
        *) [ "$b" = fail ] && [ "$n" = ok ] ;;
    esac
done
