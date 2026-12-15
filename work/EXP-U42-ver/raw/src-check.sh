
set +e
cd /srv/qubes-lab/repos
ls -d qubes-anaconda qubes-grub2 qubes-vmm-xen qubes-vmm-xen-unified qubes-builderv2 qubes-pecheck qubes-antievilmaid 2>&1
echo "=== anaconda efi.py write_config"
cd /srv/qubes-lab/repos/qubes-anaconda && git log -1 --format='%h %cd %s' origin/main && git show origin/main:pyanaconda/modules/storage/bootloader/efi.py | grep -n -A26 'def write_config'
grep -rn 'root-dev-only' . 2>/dev/null | head
echo "=== qubes-grub2 release4.3 posttrans"
cd /srv/qubes-lab/repos/qubes-grub2 && git fetch -q origin 2>/dev/null; git log -3 --format='%h %cd %s' origin/release4.3; git show origin/release4.3:grub.macros 2>/dev/null | grep -n -B3 -A30 'root-dev-only' | head -80
git grep -n 'root-dev-only' origin/release4.3 -- '*.spec*' '*.macros' 2>/dev/null | head
echo "=== xen-unified 25_unified"
cd /srv/qubes-lab/repos/qubes-vmm-xen-unified && git log -1 --format='%h %cd' origin/main; f=$(git ls-tree -r --name-only origin/main | grep -E '25_unified'); echo $f; git show origin/main:$f | grep -n -E 'WIP|chainload|insmod|-- ' | head -20
echo "--- generate-boot-img"; f=$(git ls-tree -r --name-only origin/main | grep generate-boot-img); git show origin/main:$f | grep -n -E 'cpio|truncate|size=|tree' ; git show origin/main:$(git ls-tree -r --name-only origin/main | grep 'spec.in' | head -1) | grep -n -E 'uki-xen-signed|/boot/' | head
echo "=== xen %post awk"
cd /srv/qubes-lab/repos/qubes-vmm-xen && git log -1 --format='%h %cd' origin/main; git show origin/main:xen.spec.in | grep -n -A12 'EFI_DIR=\$(efibootmgr' | head -20
echo "=== PESign"
cd /srv/qubes-lab/repos/qubes-builderv2 && git log -1 --format='%h %cd' origin/main; git show origin/main:rpc/qubesbuilder.PESign | grep -n -E 'head|100|pecheck|pesign'
echo "=== pecheck"
cd /srv/qubes-lab/repos/qubes-pecheck && git log -1 --format='%h %cd' --all; git grep -n -i -E 'overlap|IMAGE_SCN_CNT' $(git rev-parse HEAD) -- '*.c' | head -20
echo "=== AEM uefi/pcr"
cd /srv/qubes-lab/repos/qubes-antievilmaid 2>/dev/null && git log -1 --format='%h %cd' origin/main && git grep -n -i -E 'SEAL_TO_PCRS|pcr.?1[789]|uefi|efi' origin/main | head -20
