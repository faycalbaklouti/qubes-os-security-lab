#!/bin/bash
# push-builds.sh: copy every build/<variant>/<file>.exe on dom0 to C:\rcaw\build\<variant>\<file>.exe in the Windows qube
D=/root/e2e/RESUBMIT-CODE-core-agent-windows
cd $D/build || exit 1
for p in */*.exe; do
  v=${p%%/*}; f=${p##*/}
  bash $D/wpush.sh "$p" "C:\\rcaw\\build\\$v\\$f" | tail -1
done
