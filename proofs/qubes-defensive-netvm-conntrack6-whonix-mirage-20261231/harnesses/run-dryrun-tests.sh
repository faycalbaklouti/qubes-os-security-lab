#!/bin/bash
## Run the whonix-firewall dry-run test suite (tests/test_firewall_dry_run.sh)
## inside a throwaway chroot in a private mount namespace, so the destructive
## install and cleanup steps of the suite cannot touch the host.
## Usage: run-dryrun-tests.sh FIREWALL_SRC HELPER_SCRIPTS_SRC OUTDIR
## OUTDIR receives the generated nft scripts. Exit status is the suite's.
set -o errexit -o nounset -o pipefail

if [ "${1:-}" != "--inner" ]; then
  src="$(cd "$1" && pwd)"
  helper="$(cd "$2" && pwd)"
  outdir="$(mkdir -p "$3" && cd "$3" && pwd)"
  exec unshare --mount --propagation private -- "$(readlink -f "$0")" --inner "${src}" "${helper}" "${outdir}"
fi

shift
src="$1"; helper="$2"; outdir="$3"
export TMPDIR=/tmp
newroot="$(mktemp -d /tmp/whonix-nft-root.XXXXXX)"
mount -t tmpfs tmpfs "${newroot}"
trap 'umount -R "${newroot}" 2>/dev/null || true; rmdir "${newroot}" 2>/dev/null || true' EXIT
mkdir -p "${newroot}"/{usr/bin,usr/sbin,usr/lib,usr/lib64,usr/libexec,usr/share,etc,var/lib,run,proc,dev,tmp,out,src,host}
mkdir -p "${newroot}"/host/{bin,share}

## Read-only host trees; the directories the suite writes to are tmpfs
## directories holding symlinks to the host files.
mount --bind --read-only /usr/bin "${newroot}/host/bin"
mount --bind --read-only /usr/share "${newroot}/host/share"
for dir in sbin lib lib64; do
  mount --bind --read-only "/usr/${dir}" "${newroot}/usr/${dir}"
done
for dir in bin sbin lib lib64; do
  ln -s "usr/${dir}" "${newroot}/${dir}"
done
for entry in /usr/bin/*; do
  ln -s "/host/bin/${entry##*/}" "${newroot}/usr/bin/${entry##*/}"
done
for entry in /usr/share/*; do
  ln -s "/host/share/${entry##*/}" "${newroot}/usr/share/${entry##*/}"
done
## safe-rm is not installed here; the chroot is throwaway, so plain rm is safe.
rm -f -- "${newroot}/usr/bin/safe-rm"
printf '#!/bin/sh\nexec /host/bin/rm "$@"\n' > "${newroot}/usr/bin/safe-rm"
chmod +x "${newroot}/usr/bin/safe-rm"

cp -a /etc/. "${newroot}/etc/"
printf 'root:x:0:0:root:/root:/bin/bash\n' > "${newroot}/etc/passwd"
printf 'root:x:0:\n' > "${newroot}/etc/group"
printf 'root:*:19000:0:99999:7:::\n' > "${newroot}/etc/shadow"
printf 'root:*::\n' > "${newroot}/etc/gshadow"
mkdir -p "${newroot}/usr/libexec/helper-scripts"
cp -a -- "${helper}/usr/libexec/helper-scripts/." "${newroot}/usr/libexec/helper-scripts/"
cp -a -- "${src}/." "${newroot}/src/"
mount -t proc proc "${newroot}/proc"
mount --rbind /dev "${newroot}/dev"
mount --bind "${outdir}" "${newroot}/out"

chroot "${newroot}" /bin/bash -s <<'CHROOT'
set -o errexit -o nounset -o pipefail
## Same user ids as the CI runner, so the generated scripts are comparable
## with the committed test-output/new files.
uid=103
for account in clearnet tunnel notunnel systemcheck sdwdate updatesproxycheck; do
  useradd --system --no-create-home --uid "${uid}" --shell /bin/false -- "${account}"
  uid=$((uid + 1))
done
cd /src
CI=true ./tests/test_firewall_dry_run.sh /out
CHROOT
