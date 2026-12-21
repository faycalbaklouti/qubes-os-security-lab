#!/bin/sh
cd /srv/qubes-lab/runs/completion-20261212
echo "== verdicts on related leads"; grep -H -E "VERDICT (X44-0369-01|X44-0321-0[1-4]|X44-0290|X44-0309-01|X44-0330-0[12])" XV-0*/VERIFY.md 2>/dev/null
echo "== XV lanes listing those lanes"; grep -l -E "XF44-0369|XF44-0321|XF44-0290|XF44-0309" XV-0*/SUMMARY.md 2>/dev/null
cd /srv/qubes-lab/tracker
echo "== bunzip2 patches"; ls patches/verified/post-saturation/p1-xen-419/ 2>/dev/null | grep -i -E "bunzip|gunzip|inflate|libelf|efi|tboot" 
echo "== s1-xen-boot patches"; ls patches/verified/saturation/s1-xen-boot/ 2>/dev/null
for p in patches/verified/post-saturation/p1-xen-419/0007-* patches/verified/post-saturation/p1-xen-419/0008-* patches/verified/post-saturation/p1-xen-419/0009-* patches/verified/saturation/s1-xen-boot/0009-*; do echo "##### $p"; sed -n '1,200p' "$p" | grep -v '^index ' | head -90; done
