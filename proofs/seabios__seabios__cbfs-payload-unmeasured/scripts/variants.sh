#!/bin/bash
# audit-verify: ROM variants for the measurement-coverage tests, and per-file
# hashes showing exactly which CBFS contents differ between variants.
# Runs inside the coreboot-sdk container with /lab mounted.
set -euo pipefail
cd /lab
CBT=/lab/roms/cbfstool
R=/lab/roms
export PATH=/opt/xgcc/bin:$PATH

i386-elf-as --32 -o probe.o probe.S
i386-elf-ld -m elf_i386 -Ttext=0x200000 -e _start -o probe.elf probe.o
printf '/rom@img/u64ver\n/pci@i0cf8/*@1f,2/drive@0/disk@0\n' > bootorder-probe
sha256sum probe.S probe.elf bootorder-probe

addprobe() {
	local out=$1 in=$2
	shift 2
	cp "$in" "$out"
	$CBT "$out" add-payload "$@" -f probe.elf -n img/u64ver -c none
	$CBT "$out" add "$@" -f bootorder-probe -n bootorder -t raw
}

# A: TPM measured boot, no vboot, no CBFS verification
addprobe $R/A-probe.rom $R/A.rom
python3 patchbyte.py $R/A.rom $R/A-rsmod.rom 'romstage starting' 0 R
# B: vboot RW_AB + CBFS verification, upstream crtm.c
python3 patchbyte.py $R/B.rom $R/B-bbmod.rom 'bootblock starting' 0 B
addprobe $R/B-probe.rom $R/B.rom -r COREBOOT
# C: B with the prototype crtm.c change
python3 patchbyte.py $R/C.rom $R/C-bbmod.rom 'bootblock starting' 0 B
addprobe $R/C-probe.rom $R/C.rom -r COREBOOT

for rom in A A-probe A-rsmod B B-bbmod B-probe C C-bbmod C-probe; do
	f=$R/$rom.rom
	echo "== $rom $(sha256sum "$f" | cut -d' ' -f1)"
	$CBT "$f" print > $R/$rom.cbfs-list.txt 2>&1 || true
	for n in bootblock fallback/romstage fallback/postcar fallback/ramstage fallback/payload bootorder img/u64ver; do
		if $CBT "$f" extract -n $n -f /tmp/x.bin -U >/dev/null 2>&1; then
			echo "   RO $n $(sha256sum /tmp/x.bin | cut -d' ' -f1)"
		else
			echo "   RO $n absent"
		fi
	done
	if $CBT "$f" read -r FMAP -f /tmp/fmap.bin >/dev/null 2>&1; then
		echo "   FMAP $(sha256sum /tmp/fmap.bin | cut -d' ' -f1)"
	fi
done

for rom in B B-probe C C-probe; do
	$CBT $R/$rom.rom print -r FW_MAIN_A > $R/$rom.fw_main_a-list.txt 2>&1 || true
	$CBT $R/$rom.rom print -r COREBOOT -v > $R/$rom.cbfs-verbose.txt 2>&1 || true
done
echo VARIANTS_DONE
