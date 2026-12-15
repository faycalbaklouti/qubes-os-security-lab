#!/bin/bash
. /root/t/t_common.sh
hdr "PHASE 8: awk edge cases (patched vs shipped parser, gawk $(rpm -q --qf %{VERSION} gawk)), synthetic efibootmgr lines"
prog() { sed -n '/^EFI_DIR=\$(efibootmgr/,/^        }'"'"')/p' /root/t/$1-90-xen-efi.install | sed '1s/.*awk '"'"'//; $s/'"'"')$//'; }
prog shipped > /tmp/a.shipped; prog fixed > /tmp/a.fixed
T=$(printf '\t')
while IFS='|' read -r name line; do
  for s in shipped fixed; do
    out=$(printf 'BootCurrent: 000A\n%s\n' "$line" | awk -f /tmp/a.$s)
    printf '%-34s %-8s -> [%s]\n' "$name" "$s" "$out"
  done
done <<L
efibootmgr18 plain|Boot000A* Qubes OS${T}HD(1,GPT,6d5d01db,0x800,0x1ff7df)/\EFI\qubes\xen.efi
efibootmgr18 + load options|Boot000A* Qubes OS${T}HD(1,GPT,6d5d01db,0x800,0x1ff7df)/\EFI\qubes\xen.efi70006c00
efibootmgr16 + load options|Boot000A* Qubes OS${T}HD(1,GPT,6d5d01db,0x800,0x1ff7df)/File(\EFI\qubes\xen.efi)p.l.a.c.e.h.o.l.d.e.r.
custom dir|Boot000A* Qubes OS${T}HD(1,GPT,6d5d01db,0x800,0x1ff7df)/\EFI\QubesOS\xen.efi
nested dir|Boot000A* Qubes OS${T}HD(1,GPT,6d5d01db,0x800,0x1ff7df)/\EFI\vendor\qubes\xen.efi
backslash in label|Boot000A* Q\ubes${T}HD(1,GPT,6d5d01db,0x800,0x1ff7df)/\EFI\qubes\xen.efi
upper-case XEN.EFI (gate unchanged)|Boot000A* Qubes OS${T}HD(1,GPT,6d5d01db,0x800,0x1ff7df)/\EFI\QUBES\XEN.EFI
current is another entry|Boot000B* Qubes OS${T}HD(1,GPT,6d5d01db,0x800,0x1ff7df)/\EFI\qubes\xen.efi
L
