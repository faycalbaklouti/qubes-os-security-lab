#!/bin/bash
# EXP-U64-ver lab build on aws2: upstream coreboot main + SeaBIOS master in the
# official coreboot-sdk container, three configurations, then the variants.
set -euo pipefail
LAB=/srv/lanes/EXP-U64-ver/work/lab
CB=/srv/lanes/EXP-U64-ver/work/repos/coreboot
IMG=docker.io/coreboot/coreboot-sdk:2026-09-27_97eb3c4d52
mkdir -p $LAB/roms $LAB/logs
{
	echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ)"
	echo "coreboot=$(git -C $CB rev-parse HEAD)"
	podman image inspect --format 'sdk={{.Id}} {{.RepoDigests}}' $IMG
} > $LAB/logs/build-host.txt
git -C $CB submodule update --init --depth 1 3rdparty/vboot >> $LAB/logs/build-host.txt 2>&1
git -C $CB submodule status 3rdparty/vboot >> $LAB/logs/build-host.txt

build() {
	local name=$1 cfg=$2
	podman run --rm --user 0:0 -e HOME=/root -v $CB:/build/coreboot -v $LAB:/lab -w /build/coreboot $IMG bash -c "
		set -euo pipefail
		export PATH=/opt/xgcc/bin:\$PATH
		git config --global --add safe.directory '*'
		make distclean
		cp /lab/configs/$cfg .config
		make olddefconfig
		nice -n 10 make -j12
		cp build/coreboot.rom /lab/roms/$name.rom
		cp .config /lab/roms/$name.config
		git -C payloads/external/SeaBIOS/seabios rev-parse HEAD > /lab/roms/$name.seabios-rev
		if [ ! -x /lab/roms/cbfstool ]; then make -C util/cbfstool -j8 && cp util/cbfstool/cbfstool /lab/roms/cbfstool; fi
	" > $LAB/logs/build-$name.log 2>&1
	echo "BUILT $name $(sha256sum $LAB/roms/$name.rom | cut -d' ' -f1) seabios=$(cat $LAB/roms/$name.seabios-rev)"
}

build A A.config
build B B.config
git -C $CB apply $LAB/crtm-fix.diff
git -C $CB diff -- src/security/tpm/tspi/crtm.c > $LAB/logs/C-crtm-applied.diff
build C B.config
git -C $CB checkout -- src/security/tpm/tspi/crtm.c
git -C $CB status --short > $LAB/logs/tree-status-after.txt

podman run --rm --user 0:0 -v $LAB:/lab -w /lab $IMG bash /lab/variants.sh > $LAB/logs/variants.log 2>&1
echo "end=$(date -u +%FT%TZ)" >> $LAB/logs/build-host.txt
echo BUILD_ALL_DONE
