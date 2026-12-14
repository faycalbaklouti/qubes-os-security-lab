#!/bin/bash
set -e
tree="$1"; shift
mkdir -p /work "$HOME"
cp -a /src/"$tree" /work/"$tree"
rm -rf /work/"$tree"/.git
if [ ! -d "$HOME/core-admin-client" ]; then
    cp -a /deps/qubes-core-admin-client "$HOME/core-admin-client"
    (cd "$HOME/core-admin-client"; if [ -f setup.py ]; then python3 setup.py -q egg_info; else python3 -m pip install --quiet --no-deps -e . ; fi) >/dev/null 2>&1
    cp -a /deps/qubes-linux-utils "$HOME/linux-utils"
    (cd "$HOME/linux-utils/imgconverter" && python3 setup.py -q install >/dev/null 2>&1)
fi
if [ "$WITH_QUI" = 1 ]; then
    rm -rf "$HOME/manager"; cp -a /deps/qubes-desktop-linux-manager "$HOME/manager"
fi
cd /work/"$tree"
if [ "$NO_MAKE" != 1 ]; then
    make -s ui res >/dev/null
    export PYTHONPATH="$HOME/core-admin-client:$HOME/manager:."
fi
exec "$@"
