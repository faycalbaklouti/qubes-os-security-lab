P=/usr/lib/kernel/install.d/90-xen-efi.install
hdr() { echo; echo "######## $*"; echo "# host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) hypervisor=$(cat /sys/hypervisor/type 2>/dev/null || echo none) uname -r=$(uname -r) date=$(date -u +%FT%TZ)"; }
efi_lines() { efibootmgr -v | grep -E '^(BootCurrent|BootNext|BootOrder|Boot....\*.*(xen|Fedora|qubes|Qubes))'; }
esp_state() { local d=${1:-/boot/efi/EFI/qubes}; echo "--- ls $d"; ls -1 "$d"; echo "--- $d/xen.cfg"; cat "$d/xen.cfg"; }
use_script() { install -m 0755 /root/t/$1 $P; echo "installed $P <- $1 sha256=$(sha256sum $P | cut -d' ' -f1)"; }
