#!/bin/bash
# forum-guides T1a (guide 18987 GRUB line), T5 (guide 19000 automation device id), T7 (dom0 local RPM signature default)
set -u
D=/root/completion-20261212/forum-guides/t1; mkdir -p $D
echo "## boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname) date $(date -u +%FT%TZ)"
cp -a /etc/default/grub $D/grub.default.orig
echo '### T1a variant A: reader sets GRUB_CMDLINE_LINUX to the value shown in the guide (first line replaced)'
python3 - <<'PY'
p='/etc/default/grub'
s=open(p).read().split('\n')
for i,l in enumerate(s):
    if l.startswith('GRUB_CMDLINE_LINUX=') and '$GRUB_CMDLINE_LINUX' not in l:
        s[i]='GRUB_CMDLINE_LINUX="quiet rhgb nouveau.modeset=0 rd.driver.blacklist=nouveau video=vesa:off"'
        break
open(p,'w').write('\n'.join(s))
PY
diff -u $D/grub.default.orig /etc/default/grub
grub2-mkconfig -o $D/grub.guide-replace.cfg >/dev/null 2>&1; echo "mkconfig exit $?"
echo 'dom0 kernel line in the generated config:'
grep -m1 -E '^[[:space:]]*module2[[:space:]]+/vmlinuz' $D/grub.guide-replace.cfg
echo '### T1a variant B: reader appends the options to the existing first line'
cp -a $D/grub.default.orig /etc/default/grub
python3 - <<'PY'
p='/etc/default/grub'
s=open(p).read().split('\n')
for i,l in enumerate(s):
    if l.startswith('GRUB_CMDLINE_LINUX=') and '$GRUB_CMDLINE_LINUX' not in l:
        s[i]=l[:-1]+' nouveau.modeset=0 rd.driver.blacklist=nouveau video=vesa:off"'
        break
open(p,'w').write('\n'.join(s))
PY
grub2-mkconfig -o $D/grub.guide-append.cfg >/dev/null 2>&1; echo "mkconfig exit $?"
grep -m1 -E '^[[:space:]]*module2[[:space:]]+/vmlinuz' $D/grub.guide-append.cfg
cp -a $D/grub.default.orig /etc/default/grub && cmp $D/grub.default.orig /etc/default/grub && echo 'RESTORED /etc/default/grub (cmp identical)'
echo 'live /boot/grub2/grub.cfg untouched:'; grep -m1 -E '^[[:space:]]*module2[[:space:]]+/vmlinuz' /boot/grub2/grub.cfg

echo '### T5: gpu_template install.sh dom0 block, run on this machine'"'"'s real lspci output'
lspci | grep VGA
gpu=$(lspci | grep VGA | head -1)
gpu_id=$(echo "$gpu" | cut -d ' ' -f 1 | cut -d ':' -f 2)
gpu_id=$(echo "$gpu_id" | sed 's/_/:/g')
echo "script computes gpu_id=[$gpu_id] -> grub option rd.qubes.hide_pci=$gpu_id ; qvm-pci attach target dom0:$(echo "$gpu_id" | sed 's/:/_/g')"
PB=/usr/lib/dracut/modules.d/90qubes-pciback/qubes-pciback.sh
ls -la $PB; rpm -qf $PB
eval "$(sed -n '/^resolve_dev() {/,/^}/p' $PB)"
echo "shipped resolve_dev($gpu_id) -> [$(resolve_dev "$gpu_id" 2>&1)]"
echo "shipped resolve_dev(00:01.0) -> [$(resolve_dev 00:01.0 2>&1)]  (what the guide's manual step would give)"
echo "qvm-pci device list has: $(qvm-pci | grep -c "dom0:$(echo "$gpu_id" | sed 's/:/_/g') ") entries for dom0:$(echo "$gpu_id" | sed 's/:/_/g')"

echo '### T7: dnf5 signature defaults for local RPM files in dom0'
dnf5 --version | head -2
dnf5 --dump-main-config 2>/dev/null | grep -iE 'gpgcheck|localpkg' 
