#!/bin/sh
cd /srv/qubes-lab/runs/completion-20261212
echo "== lanes"; grep -l -E "peek_old_byte|unlzma.c:(41[0-9]|29[0-9]|30[0-9])|rep0 = cst.rep1|short rep|rep match" */FINDINGS.md */VERIFY.md */VARIANTS.md 2>/dev/null | head
grep -h -E "^## LEAD .*unlzma" */FINDINGS.md */VARIANTS.md 2>/dev/null | head
cd /srv/qubes-lab/tracker
echo "== tracker"; grep -rIl --exclude-dir=.git -e "peek_old_byte" . 2>/dev/null | head; ls patches/verified/post-saturation/p1-xen-419/ | grep -i lzma
cd /srv/qubes-lab/repos/xen && echo "== dev-qubes unlzma"; sha256sum xen/common/unlzma.c; git log --oneline -3 -- xen/common/unlzma.c
ls /srv/qubes-lab/repos | grep -i -E "^linux$|linux-stable|^linux" | head
