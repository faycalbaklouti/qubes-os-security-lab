#!/bin/bash
# EXP-U64-ver boots on aws4: one fresh swtpm per boot, KVM, ROM in pflash,
# reader disk as the first AHCI disk, COM1 to serial.log. Usage: run.sh ROM...
set -euo pipefail
LAB=/srv/lanes/EXP-U64-ver-lab
cd $LAB
mkdir -p runs logs
{
	echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) date=$(date -u +%FT%TZ)"
	qemu-system-x86_64 --version | head -1
	swtpm --version | head -1
	sha256sum reader.img
} >> logs/run-host.txt

boot() {
	local name=$1
	local D=$LAB/runs/$name
	local T=/tmp/u64ver-tpm/$name
	rm -rf $D $T
	mkdir -p $D $T
	cp roms/$name.rom $D/fw.rom
	swtpm_setup --tpm2 --tpm-state $T --pcr-banks sha256 --overwrite > $D/swtpm_setup.log 2>&1
	swtpm socket --tpm2 --tpmstate dir=$T --ctrl type=unixio,path=$T/tpm.sock \
		--log file=$T/swtpm.log,level=1 --terminate &
	local sw=$!
	local i=0
	while [ ! -S $T/tpm.sock ] && [ $i -lt 100 ]; do sleep 0.05; i=$((i + 1)); done
	local rc=0
	timeout 300 qemu-system-x86_64 -name u64ver-$name \
		-machine q35,smm=on,accel=kvm -cpu host -smp 1 -m 1024 -no-reboot -display none \
		-global driver=cfi.pflash01,property=secure,value=off \
		-drive if=pflash,format=raw,unit=0,file=$D/fw.rom \
		-drive file=$LAB/reader.img,format=raw,if=none,id=hd0,snapshot=on \
		-device ide-hd,drive=hd0,bus=ide.0 \
		-chardev socket,id=chrtpm,path=$T/tpm.sock \
		-tpmdev emulator,id=tpm0,chardev=chrtpm -device tpm-tis,tpmdev=tpm0 \
		-net none -serial file:$D/serial.log > $D/qemu.log 2>&1 || rc=$?
	kill $sw 2>/dev/null || true
	wait $sw 2>/dev/null || true
	cp $T/swtpm.log $D/swtpm.log 2>/dev/null || true
	rm -rf $T
	grep -a '^PCR-sha256-' $D/serial.log | tr -d '\r' > $D/pcrs.txt || true
	echo "DONE $name qemu_rc=$rc probe_marker=$(grep -ac 'U64-VER\] CBFS payload img/u64ver ran' $D/serial.log || true) pcrs=$(wc -l < $D/pcrs.txt)"
}

for n in "$@"; do boot "$n"; done
echo RUN_ALL_DONE
