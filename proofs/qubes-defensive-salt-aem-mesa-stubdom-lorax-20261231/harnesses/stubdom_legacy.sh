#!/bin/bash
# usage: stubdom_legacy.sh TREE   (a qubes-vmm-xen-stubdom-legacy checkout)
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"
TREE=$(cd "$1" && pwd)
CACHE=${CACHE_DIR:-$HERE/../../_cache}
CFG=$HERE/stubdom_cfg
mkdir -p "$CACHE"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

TGZ=$CACHE/lwip-1.3.0.tar.gz
URL=https://download.savannah.gnu.org/releases/lwip/older_versions/lwip-1.3.0.tar.gz
[ -f "$TGZ" ] || curl -fsSL -o "$TGZ" "$URL"
[ -f "$TGZ.sig" ] || curl -fsSL -o "$TGZ.sig" "$URL.sig"
export GNUPGHOME=$WORK/gnupg
mkdir -m 700 "$GNUPGHOME"
gpg --batch -q --import "$TREE/lwip-key.asc" 2> /dev/null
gpg --batch --verify "$TGZ.sig" "$TGZ" > "$WORK/gpg.out" 2>&1 \
    || { cat "$WORK/gpg.out"; echo "lwip signature check failed"; exit 2; }
mkdir -p "$WORK/lwip"
tar -xzf "$TGZ" -C "$WORK/lwip" --strip-components=1

LWIP_INC=(-I "$CFG" -I "$WORK/lwip/src/include" -I "$WORK/lwip/src/include/ipv4")
SAN=(-g -fsanitize=address,undefined -fno-sanitize-recover=undefined)
for f in core/pbuf.c core/mem.c core/memp.c core/ipv4/inet.c core/ipv4/ip_addr.c; do
    gcc -std=gnu11 -w -c "${SAN[@]}" "${LWIP_INC[@]}" "$WORK/lwip/src/$f" -o "$WORK/$(basename "$f").o" || exit 2
done

# dhcpserver.c already has warnings and unaligned option stores (fine on x86), so it is compiled without -Werror and
# without the alignment check; the warning count is printed so it can be compared with the base
count_warnings() { grep -c 'warning:' "$1"; }
gcc -std=gnu11 -Wall -Wextra -c "${SAN[@]}" -fno-sanitize=alignment "${LWIP_INC[@]}" "$TREE/stubdom-dhcp/dhcpserver.c" \
    -o "$WORK/dhcpserver.o" 2> "$WORK/dhcpserver.warn" || { cat "$WORK/dhcpserver.warn"; exit 2; }
awk '/^static void lwip_receive\(/ {p=1} p {print} p && /^}/ {exit}' "$TREE/stubdom-dhcp/net_lwip.c" \
    > "$WORK/lwip_receive_extracted.c"
echo "dhcpserver.c warnings with -Wall -Wextra: $(count_warnings "$WORK/dhcpserver.warn")"
gcc -std=gnu11 -Wall -Wextra -Werror -c "${SAN[@]}" "${LWIP_INC[@]}" -I "$WORK" "$HERE/stubdom_lwip_test.c" \
    -o "$WORK/lwip_test.o" 2> "$WORK/lwip_test.warn" || { cat "$WORK/lwip_test.warn"; exit 2; }
gcc "${SAN[@]}" "$WORK/lwip_test.o" "$WORK/dhcpserver.o" "$WORK"/pbuf.c.o "$WORK"/mem.c.o "$WORK"/memp.c.o \
    "$WORK"/inet.c.o "$WORK"/ip_addr.c.o -o "$WORK/lwip_test" || exit 2

run() {
    local id=$1 what=$2 bin=$3 scenario=$4
    if timeout 20 "$WORK/$bin" "$scenario" > "$WORK/out" 2>&1; then
        pass "$id" "$what"
    else
        fail "$id" "$what"
    fi
    grep -E '^(replies|ip_input|arp_input|share_pages|munmap|first|fini|BUG)|ERROR: |runtime error' "$WORK/out" | head -3 | sed 's/^/    /'
}

run stubdom-dhcp "answers a DISCOVER and echoes the requested address" lwip_test discover-normal
run stubdom-dhcp "ignores a requested-address option without an address" lwip_test requested-ip-without-address
run stubdom-dhcp "does not read an overload option past the options field" lwip_test overload-option-at-end
run stubdom-dhcp "does not read an address option past the options field" lwip_test requested-ip-option-at-end
run stubdom-dhcp "skips pad options" lwip_test pad-before-message-type
run stubdom-dhcp "stays silent when the REQUEST names another server" lwip_test request-for-another-server
run stubdom-dhcp "acknowledges a REQUEST for this server and address" lwip_test request-for-this-server
run stubdom-dhcp "acknowledges a renewal REQUEST" lwip_test renewal-request
run stubdom-dhcp "still reads options from the overloaded file field" lwip_test options-in-file-field
run stubdom-rx "drops a frame shorter than the Ethernet header" lwip_test rx-short-frame
run stubdom-rx "passes an IP frame to lwIP without its Ethernet header" lwip_test rx-ip-frame
run stubdom-rx "passes an ARP frame to lwIP" lwip_test rx-arp-frame

# gntalloc.c and its header are new files in patch-0103
mkdir -p "$WORK/gnt"
awk '/^\+\+\+ b\/extras\/mini-os\/gntalloc.c/ {p=1; next} /^diff --git/ {p=0} p && /^\+/ {print substr($0, 2)}' \
    "$TREE/patch-0103-minios-implement-gntalloc-interface.patch" > "$WORK/gnt/gntalloc_extracted.c"
mkdir -p "$WORK/gnt/mini-os"
awk '/^\+\+\+ b\/extras\/mini-os\/include\/gntalloc.h/ {p=1; next} /^diff --git/ {p=0} p && /^\+/ {print substr($0, 2)}' \
    "$TREE/patch-0103-minios-implement-gntalloc-interface.patch" > "$WORK/gnt/mini-os/gntalloc.h"
check stubdom-gntalloc "patch-0103 still applies as a patch" bash -c '
    mkdir -p "$1/apply/extras/mini-os" && cd "$1/apply" &&
    sed -n "/^diff --git a\/extras\/mini-os\/Makefile/,/^diff --git a\/extras\/mini-os\/gntalloc.c/p" "$2" |
        grep -E "^( |-)[^-]" | sed -E "s/^.//" > extras/mini-os/Makefile &&
    patch -p1 --dry-run < "$2"' _ "$WORK" "$TREE/patch-0103-minios-implement-gntalloc-interface.patch"
gcc -std=gnu11 -Wall -Wextra -c "${SAN[@]}" -I "$CFG/minios" -I "$WORK/gnt" "$WORK/gnt/gntalloc_extracted.c" \
    -o "$WORK/gntalloc.o" 2> "$WORK/gntalloc.warn" || { cat "$WORK/gntalloc.warn"; exit 2; }
echo "gntalloc.c warnings with -Wall -Wextra: $(count_warnings "$WORK/gntalloc.warn")"
gcc -std=gnu11 -Wall -Wextra -Werror "${SAN[@]}" -I "$CFG/minios" -I "$WORK/gnt" "$HERE/stubdom_gntalloc_test.c" \
    "$WORK/gntalloc.o" -o "$WORK/gnt_test" 2> "$WORK/gnt.warn" || { cat "$WORK/gnt.warn"; exit 2; }
run stubdom-gntalloc "rejects a page count whose byte size wraps" gnt_test page-count-overflows
run stubdom-gntalloc "rejects a share of zero pages" gnt_test page-count-zero
run stubdom-gntalloc "rejects a notify offset outside the shared pages" gnt_test notify-offset-outside-pages
run stubdom-gntalloc "clears the notify byte and signals the event channel on unmap" gnt_test notify-offset-inside-pages
run stubdom-gntalloc "does not end an already ended grant when unmap is retried" gnt_test unmap-retry-after-busy-grant

finish
