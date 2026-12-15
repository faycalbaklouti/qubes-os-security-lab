#!/bin/bash
# RESUBMIT-CODE-linux-utils-w2: stock, fixed and reverted receiver for qubes-linux-utils#157, one throwaway qube only.
set -u
D=/root/e2e/luw2
exec >> "$D/run157.log" 2>&1
V=e2e-luw2-x1
qwait() { local i; for i in $(seq 240); do qvm-check -q dom0 2>/dev/null && return 0; sleep 5; done; echo "qubesd did not answer for 20 minutes"; exit 1; }
qwait
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm $(cat /sys/kernel/mm/ksm/run)"
rpm -q qubes-core-dom0-linux qubes-utils-libs
sha256sum "$D"/rpms/*157*.rpm
qvm-check -q "$V" 2>/dev/null && qvm-remove -f "$V"
qvm-create -q -C AppVM -t fedora-44-xfce -l red --prop netvm= "$V" && qvm-tags "$V" add e2e-luw2 && qvm-start -q "$V"
for f in fix rev; do qvm-run -q -u root --pass-io "$V" "cat > /root/$f.rpm" < "$D/rpms/qubes-utils-libs-4.3.19-1.fc44.luw2${f}157.x86_64.rpm"; done
T=$D/t157
rm -rf "$T"; mkdir -p "$T/user/.local/share/applications" "$T/user/Desktop" "$T/bad/sub" "$T/ok/sub"
printf '[Desktop Entry]\nName=Terminal\n' > "$T/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop"
ln -s "$T/user/.local/share/applications/org.qubes-os.vm._Box86.org.gnome.Terminal.desktop" "$T/user/Desktop/Terminal.desktop"
ln -s "$(printf 'x\001y')" "$T/bad/sub/link"
echo data > "$T/ok/sub/f.txt"; ln -s sub/f.txt "$T/ok/link"
echo "== dom0 trees"
(cd "$T" && find user bad ok -printf '%y %p %l\n' | sort | cat -v)
run() {
    local arm=$1 t
    echo "--- $arm: receiving qube has $(qvm-run -q -u root --pass-io "$V" 'rpm -q qubes-utils-libs; sha256sum /usr/lib64/libqubes-rpc-filecopy.so.2 | cut -c1-16' | tr '\n' ' ')"
    for t in user bad ok; do
        qwait
        qvm-run -q --pass-io "$V" 'rm -rf ~/QubesIncoming'
        (cd "$T" && qvm-copy-to-vm "$V" "$t" 2>&1 | grep -v -E '^sent |Gtk-WARNING|^$'; echo "exit status: ${PIPESTATUS[0]}") | sed "s/^/$arm $t: /"
        qvm-run -q --pass-io "$V" "cd ~/QubesIncoming/dom0 2>/dev/null && find . -printf '%y %p %l\n' | sort" | sed "s/^/$arm $t arrived: /"
    done
}
run stock
qvm-run -q -u root --pass-io "$V" 'rpm -Uvh /root/fix.rpm 2>&1 | tail -1'
run fixed
qvm-run -q -u root --pass-io "$V" 'rpm -Uvh /root/rev.rpm 2>&1 | tail -1'
run reverted
qvm-shutdown -q --wait "$V"
echo "== done $(date -u +%FT%TZ)"
