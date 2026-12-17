#!/bin/bash
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/EXP-U70
NAME=QubesOS__linux-next__privcmd-pv-ioreq-alias
P=$L/proof-for-publish/$NAME
rm -rf "$P"
mkdir -p "$P/logs" "$P/harness"
san() {
	sed -e 's/e2e-exp-u70-//g' -e 's/EXPU70_/TEST_/g' -e 's/EXPU70-/TEST-/g' \
	    -e "s#$L#\$LAB#g" -e 's#/srv/qubes-lab/forks/linux-next#$LINUX_NEXT_CLONE#g' -e 's#/srv/qubes-lab#$LABHOST#g' \
	    -e 's/exp-u70-dom0/dom0/g' -e 's/EXP-U70 test probe/test probe/g' \
	    -e 's/exp-u70/test/g' -e 's/EXP-U70/test/g'
}
while read -r src dst; do
	san < "$L/notes/$src" > "$P/logs/$dst"
done <<'EOF'
pv-remap-arm1-stock-tip.log remap-arm1-stock.log
pv-remap-arm2-fixed.log remap-arm2-fixed.log
pv-remap-arm3-reverted.log remap-arm3-reverted.log
pv-harm-harm-arm1-stock-tip.log consequence-arm1-stock.log
pv-harm-harm-arm2-fixed.log consequence-arm2-fixed.log
pv-harm-harm-arm3-reverted.log consequence-arm3-reverted.log
pv-remap-tip-stock-run2.log remap-highmem-stock.log
EOF
for f in pvioreq.c pvremap_probe.c memhog.c Kbuild; do san < "$L/harness/$f" > "$P/harness/$f"; done
for f in pv-remap-test.sh pv-harm-test.sh guest-init.sh dom0-init.sh mkvm.sh vm-start.sh vm-stop.sh \
	 run-arm.sh run-harm.sh rebuild-harness.sh vmssh Containerfile.rootfs; do
	san < "$L/vm/$f" > "$P/harness/$f"
done
for f in kbuild.sh kbuild-in-container.sh Containerfile.kbuild mkfix.sh; do san < "$L/notes/$f" > "$P/harness/$f"; done
cp "$L/notes/privcmd-pv-ioreq-mapping.diff" "$P/"
cp "$L/notes/proof-README.md" "$P/README.md"
{
	echo "qubes-dev tip: $(head -1 $L/notes/qubes-dev-tip.txt) (recorded $(sed -n 2p $L/notes/qubes-dev-tip.txt))"
	echo "base: next-20261214 18bc3012f24ca15c0650f707cbaf55e49d3d64f8"
	echo "commit under test: 625da9654a880f28b755dded0c7f68cdd3e66c40 xen/privcmd: fix ioeventfd crash under PV domain"
	echo "xen: xen-hypervisor-4.19.6-9.fc41, xen-runtime-4.19.6-9.fc41, xen-libs-4.19.6-9.fc41 (Qubes R4.3 security-testing dom0 repository)"
	echo "fixed tree: $(git -C $L/build/linux-fix diff --stat | tail -1)"
	echo
	echo "kernel config (both builds):"
	grep -E '^CONFIG_(XEN_PV_DOM0|XEN_PVH|XEN_PRIVCMD|XEN_PRIVCMD_EVENTFD|XEN_VIRTIO|XEN_DEV_EVTCHN_EVENTFD|XEN_GNTDEV_DMABUF|XEN_UNPOPULATED_ALLOC|KFENCE|DEBUG_VM|DEBUG_LIST|PROVE_LOCKING|DEBUG_OBJECTS)=' "$L/build/out-tip/.config"
	echo
	echo "sha256:"
	(cd "$L/vm" && sha256sum xen-4.19.6-9.elf dom0-bzImage-tip dom0-bzImage-fix)
	(cd "$L/harness" && sha256sum pvioreq pvremap_probe.ko memhog)
	(cd "$P" && sha256sum privcmd-pv-ioreq-mapping.diff harness/*.c)
} > "$P/versions.txt"
cd "$P"
find . -type f | sort | while read -r f; do
	if git -C /srv/qubes-lab/tracker check-ignore -q "proofs/$NAME/${f#./}"; then
		echo "IGNORED: $f ($(git -C /srv/qubes-lab/tracker check-ignore -v "proofs/$NAME/${f#./}"))"
	fi
done
echo "ignore check done"
grep -r -n -E 'exp-u70|EXP-U70|EXPU70|/srv/qubes-lab|ip-10-|44\.255|3\.81\.|54\.145|16\.148|198\.244' . && echo "LEFTOVER_IDENTIFIERS" || echo "no lane or host identifiers left"
du -sh "$P"
find . -type f | sort
