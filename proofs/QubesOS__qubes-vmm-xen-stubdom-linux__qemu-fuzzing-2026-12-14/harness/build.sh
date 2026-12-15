#!/bin/bash
# audit fuzz builds of the stubdom QEMU (libFuzzer + ASan + UBSan, Xen and
# xen-pci-passthrough compiled in as in Makefile.stubdom).
#   r43f2     QEMU 9.0.2 + Qubes release4.3 queue + tracker fixes (as first-round r43fix) + bounce-reset patches
#   main2     QEMU 11.1.3 + Qubes main queue + bounce-reset patches
#   master    upstream QEMU master, unmodified
#   masterfix upstream QEMU master + earlier-lsi-test's lsi53c895a unplug fix
#   r43       QEMU 9.0.2 + Qubes release4.3 queue only (R4.3.2 as shipped)
#   main2q    main2 + earlier-lsi-test's lsi53c895a unplug fix
# usage: build.sh <variant> <jobs> <cpu list>
set -euo pipefail
B=$1 J=${2:-4} CPUS=${3:-16-31}
U=${AUDIT_ROOT:-/srv/audit}
S=$U/src
W=$U/build-$B
L=$U/logs
echo "== build $B host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rm -rf "$W"; mkdir -p "$W"; cd "$W"

apply() {
  if patch -p1 --forward --batch < "$2" > "$L/patch-$B-$(basename "$2").log" 2>&1; then
    echo "applied $1 $(basename "$2")"
  else
    echo "FAILED $1 $2"; cat "$L/patch-$B-$(basename "$2").log"; exit 1
  fi
}

case "$B" in
  r43|r43f2|main2|main2q)
    BASE=release4.3; case "$B" in main2*) BASE=main;; esac
    V=$(sed -n 's/^QEMU_VERSION := //p' "$S/stubdom-$BASE/Makefile.vars")
    tar -xf "$S/qemu-$V.tar.xz" --strip-components=1
    echo "qemu $V, stubdom $BASE"
    while read -r p; do
      case "$p" in ''|\#*) continue;; esac
      apply qubes "$S/stubdom-$BASE/qemu/patches/$p"
    done < "$S/stubdom-$BASE/qemu/patches/series"
    GA="$S/gui-agent-$BASE"
    if [ "$B" = r43f2 ]; then
      TP=$S/tracker-patches
      echo "tracker commit $(cat "$TP/TRACKER_COMMIT")"
      for p in xen-qemu/11326a-qemu-902-xen-hvm-dirty-bitmap.patch \
               xen-qemu/11326b-qemu-902-xen-mapcache-invalidation.patch \
               xen-qemu/11326c-qemu-902-lsi53c895a-unplug-msgout.patch \
               xen-qemu/11326d-qemu-902-xen-pt-usb-hardening.patch \
               saturation/s2-qemu-stubdom/01c-qemu-902-qubesgui-console-free.patch \
               saturation/s2-qemu-stubdom/03-qemu-xen-pt-and-backends.patch \
               saturation/s2-qemu-stubdom/04-qemu-usb-xhci-uas-libusb.patch \
               saturation/s2-qemu-stubdom/05-qemu-net-audio-ide-virtio.patch \
               $(cd "$TP" && ls post-saturation/p3-qemu-902/00[0-9][0-9]-*.patch); do
        apply tracker "$TP/$p"
      done
      rm -rf "$U/tmp/gui-agent-r43f2"; mkdir -p "$U/tmp"; cp -a "$GA" "$U/tmp/gui-agent-r43f2"; GA="$U/tmp/gui-agent-r43f2"
      patch -d "$GA" -p1 --forward --batch < "$TP/saturation/s2-qemu-stubdom/01-qubes-gui-agent-xen-hvm-stubdom-r43.patch" > /dev/null
      echo "applied tracker gui-agent s2/01 to header copy"
    fi
    if [ "$B" != r43 ]; then
      for p in "$S"/prior/first-round/bounce-reset/patch/000[12]-*.patch; do apply bounce-reset "$p"; done
      apply pt5-fix "$S/prior/earlier-live-test/src/pt5.diff"
    fi
    if [ "$B" = main2q ]; then
      apply qstub02-fix "$S/prior/earlier-lsi-test/patch/0001-hw-scsi-lsi53c895a-stop-SCRIPTS-execution-when-devic.patch"
    fi
    # Same stand-in for the Qubes GUI display backend as first-round (build2.sh).
    mkdir -p ui/gui-agent/include
    echo "# fuzz build: Qubes GUI display backend not built" > ui/gui-agent/meson.build
    cp "$GA/include/qubes-gui-qemu.h" ui/gui-agent/include/
    cat > ui/gui-agent/audit-surface-stub.c <<'STUB'
#include "qemu/osdep.h"
#include "ui/console.h"
#include "qubes-gui-qemu.h"

#define XC_PAGE_SHIFT 12
#define XC_PAGE_SIZE (1UL << XC_PAGE_SHIFT)

uint32_t qubesgui_domid;

uint8_t *qubesgui_alloc_surface_data(int width, int height, uint32_t **refs)
{
    size_t pages;
    void *data;

    pages = ((width * height * 4) + XC_PAGE_SIZE - 1) >> XC_PAGE_SHIFT;
    *refs = calloc(pages, sizeof(uint32_t));
    if (*refs == NULL || pages == 0) {
        return NULL;
    }
    if (posix_memalign(&data, XC_PAGE_SIZE, pages << XC_PAGE_SHIFT)) {
        return NULL;
    }
    memset(data, 0, pages << XC_PAGE_SHIFT);
    return data;
}
STUB
    if grep -q qubesgui_free_image_data ui/gui-agent/include/qubes-gui-qemu.h; then
      cat >> ui/gui-agent/audit-surface-stub.c <<'STUB'

void qubesgui_free_image_data(pixman_image_t *image, void *opaque)
{
    free(pixman_image_get_data(image));
}
STUB
    fi
    if grep -q "'display-surface.c'," ui/meson.build; then CALLER=display-surface.c; else CALLER=console.c; fi
    sed -i "0,/'$CALLER',/s//'$CALLER',\n  'gui-agent\/audit-surface-stub.c',/" ui/meson.build
    grep -q "gui-agent/audit-surface-stub.c" ui/meson.build || { echo "stub not added to ui/meson.build"; exit 1; }
    sed -i "s/dependency('vchan-xen', required: true/dependency('vchan-xen', required: false/" meson.build
    grep -c "dependency('vchan-xen', required: false" meson.build | grep -qx 1 || { echo "vchan-xen line not found"; exit 1; }
    FLAVOUR=qubes
    ;;
  master|masterfix)
    git -C "$S/qemu-master" archive HEAD | tar -x
    echo "qemu master $(git -C "$S/qemu-master" rev-parse HEAD)"
    git -C "$S/qemu-master" submodule status 2>/dev/null | head -3 || true
    if [ "$B" = masterfix ]; then
      apply qstub02-fix "$S/prior/earlier-lsi-test/patch/0001-hw-scsi-lsi53c895a-stop-SCRIPTS-execution-when-devic.patch"
    fi
    FLAVOUR=upstream
    ;;
  *) echo "unknown variant $B"; exit 2;;
esac

python3 "$U/harness/audit_harness.py" "$W" "$U/harness" "$FLAVOUR"

if grep -q "option('sanitizers'" meson_options.txt; then SAN="--enable-sanitizers"; else SAN="--enable-asan --enable-ubsan"; fi
mkdir build && cd build
CC=clang CXX=clang++ ../configure --target-list=i386-softmmu --enable-fuzzing $SAN \
  --disable-werror --disable-docs --disable-tools --disable-guest-agent --enable-slirp \
  --enable-xen --enable-xen-pci-passthrough \
  --extra-cflags="-DXEN_PT_LOGGING_ENABLED=1 -DXENFEAT_dm_msix_all_writes=20" \
  > "$L/configure-$B.log" 2>&1 || { tail -40 "$L/configure-$B.log"; exit 1; }
grep -E "^ *(Xen support|xen pci passthrough|fuzzing support|sanitizers|ASan|UBSan)" "$L/configure-$B.log" || true
echo "configured ($SAN)"
taskset -c "$CPUS" nice -n 10 ninja -j"$J" qemu-fuzz-i386 > "$L/ninja-$B.log" 2>&1 || { tail -60 "$L/ninja-$B.log"; exit 1; }
ls -la qemu-fuzz-i386
nm qemu-fuzz-i386 | grep -E " (__FUZZ_COUNTERS_START|__FUZZ_COUNTERS_END|_ZN6fuzzer3TPCE|__start___sancov_cntrs|__stop___sancov_cntrs|xc_version|xendevicemodel_set_mem_type)$" || true
grep -c "CONFIG_STUBDOM" config-host.h || true
echo "== built $B $(date -u +%FT%TZ)"
