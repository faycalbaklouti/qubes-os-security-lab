# shared helpers for RV3MQ84 runs
install_kernel() { # <name> <xen file>
  local d=/var/lib/qubes/vm-kernels/$1
  mkdir -p "$d"; cp "$2" "$d/vmlinuz"; gzip -n9 < /dev/null > "$d/initramfs"
  sha256sum "$d/vmlinuz"
}
