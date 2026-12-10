#!/bin/bash
cd ${QWT_RUN_DIR:-/tmp/qwt-win32}
for v in pre post; do
  podman run --rm -v $PWD:$PWD:Z -w $PWD qwt-win32-wine bash build/build-qwt.sh $v > logs/build-$v.log 2>&1; echo "build $v rc=$?" >> logs/run-all.status
  podman run --rm -v $PWD:$PWD:Z -w $PWD qwt-win32-wine bash build/gui/build-gui.sh $v > logs/build-gui-$v.log 2>&1; echo "build gui $v rc=$?" >> logs/run-all.status
done
for v in pre post; do
  timeout 900 podman run --rm -v $PWD:$PWD:Z -w $PWD qwt-win32-wine bash build/wine/run-tests.sh $v > logs/wine-$v.log 2>&1; echo "wine $v rc=$?" >> logs/run-all.status
  timeout 600 podman run --rm -v $PWD:$PWD:Z -w $PWD qwt-win32-wine bash build/gui/run-gui.sh $v > logs/wine-gui-$v.log 2>&1; echo "gui $v rc=$?" >> logs/run-all.status
done
echo done >> logs/run-all.status
