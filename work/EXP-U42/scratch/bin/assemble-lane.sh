#!/bin/bash
set -u
LANE=/srv/qubes-lab/runs/completion-20261212/EXP-U42
S=$LANE/scratch
L=$S/logs
OUT=$LANE/out-staging
cd "$LANE"

mkdir -p logs/serial logs/screens logs/waves logs/scripts logs/early
cp -f "$L"/*-com1.log logs/serial/ 2>/dev/null
cp -f "$L"/*.png logs/screens/ 2>/dev/null
cp -f "$L"/wave*.log logs/waves/ 2>/dev/null
cp -f "$L"/offline-collect/inventory.txt logs/early/offline-inventory.txt 2>/dev/null
cp -f "$S"/bin/*.sh "$S"/bin/*.py "$S"/bin/25_unified_xen_linux "$S"/bin/generate-boot-img.sh "$S"/bin/uki-generate logs/scripts/ 2>/dev/null
cp -f "$S"/uki/pecheck-*.txt "$S"/uki/gbi-*.log logs/waves/ 2>/dev/null
[ -d "$OUT" ] && cp -rf "$OUT"/. "$LANE"/

poc() {
  local dir="$1"; shift
  mkdir -p "$dir/poc"
  for f in "$@"; do
    for g in $f; do [ -e "$g" ] && cp -f "$g" "$dir/poc/"; done
  done
}
poc finding-01 "logs/scripts/wave5-v2.sh" "logs/waves/wave5.log" "logs/serial/15*-com1.log" "logs/serial/14*-com1.log" "logs/screens/15*.png" "logs/early/offline-inventory.txt"
poc finding-02 "logs/scripts/wave6-v3.sh" "logs/waves/wave6.log" "logs/serial/16a-*" "logs/serial/16b-*" "logs/serial/16c-*" "logs/screens/16a-*.png" "logs/screens/16b-*.png" "logs/scripts/25_unified_xen_linux"
poc finding-03 "logs/scripts/wave6-v3.sh" "logs/waves/wave6.log" "logs/waves/gbi-stock.log" "logs/waves/gbi-patched.log" "logs/serial/16d-*" "logs/scripts/generate-boot-img.sh"
poc finding-04 "logs/scripts/wave7-xenspec.sh" "logs/waves/wave7.log" "logs/serial/17*-com1.log"
poc finding-05 "logs/early/pesign-verify.log"
poc finding-06 "logs/early/pecheck-verify.log" "logs/waves/pecheck-*.txt"
poc reruns/exp-u3-01-xen-efi-install "logs/scripts/wave4c-13.sh" "logs/waves/wave4c-13.log" "logs/serial/13a-*" "logs/serial/13b-*" "logs/serial/13c-*"

mkdir -p finding-02/patch finding-03/patch finding-04/patch finding-05/patch finding-06/patch
cp -f patches/qubes-vmm-xen-unified-generate-boot-img.patch finding-03/patch/
cp -f patches/qubes-vmm-xen-spec-efibootmgr18.patch finding-04/patch/
cp -f patches/qubes-builderv2-pesign-size-guard.patch finding-05/patch/
cp -f patches/qubes-pecheck-vma-sizeofimage.patch finding-06/patch/
rmdir finding-02/patch 2>/dev/null

stage() {
  local name="$1" src="$2"
  rm -rf "proof-for-publish/$name"
  mkdir -p "proof-for-publish/$name/raw"
  cp -rf "$src"/poc/. "proof-for-publish/$name/raw/"
  [ -d "$src/patch" ] && mkdir -p "proof-for-publish/$name/raw/prototype-patch" && cp -f "$src"/patch/* "proof-for-publish/$name/raw/prototype-patch/"
  find "proof-for-publish/$name/raw" -type f \( -name '*.log' -o -name '*.txt' -o -name '*.sh' -o -name '*.py' -o -name '*.patch' \) -exec sed -i -e 's/ip-172-31-[0-9]*-[0-9]*/kvm-lab-host/g' -e 's/qubes-lab-aws2/lane-host/g' {} +
}
stage QubesOS__qubes-anaconda__efi-stub-root-dev-only finding-01
stage QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline finding-02
stage QubesOS__qubes-vmm-xen-unified__generate-boot-img finding-03
stage QubesOS__qubes-vmm-xen__xen-efi-custom-dir finding-04
stage QubesOS__qubes-builderv2__pesign-size-guard finding-05
stage QubesOS__qubes-pecheck__section-layout-checks finding-06
stage QubesOS__qubes-core-admin-linux__xen-efi-install-efibootmgr18-r432 reruns/exp-u3-01-xen-efi-install

echo "=== leftover lab identifiers in proof-for-publish ==="
grep -rlE 'ip-172-31|qubes-lab-aws2|i-0[0-9a-f]{8,}' proof-for-publish/ || echo "none"
du -sh logs proof-for-publish finding-0* reruns 2>/dev/null
find "$LANE" -maxdepth 2 -newer "$S/bin/wave7-xenspec.sh" -type d | sort | head -40
