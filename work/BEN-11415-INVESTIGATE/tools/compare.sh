#!/bin/sh
W=${W:-/root/completion-20261212/BEN-11415-INVESTIGATE}
A=${1:-before}
B=${2:-after}
cd "$W" || exit 1
begin='^### BEGIN /etc/grub.d/19_linux_xen_tboot ###'
end='^### END /etc/grub.d/19_linux_xen_tboot ###'
for k in real ben; do
  for s in "$A" "$B"; do
    awk -v b="$begin" -v e="$end" '$0 ~ b {a=1} !a {print} $0 ~ e {a=0}' "$s-$k.cfg" > "$s-$k.rest"
    awk -v b="$begin" -v e="$end" '$0 ~ b {a=1} a {print} $0 ~ e {a=0}' "$s-$k.cfg" > "$s-$k.aem"
  done
  if cmp -s "$A-$k.rest" "$B-$k.rest"; then echo "$k: outside the AEM block byte-identical"; else echo "$k: outside the AEM block DIFFERS"; fi
  echo "$k: AEM block lines $(wc -l < "$A-$k.aem") -> $(wc -l < "$B-$k.aem")"
  diff -u "$A-$k.aem" "$B-$k.aem" > "aem-$k.diff"
  echo "$k: changed lines in the AEM block: $(grep -c '^[-+][^-+]' "aem-$k.diff")"
  grep -n -E '^[-+].*(submenu|module.*/xen)' "aem-$k.diff" | head -20
  if command -v grub2-script-check > /dev/null; then grub2-script-check "$B-$k.cfg" && echo "$k: grub2-script-check OK"; fi
done
