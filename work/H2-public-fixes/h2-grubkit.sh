set -e
L=/srv/qubes-lab/runs/completion-20261212/H2-public-fixes
K=$L/kits/grub-xen-cmdline-alloc-checks
rm -rf $K; mkdir -p $K
cd $L/grub
f=$(git format-patch --subject-prefix='RFC PATCH' -o $K fdo/master..h2/xen-cmdline)
python3 - "$f" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
note = (
"RFC only because the author writes under a pseudonym and cannot sign\n"
"off (the Signed-off-by CI check would reject it). If the change is\n"
"useful, please take it over under your own name. It was prepared with\n"
"the help of an AI coding assistant.\n"
"\n"
"Tested in user space: the unchanged cmdline.c from master (3f18b9a49)\n"
"is compiled with ASan/UBSan against small shims for grub_malloc() and\n"
"friends, and each of the 33 allocations of a sample parse is made to\n"
"fail in turn. Before: 16 of them crash (NULL writes in grub_strncpy(),\n"
"NULL dereference in the cleanup loop). After: none do. GRUB itself was\n"
"not built or booted.\n"
)
i = s.index("\n---\n") + 5
open(p, "w").write(s[:i] + note + "\n" + s[i:])
PY
cat > $K/recipients.txt <<'EOF'
# GRUB no longer takes patches by mail (CONTRIBUTING on master, March 2026):
# code goes in as a merge request on https://gitlab.freedesktop.org/gnu-grub/grub/
# (verified freedesktop account needed; CI requires a Signed-off-by, which this
# author cannot give). Suggested route: open an issue there with the patch attached
# (ISSUE.md), asking a maintainer to carry it.
# Maintainers (MAINTAINERS on master):
Leo Sandoval <lsandova@redhat.com>
Marta Lewandowska <mlewando@redhat.com>
Alex Burmashev <alexander.burmashev@oracle.com>
Vladimir 'phcoder' Serbinenko <phcoder@gmail.com>
# Author of grub-core/kern/xen/cmdline.c (587db89af):
Aaron Rainbolt <arraybolt3@gmail.com>
# Mailing list (questions/announcements only now): grub-devel@lists.freedesktop.org
EOF
cp $L/logs/grub-harness.out $K/test-log.txt
cp $L/harness/grub/grub_harness.c $K/grub_harness.c
git -c user.name=check -c user.email=check@invalid checkout -q --detach fdo/master
git -c user.name=check -c user.email=check@invalid am -q $f && echo AM_OK_ON_FDO_MASTER
git am --abort 2>/dev/null || true
git checkout -q h2/xen-cmdline
ls -la $K
