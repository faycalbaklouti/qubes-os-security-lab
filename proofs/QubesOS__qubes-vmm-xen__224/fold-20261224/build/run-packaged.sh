#!/bin/bash
set -uo pipefail
mkdir -p /dev/xen
: > /dev/xen/gntalloc
ls -la /dev/xen
for v in main fold; do
    r=/x/$v/root
    lib=$(ls "$r"/usr/lib64/libxenvchan.so.4.* | head -1)
    echo "== $v: $(basename "$(ls /x/$v/rpmbuild/RPMS/x86_64/xen-libs-4*.rpm)") $(basename "$lib") sha256 $(sha256sum "$lib" | cut -c1-16)"
    gcc -O2 -Wall -Wextra -Werror -I"$r/usr/include" -L"$r/usr/lib64" /x/srvinit.c -o "/x/$v/srvinit" -lxenvchan -Wl,-rpath-link,"$r/usr/lib64" || exit 1
    for env in "" "MALLOC_PERTURB_=165"; do
        codes=""
        for i in 1 2 3; do
            env LD_LIBRARY_PATH="$r/usr/lib64" $env "/x/$v/srvinit" > "/x/$v/run.out" 2> "/x/$v/run.err"
            codes="$codes $?"
        done
        echo "   /dev/xen/gntalloc opens, /dev/xen/evtchn missing, env '${env:-none}', 3 runs, exit codes:$codes  (0 = NULL returned, 134 = abort, 139 = SIGSEGV)"
        sed 's/^/      /' "/x/$v/run.out" "/x/$v/run.err" | head -4
    done
done
