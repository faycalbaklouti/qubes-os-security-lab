# shared helpers for MV2 runs (bare-metal host dom0)
install_kernel() { # <name> <xen file>
  local d=/var/lib/qubes/vm-kernels/$1
  mkdir -p "$d"; cp "$2" "$d/vmlinuz"; gzip -n9 < /dev/null > "$d/initramfs"
  sha256sum "$d/vmlinuz"
}
