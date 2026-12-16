git clone -q https://github.com/QubesOS/qubes-builder-gentoo && git -C qubes-builder-gentoo fetch -q origin pull/15/head && git -C qubes-builder-gentoo checkout -q FETCH_HEAD && git -C qubes-builder-gentoo rev-parse HEAD
d=www/releases/amd64/autobuilds; mkdir -p $d
wget -q -P $d https://distfiles.gentoo.org/releases/amd64/autobuilds/latest-stage3-amd64-systemd.txt
s=$(sed -n 6p $d/latest-stage3-amd64-systemd.txt | cut -d' ' -f1)
mkdir -p $d/$(dirname $s) x chroot && touch x/MODIFIED && tar cJf $d/$s -C x .
{ cat $d/latest-stage3-amd64-systemd.txt; echo '# SHA512 HASH'; (cd $d/$(dirname $s) && sha512sum $(basename $s)); } > $d/$s.DIGESTS
python3 -m http.server -d www 8000 >/dev/null 2>&1 & sleep 1
GNUPGHOME=$(mktemp -d) GENTOO_DISTFILES=http://127.0.0.1:8000 CACHE_DIR=$PWD/cache \
  TEMPLATE_CONTENT_DIR=$PWD/qubes-builder-gentoo/scripts bash qubes-builder-gentoo/prepare-chroot-base $PWD/chroot gentoo; echo "exit code: $?"
ls chroot/MODIFIED; kill $!
