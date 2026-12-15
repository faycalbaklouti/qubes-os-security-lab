. /usr/share/grub/grub-mkconfig_lib
xl="/boot/xen-4.19.6.config /boot/xen-4.19.6.gz /boot/xen-4.19.gz /boot/xen-4.22.0.config /boot/xen-4.22.0.gz /boot/xen-4.22.gz"
kl="/boot/vmlinuz-6.12.59-1.qubes.fc41.x86_64 /boot/vmlinuz-6.18.66-2.qubes.fc41.x86_64 /boot/vmlinuz-6.6.110-1.qubes.fc41.x86_64"
for l in "$xl" "$kl"; do
  echo "== old (version_find_latest loop)"; r="$l"; while [ "x$r" != "x" ]; do c=$(version_find_latest $r); echo "$c"; r=$(echo $r | tr " " "\n" | grep -vx "$c" | tr "\n" " "); done
  echo "== upstream form: version_sort -r"; echo $l | tr " " "\n" | sed -e "s/\.old$/ 1/; / 1$/! s/$/ 2/" | version_sort -r | sed -e "s/ 1$/.old/; s/ 2$//"
  echo "== version_sort | tac"; echo $l | tr " " "\n" | sed -e "s/\.old$/ 1/; / 1$/! s/$/ 2/" | version_sort | tac | sed -e "s/ 1$/.old/; s/ 2$//"
done
