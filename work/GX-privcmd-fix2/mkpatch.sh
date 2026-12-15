#!/bin/bash
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/GX-privcmd-fix2
mkdir -p $L/logs
cd $L
[ -d linux ] || git clone -q --shared --no-checkout /srv/qubes-lab/runs/completion-20261212/GX-kernels/src linux
cd linux
git checkout -q -B fix2 c7e6e95444f8ce006354c276220cbcf1948d086a
python3 - <<'PY'
p='drivers/xen/privcmd.c'
s=open(p).read()
old="""	vma = find_vma(mm, kdata.addr);
	if (!vma || vma->vm_ops != &privcmd_vm_ops) {
		rc = -EINVAL;
		goto out;
	}

	pfns = kzalloc_objs(*pfns, kdata.num"""
new="""	vma = find_vma(mm, kdata.addr);
	if (!vma || vma->vm_ops != &privcmd_vm_ops || vma->vm_private_data ||
	    kdata.addr != vma->vm_start || kdata.num > INT_MAX ||
	    DIV_ROUND_UP_ULL(kdata.num, XEN_PFN_PER_PAGE) != vma_pages(vma)) {
		rc = -EINVAL;
		goto out;
	}

	pfns = kzalloc_objs(*pfns, kdata.num"""
assert s.count(old)==1
open(p,'w').write(s.replace(old,new))
PY
git -c user.name=faycalbaklouti -c user.email=uugzozefng@proton.me commit -q -a -F $L/commitmsg.txt --date='2026-12-12T17:00:00Z'
git -c user.name=faycalbaklouti -c user.email=uugzozefng@proton.me format-patch -1 --subject-prefix='RFC PATCH' --base=c7e6e95444f8ce006354c276220cbcf1948d086a -o $L/out
git diff c7e6e95444f8 --stat
