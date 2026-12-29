#!/bin/bash
# Usage: build_harness.sh main|r43 before|after
set -euo pipefail
LABEL=$1; VARIANT=$2; W=<workdir>; H=$W/harness
export HOME=$W/home
case $LABEL in
  main) TREE=lv-12.8.0-main; B=$W/build/main-asan;;
  r43)  TREE=lv-10.5.0-r43;  B=$W/build/r43-asan;;
  *) echo "bad label"; exit 64;;
esac
case $VARIANT in
  before) SRCTREE=$W/trees/$TREE;;
  after)  SRCTREE=$W/trees/$TREE-fix;;
  mutant) SRCTREE=$W/trees/$TREE-mutant;;   # the fix without the success-path frees: must leak
  *) echo "bad variant"; exit 64;;
esac
OUT=$H/out/$LABEL-$VARIANT; rm -rf $OUT; mkdir -p $OUT
LIBVIRT=$(ls $B/src/libvirt.so.0.* | grep -v '\.p$' | head -1)

# the exact compile flags meson uses for the real libxl_driver.c
python3 - "$B" "$OUT/cflags.txt" <<'PY'
import json, shlex, sys
b, out = sys.argv[1:]
for e in json.load(open(b + '/compile_commands.json')):
    if e['file'].endswith('src/libxl/libxl_driver.c'):
        args = shlex.split(e['command'])
        res = []
        skip = 0
        for a in args[1:]:           # drop "ccache"
            if skip:
                skip -= 1
                continue
            if a in ('-MD',):
                continue
            if a in ('-MQ', '-MF', '-o'):
                skip = 1
                continue
            if a == '-c':
                skip = 1
                continue
            res.append(a)
        res = res[1:] if res and res[0] == 'cc' else res
        open(out, 'w').write('\n'.join(res) + '\n')
        break
else:
    raise SystemExit('no compile command for libxl_driver.c')
PY
mapfile -t FLAGS < $OUT/cflags.txt
STRICT=(-Wall -Wextra -Werror -fno-sanitize-recover=undefined)

SRC=$SRCTREE/src/libxl/libxl_driver.c
REL=$(realpath --relative-to=$B $SRC)
echo "[$LABEL/$VARIANT] real driver source: $SRC (git blob $(git hash-object --no-filters $SRC))"
( cd $B && cc "${FLAGS[@]}" -o $OUT/libxl_driver.o -c $REL )
if [ $VARIANT = before ]; then
  echo "[$LABEL/$VARIANT] harness object vs the object ninja built: $(sha256sum < $OUT/libxl_driver.o | cut -c1-16) vs $(sha256sum < $B/src/libxl/libvirt_driver_libxl_impl.a.p/libxl_driver.c.o | cut -c1-16)"
fi
objcopy --globalize-symbol=libxlDomainDetachDeviceLive \
        --globalize-symbol=libxlDomainDetachHostPCIDevice \
        --globalize-symbol=libxlDomainDetachControllerDevice \
        --globalize-symbol=libxlDomainDetachHostUSBDevice \
        $OUT/libxl_driver.o $OUT/libxl_driver.glob.o
nm $OUT/libxl_driver.glob.o | grep -E ' T libxlDomainDetach(DeviceLive|HostPCIDevice|ControllerDevice|HostUSBDevice)$'

( cd $B && cc "${FLAGS[@]}" "${STRICT[@]}" -I$H -o $OUT/test.o -c $H/w16_1_01_detach_test.c )
( cd $B && cc "${FLAGS[@]}" "${STRICT[@]}" -I$H -o $OUT/stubs.o -c $H/libxl_stubs.c )

MEMBERS=$(ls $B/src/libxl/libvirt_driver_libxl_impl.a.p/*.o | grep -v 'libxl_driver.c.o')
python3 $H/gen_abort_stubs.py $OUT/abort_stubs.c $OUT/stubs.o $OUT/libxl_driver.glob.o $OUT/test.o $MEMBERS
( cd $B && cc "${FLAGS[@]}" "${STRICT[@]}" -Wno-missing-prototypes -o $OUT/abort_stubs.o -c $OUT/abort_stubs.c )

cc -fsanitize=address,undefined -o $OUT/detach_test \
   $OUT/test.o $OUT/stubs.o $OUT/abort_stubs.o $OUT/libxl_driver.glob.o \
   -Wl,--start-group $B/src/libxl/libvirt_driver_libxl_impl.a -Wl,--end-group \
   -Wl,-rpath,$B/src $LIBVIRT -lglib-2.0 -lgobject-2.0 -lgio-2.0 -lxml2
echo "[$LABEL/$VARIANT] built $OUT/detach_test"
