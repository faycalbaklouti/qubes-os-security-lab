#!/bin/sh
cd /srv/qubes-lab/tracker
echo "== EXP-U42 finding-02"; ls work/EXP-U42/finding-02/ 2>/dev/null; grep -n -i -E "get_argv|get_parent_handle|BUFFERSIZE|title|^# |summary" work/EXP-U42/finding-02/report.md | head -30
echo "== REV-255-UKI dup checks"; grep -n -B2 -A3 get_parent_handle work/REV-255-UKI/logs/06-duplicate-checks.txt | head -30
echo "== N1 patch pe_find_section"; grep -n -B3 -A3 pe_find_section work/N1-xen-fresh/q/main/0618-Validate-EFI-memory-descriptors.patch | head -20
cd /srv/qubes-lab/repos/xen
echo "== read_section fix"; git log --format='%h %ad %s' --date=short -S'AllocateAnyPages' -- xen/common/efi/boot.c | head -5
for c in $(git log --format='%h' -S'AllocateAnyPages' -- xen/common/efi/boot.c | head -2); do git show --stat --format='%H%n%s%n%b' $c | head -25; done
echo "== tag containing"; for c in $(git log --format='%h' -S'AllocateAnyPages' -- xen/common/efi/boot.c | head -2); do git tag --contains $c 2>/dev/null | head -3; git branch -r --contains $c 2>/dev/null | head -5; done
echo "== df75f77092 intro"; git show --stat --format='%H %ad %s' --date=short df75f77092 2>/dev/null | head -8; git tag --contains df75f77092 2>/dev/null | head -5
