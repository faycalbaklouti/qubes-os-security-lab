#!/bin/bash
# Build helpers/add-fd.c of the base and of the patched stubdomain tree and
# run both against a mock QMP socket. The patched file must build with
# -Wall -Wextra -Werror and the sanitizers. The init script must pass the
# token that only the add-fd reply contains.
set -euo pipefail
H="$OUT/harnesses"
mkdir -p "$RUN/addfd"
gcc -O2 -o "$RUN/addfd/add-fd-base" "$RUN/base/qubes-vmm-xen-stubdom-linux/helpers/add-fd.c" 2> /dev/null
if gcc -O2 -Wall -Wextra -Werror -o "$RUN/addfd/add-fd-base-werror" "$RUN/base/qubes-vmm-xen-stubdom-linux/helpers/add-fd.c" 2> /dev/null; then
    echo "FAIL: the base helper builds with -Werror"
    exit 1
fi
echo "base: helpers/add-fd.c does not build with -Wall -Wextra -Werror"
gcc -O2 -Wall -Wextra -Werror -fsanitize=address,undefined \
    -o "$RUN/addfd/add-fd-head" "$RUN/head/qubes-vmm-xen-stubdom-linux/helpers/add-fd.c"
echo "head: helpers/add-fd.c builds with -Wall -Wextra -Werror and ASan/UBSan"

init="$RUN/head/qubes-vmm-xen-stubdom-linux/rootfs/init"
bash -n "$init"
token="$(sed -n "s/^    add-fd \/tmp\/qemu.qmp \/dev\/fd\/4 \"\$qmp_hello\$qmp_addfd\" '\(.*\)'\$/\1/p" "$init")"
[ "$token" = '"id": 42}' ] || { echo "FAIL: init passes '$token'"; exit 1; }
echo "head: rootfs/init waits for the token $token"
old="$(sed -n 's/^    add-fd .* "\(42\)"$/\1/p' "$RUN/base/qubes-vmm-xen-stubdom-linux/rootfs/init")"
[ "$old" = 42 ] || { echo "FAIL: base init does not wait for 42"; exit 1; }

echo "-- base binary, token 42"
python3 "$H/add_fd_server.py" "$RUN/addfd/add-fd-base" 42 yes
echo "-- patched binary, token $token"
python3 "$H/add_fd_server.py" "$RUN/addfd/add-fd-head" "$token" no
echo "add-fd: the patched helper reads whole lines and waits for the add-fd reply"
