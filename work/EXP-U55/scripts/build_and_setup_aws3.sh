#!/bin/bash
set -euo pipefail
B=/srv/qubes-lab/runs/exp-u55
S="$B/src"
VM="$B/vm"
mkdir -p "$S" "$B/builds" "$B/logs" "$VM" "$B/runs"
cd "$S"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run) start=$(date -u +%FT%TZ)"

sh /srv/e2e/scripts/lab-capacity.sh 6

echo "c95ead2c654b848b684b0d9d66bfb244eaa57733a8b180510d42ad7680f116a9  xen-4.19.6.tar.gz" | sha256sum -c -
rm -rf tree && mkdir tree && tar -xzf xen-4.19.6.tar.gz -C tree --strip-components=1
grep -E '^Patch[0-9]+:' "$S/qvx-r43/xen.spec.in" | sort -t: -k1.6n | awk '{print $2}' > "$S/series.txt"
(cd tree && while read -r p; do patch -p1 -s --no-backup-if-mismatch < "$S/qvx-r43/$p"; done < "$S/series.txt")
echo "applied $(wc -l < "$S/series.txt") Qubes patches to Xen 4.19.6"

save_hv() {
  local dir="$1" tag="$2"
  mkdir -p "$B/builds/$tag"
  cp "$dir/xen/xen.gz" "$dir/xen/xen-syms" "$B/builds/$tag/"
  cp "$dir/xen/.config" "$B/builds/$tag/config"
  echo "BUILT $tag sha256=$(sha256sum "$B/builds/$tag/xen.gz" | cut -c1-16) $(grep -E '^CONFIG_DEBUG=|^# CONFIG_DEBUG ' "$B/builds/$tag/config")"
}

# 1. Base debug build (stock-dbg) and base release build (stock-rel) in parallel
rm -rf hv-dbg hv-rel
cp -a tree hv-dbg
cp -a tree hv-rel
cp "$S/qvx-r43/config" hv-dbg/xen/.config
printf 'CONFIG_DEBUG=y\nCONFIG_FRAME_POINTER=y\nCONFIG_TRACEBUFFER=y\n' >> hv-dbg/xen/.config
cp "$S/qvx-r43/config" hv-rel/xen/.config

(nice -n 19 make -C hv-dbg/xen olddefconfig && nice -n 19 make -C hv-dbg/xen -j10) > "$B/logs/hv-stock-dbg.log" 2>&1 &
p1=$!
(nice -n 19 make -C hv-rel/xen olddefconfig && nice -n 19 make -C hv-rel/xen -j10) > "$B/logs/hv-stock-rel.log" 2>&1 &
p2=$!
wait $p1 $p2
save_hv hv-dbg stock-dbg
save_hv hv-rel stock-rel

# 2. Fast incremental debug variants (all reuse hv-dbg objects!)
# 2a. assist-stock-dbg (stock + diagnostic delay only)
rm -rf hv-work && cp -a hv-dbg hv-work
patch -d hv-work -p1 < "$S/patches/u55-assist-stock.patch"
nice -n 19 make -C hv-work/xen -j10 > "$B/logs/hv-assist-stock-dbg.log" 2>&1
save_hv hv-work assist-stock-dbg

# 2b. assist-h3fixed-dbg (stock + H3 fix + diagnostic delay)
rm -rf hv-work && cp -a hv-dbg hv-work
patch -d hv-work -p1 < "$S/patches/0001-x86-msi-free-MSI-descriptors-via-RCU-H3-C1.patch"
patch -d hv-work -p1 < "$S/patches/u55-assist-fixed.patch"
nice -n 19 make -C hv-work/xen -j10 > "$B/logs/hv-assist-h3fixed-dbg.log" 2>&1
save_hv hv-work assist-h3fixed-dbg

# 2c. assist-reverted-dbg (reverse H3 fix, keep diagnostic delay -> true 3rd arm!)
patch -d hv-work -p1 -R < "$S/patches/u55-assist-fixed.patch"
patch -d hv-work -p1 -R < "$S/patches/0001-x86-msi-free-MSI-descriptors-via-RCU-H3-C1.patch"
patch -d hv-work -p1 < "$S/patches/u55-assist-stock.patch"
nice -n 19 make -C hv-work/xen -j10 > "$B/logs/hv-assist-reverted-dbg.log" 2>&1
save_hv hv-work assist-reverted-dbg

# 2d. h3fixed-dbg (unassisted H3 fix, no diagnostic delay)
rm -rf hv-work && cp -a hv-dbg hv-work
patch -d hv-work -p1 < "$S/patches/0001-x86-msi-free-MSI-descriptors-via-RCU-H3-C1.patch"
nice -n 19 make -C hv-work/xen -j10 > "$B/logs/hv-h3fixed-dbg.log" 2>&1
save_hv hv-work h3fixed-dbg

# 2e. c10fixed-dbg (09 fix only) and c10reverted-dbg (reverted 09 fix -> true 3rd arm!)
rm -rf hv-work && cp -a hv-dbg hv-work
patch -d hv-work -p1 < "$S/patches/0010-x86-vmsi-drop-stale-msixtbl-entries-on-deassign-and-.patch"
nice -n 19 make -C hv-work/xen -j10 > "$B/logs/hv-c10fixed-dbg.log" 2>&1
save_hv hv-work c10fixed-dbg

patch -d hv-work -p1 -R < "$S/patches/0010-x86-vmsi-drop-stale-msixtbl-entries-on-deassign-and-.patch"
nice -n 19 make -C hv-work/xen -j10 > "$B/logs/hv-c10reverted-dbg.log" 2>&1
save_hv hv-work c10reverted-dbg
rm -rf hv-work hv-dbg

# 3. Fast incremental release variants (reuse hv-rel objects!)
rm -rf hv-work && cp -a hv-rel hv-work
patch -d hv-work -p1 < "$S/patches/0001-x86-msi-free-MSI-descriptors-via-RCU-H3-C1.patch"
nice -n 19 make -C hv-work/xen -j10 > "$B/logs/hv-h3fixed-rel.log" 2>&1
save_hv hv-work h3fixed-rel

rm -rf hv-work && cp -a hv-rel hv-work
patch -d hv-work -p1 < "$S/patches/0010-x86-vmsi-drop-stale-msixtbl-entries-on-deassign-and-.patch"
nice -n 19 make -C hv-work/xen -j10 > "$B/logs/hv-c10fixed-rel.log" 2>&1
save_hv hv-work c10fixed-rel

patch -d hv-work -p1 < "$S/patches/0001-x86-msi-free-MSI-descriptors-via-RCU-H3-C1.patch"
nice -n 19 make -C hv-work/xen -j10 > "$B/logs/hv-bothfixed-rel.log" 2>&1
save_hv hv-work bothfixed-rel
rm -rf hv-work hv-rel tree
echo "ALL_HV_BUILT $(date -u +%FT%TZ)"

# 4. Toolstack (Xen 4.19.6 + qemu-xen)
if [ ! -f "$B/builds/dist-419.tar.gz" ]; then
  rm -rf tools-tree && mkdir tools-tree && tar -xzf xen-4.19.6.tar.gz -C tools-tree --strip-components=1
  cd tools-tree
  ./configure --prefix=/usr --libdir=/usr/lib --sysconfdir=/etc --localstatedir=/var \
    --disable-stubdom --disable-docs --enable-systemd --disable-ocamltools \
    --with-system-seabios=/usr/share/seabios/bios-256k.bin \
    --disable-ipxe --disable-rombios --disable-golang --disable-qemu-traditional \
    > "$B/logs/tools-configure.log" 2>&1
  nice -n 19 make -j14 dist-tools > "$B/logs/tools-build.log" 2>&1
  tar -C dist/install -czf "$B/builds/dist-419.tar.gz" usr etc
  cd "$S"
  rm -rf tools-tree
fi
echo "TOOLS_BUILT $(ls -lh "$B/builds/dist-419.tar.gz") $(date -u +%FT%TZ)"

# 5. XTF probes
if [ ! -d "$B/xtf/.git" ]; then
  git clone -q https://xenbits.xen.org/git-http/xtf.git "$B/xtf"
fi
git -C "$B/xtf" log -1 --format='xtf %H %cd'
for name in u55-msix-race u55-c10-guest; do
  mkdir -p "$B/xtf/tests/$name"
  cp "$S/xtf/$name-main.c" "$B/xtf/tests/$name/main.c"
  printf 'include $(ROOT)/build/common.mk\n\nNAME      := %s\nCATEGORY  := utility\nTEST-ENVS := hvm64\n\nobj-perenv += main.o\n\ninclude $(ROOT)/build/gen.mk\n' "$name" > "$B/xtf/tests/$name/Makefile"
done
nice -n 19 make -C "$B/xtf" -j8 > "$B/logs/xtf-build.log" 2>&1
ls -la "$B/xtf/tests/u55-msix-race/test-hvm64-u55-msix-race" "$B/xtf/tests/u55-c10-guest/test-hvm64-u55-c10-guest"

# 6. Bake nested dom0 image (from XK-e2e base-dom0.qcow2)
cp -n /srv/qubes-lab/runs/completion-20261212/XK-e2e/vm/base-dom0.qcow2 "$VM/base-dom0.qcow2"
cp -n /srv/qubes-lab/runs/completion-20261212/XK-e2e/vm/vmkey "$VM/vmkey"
chmod 600 "$VM/vmkey"

rm -f "$VM/base-dom0-419.qcow2"
qemu-img create -f qcow2 -b "$VM/base-dom0.qcow2" -F qcow2 "$VM/base-dom0-419.qcow2" >/dev/null
RDIR="$B/runs/bake419"
rm -rf "$RDIR"; mkdir -p "$RDIR/bootdir"
cp "$B/builds/stock-dbg/xen.gz" "$RDIR/bootdir/xen.gz"
cat > "$RDIR/bootdir/xen_boot.cfg" <<EOF
set xen_cmdline="dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot"
set dom0_extra=""
EOF
truncate -s 8M "$RDIR/xenboot.img"
/sbin/mke2fs -q -t ext2 -L XENBOOT -d "$RDIR/bootdir" "$RDIR/xenboot.img"
qemu-system-x86_64 -name expu55-bake419 -smp 4 -m 4096 \
  -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx,+invtsc \
  -device intel-iommu,intremap=on,caching-mode=on,snoop-control=on \
  -netdev user,id=ptnet,restrict=on -device e1000e,netdev=ptnet,bus=pcie.0,addr=0x4 \
  -device nec-usb-xhci,id=ptxhci,bus=pcie.0,addr=0x5 \
  -device ich9-ahci,id=ptahci,bus=pcie.0,addr=0x6 \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:24550-:22 -device virtio-net-pci,netdev=n0,bus=pcie.0,addr=0x2 \
  -drive file="$VM/base-dom0-419.qcow2",if=virtio,cache=writeback \
  -drive file="$RDIR/xenboot.img",if=virtio,format=raw,readonly=on \
  -display none -no-reboot -serial file:"$RDIR/serial.log" \
  -pidfile "$RDIR/qemu.pid" -daemonize </dev/null >/dev/null 2>&1

SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=3 -p 24550 root@127.0.0.1"
for i in $(seq 1 120); do
  timeout 5 $SSH -n true 2>/dev/null && { echo "bake VM ssh ready t=$((i*2))s"; break; }
  sleep 2
done
$SSH 'pkill -x xenstored || true; pkill -x xenconsoled || true; sleep 1; rm -rf /tmp/d419 && mkdir -p /tmp/d419 && tar -xzf - -C /tmp/d419 && rm -rf /tmp/d419/usr/lib/pkgconfig && cp -af /tmp/d419/usr/. /usr/ && rm -rf /tmp/d419 && echo /usr/lib > /etc/ld.so.conf.d/xen419.conf && ldconfig && echo installed' < "$B/builds/dist-419.tar.gz"
scp -q -i "$VM/vmkey" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -P 24550 "$B/prep-dom0.sh" root@127.0.0.1:/root/prep-dom0.sh
$SSH -n 'bash /root/prep-dom0.sh' 2>&1 | tee "$B/logs/prep-dom0.log"
$SSH -n 'sync; nohup sh -c "sleep 1; poweroff" </dev/null >/dev/null 2>&1 &' || true
for i in $(seq 1 60); do
  kill -0 "$(cat "$RDIR/qemu.pid")" 2>/dev/null || { echo "bake VM powered off t=${i}s"; break; }
  sleep 1
done
kill -9 "$(cat "$RDIR/qemu.pid")" 2>/dev/null || true
rm -rf "$RDIR"
rm -f "$S/xen-4.19.6.tar.gz"
du -sh "$B"
echo "SETUP_ALL_DONE $(date -u +%FT%TZ)"
