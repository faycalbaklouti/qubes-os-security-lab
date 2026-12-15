#!/bin/bash
set -euo pipefail
W=/srv/e2e/usbip-yl
cd $W
exec >>$W/logs/build-base.log 2>&1
echo "== start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
if [ ! -d linux/.git ]; then
  git init -q linux
  git -C linux fetch -q --depth 1 https://github.com/torvalds/linux.git 09a36f3815fa2b8b490d085bd52abe1817fe9b25
  git -C linux checkout -q FETCH_HEAD
  git -C linux checkout -q -b base
  git -C linux config user.name lab; git -C linux config user.email lab@localhost
fi
cd linux
git log -1 --format='HEAD %H %s'
cp $W/kernel.config.base .config
./scripts/config -e USB_MON -m MEDIA_SUPPORT -e MEDIA_SUPPORT_FILTER -e MEDIA_CAMERA_SUPPORT -e MEDIA_USB_SUPPORT \
  -m VIDEO_DEV -m USB_VIDEO_CLASS -d USB_GSPCA -d MEDIA_ANALOG_TV_SUPPORT -d MEDIA_DIGITAL_TV_SUPPORT \
  -d MEDIA_RADIO_SUPPORT -d MEDIA_SDR_SUPPORT -d MEDIA_PLATFORM_SUPPORT -d MEDIA_TEST_SUPPORT \
  -m SOUND -m SND -m SND_USB_AUDIO -e SND_USB -d SND_HDA_INTEL -d SND_PCI -d SND_DRIVERS \
  -e KPROBES -e KPROBE_EVENTS -e FTRACE -e TRACING \
  -m USBIP_CORE -m USBIP_VHCI_HCD -m USBIP_HOST -e USB_ANNOUNCE_NEW_DEVICES \
  -e KASAN -e KASAN_GENERIC -e KASAN_INLINE -d PANIC_ON_OOPS
make olddefconfig >/dev/null
grep -E '^CONFIG_(KASAN|KASAN_INLINE|USBIP_CORE|USBIP_VHCI_HCD|USB_VIDEO_CLASS|SND_USB_AUDIO|USB_MON|KPROBE_EVENTS|MEDIA_SUPPORT|VIDEO_DEV|UBSAN|SLUB_DEBUG)=' .config
time make -j26 bzImage modules >$W/logs/make-base.log 2>&1 || { echo MAKE_FAILED; tail -40 $W/logs/make-base.log; exit 1; }
mkdir -p $W/k/base
cp arch/x86/boot/bzImage $W/k/base/; cp .config $W/k/base/kernel.config; make -s kernelrelease > $W/k/base/kernel.release
rm -rf $W/k/base/mods; make -s INSTALL_MOD_PATH=$W/k/base/mods INSTALL_MOD_STRIP=1 modules_install
sha256sum vmlinux arch/x86/boot/bzImage | tee $W/k/base/sha256.txt
echo "== done $(date -u +%FT%TZ) release=$(cat $W/k/base/kernel.release)"
