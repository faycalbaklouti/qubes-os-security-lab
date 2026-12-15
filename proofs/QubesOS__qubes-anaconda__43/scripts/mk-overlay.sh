#!/bin/bash
# usage: mk-overlay.sh <dir with a built anaconda-dracut RPM> <out.cpio.xz>
# Takes the two hook scripts from the package and packs them at the paths dracut installs them to
# (inst_hook pre-trigger 50 and 55 in the package's module-setup.sh), for appending to an initrd.
set -euo pipefail
rpm=$(ls "$1"/anaconda-dracut-*.x86_64.rpm | grep -v debuginfo); out=$(realpath "$2")
t=$(mktemp -d)
(cd "$t" && rpm2cpio "$rpm" | cpio -idm --quiet './usr/lib/dracut/modules.d/80anaconda/kickstart-genrules.sh' './usr/lib/dracut/modules.d/80anaconda/driver-updates-genrules.sh')
mkdir -p "$t/o/var/lib/dracut/hooks/pre-trigger"
install -m 0755 "$t/usr/lib/dracut/modules.d/80anaconda/kickstart-genrules.sh" "$t/o/var/lib/dracut/hooks/pre-trigger/50-kickstart-genrules.sh"
install -m 0755 "$t/usr/lib/dracut/modules.d/80anaconda/driver-updates-genrules.sh" "$t/o/var/lib/dracut/hooks/pre-trigger/55-driver-updates-genrules.sh"
(cd "$t/o" && printf '%s\n' var/lib/dracut/hooks/pre-trigger/50-kickstart-genrules.sh var/lib/dracut/hooks/pre-trigger/55-driver-updates-genrules.sh | cpio -o -H newc -R 0:0 --quiet | xz --check=crc32 -9 > "$out")
echo "$(basename "$rpm") sha256 $(sha256sum "$rpm" | cut -c1-64)"
(cd "$t/o" && sha256sum var/lib/dracut/hooks/pre-trigger/*)
rm -rf "$t"
