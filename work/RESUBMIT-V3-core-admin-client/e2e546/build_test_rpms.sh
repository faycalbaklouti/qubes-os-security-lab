#!/bin/bash
# Builds the template packages for the live run of
# QubesOS/qubes-core-admin-client#546. Three packages hold a symlink that
# points at a scratch canary file under /home/user/rv3c546 in dom0; two are
# normal packages laid out like qubes-builderv2's template.spec (split
# root.img tar parts, or a plain root.img) with template.conf and app lists.
set -euo pipefail
W=$(cd "$(dirname "$0")" && pwd)
D=/home/user/rv3c546
cd "$W"
rm -rf rpmbuild src specs rpms
mkdir -p rpmbuild src/split src/flat specs rpms
echo "### built on $(hostname) $(date -u +%FT%TZ); $(rpmbuild --version); $(tar --version | head -1)"

head_spec() {
    cat <<EOF
Name: qubes-template-$1
Version: 1.0
Release: 1
Summary: $2
License: GPLv2
BuildArch: noarch
%define _binary_payload w9.gzdio
%define _build_id_links none
%define dest_dir /var/lib/qubes/vm-templates/$1
%description
Test template package for QubesOS/qubes-core-admin-client#546.
EOF
}

{ head_spec rv3c546-link-part00 "root.img.part.00 is a symlink to a dom0 file"; cat <<EOF
%install
mkdir -p \$RPM_BUILD_ROOT/%{dest_dir}
ln -s $D/canary-a \$RPM_BUILD_ROOT/%{dest_dir}/root.img.part.00
%files
%{dest_dir}
EOF
} > specs/link-part00.spec

{ head_spec rv3c546-link-rootimg "root.img is a symlink to a dom0 file"; cat <<EOF
%install
mkdir -p \$RPM_BUILD_ROOT/%{dest_dir}
ln -s $D/canary-b \$RPM_BUILD_ROOT/%{dest_dir}/root.img
%files
%{dest_dir}
EOF
} > specs/link-rootimg.spec

{ head_spec rv3c546-hidden-dir "template directory with mode 0300 holding a root.img.part.00 symlink"; cat <<EOF
%install
mkdir -p \$RPM_BUILD_ROOT/%{dest_dir}
ln -s $D/canary-c \$RPM_BUILD_ROOT/%{dest_dir}/root.img.part.00
%files
%attr(0300,-,-) %dir %{dest_dir}
%{dest_dir}/root.img.part.00
EOF
} > specs/hidden-dir.spec

python3 - <<'PY'
import hashlib
data = bytearray(16 * 1024 * 1024)
for off in range(0, len(data), 1024 * 1024):
    tag = f'RV3C546-NORMAL-ROOT-IMG offset {off}\n'.encode()
    data[off:off + len(tag)] = tag
for d in ('src/split', 'src/flat'):
    with open(f'{d}/root.img', 'wb') as f:
        f.write(data)
print('root.img sha256', hashlib.sha256(data).hexdigest())
PY
for d in src/split src/flat; do
    printf 'xterm.desktop\n' > $d/whitelisted-appmenus.list
    printf 'xterm.desktop\n' > $d/vm-whitelisted-appmenus.list
    printf 'xterm.desktop\n' > $d/netvm-whitelisted-appmenus.list
    printf 'virt_mode=pvh\n' > $d/template.conf
done
(cd src/split && tar cSf root.img.tar root.img && split -d -b 1M root.img.tar root.img.part. \
    && rm root.img root.img.tar && echo "split parts: $(ls root.img.part.* | wc -l)")

for kind in split flat; do
    if [ $kind = split ]; then files='root.img.part.*'; else files='root.img'; fi
    { head_spec rv3c546-normal-$kind "normal template package ($kind root.img)"; cat <<EOF
%install
mkdir -p \$RPM_BUILD_ROOT/%{dest_dir}/apps \$RPM_BUILD_ROOT/%{dest_dir}/apps.templates \$RPM_BUILD_ROOT/%{dest_dir}/apps.tempicons
cp $W/src/$kind/$files $W/src/$kind/*.list $W/src/$kind/template.conf \$RPM_BUILD_ROOT/%{dest_dir}/
%files
%{dest_dir}
EOF
    } > specs/normal-$kind.spec
done

for s in specs/*.spec; do
    rpmbuild --define "_topdir $W/rpmbuild" -bb "$s" > "rpmbuild/$(basename "$s" .spec).log" 2>&1 \
        || { cat "rpmbuild/$(basename "$s" .spec).log"; exit 1; }
done
cp rpmbuild/RPMS/noarch/*.rpm rpms/
cd rpms
for f in *.rpm; do echo "## $f"; rpm -qlvp "$f" 2>/dev/null | grep -v -E 'root\.img\.part\.(0[1-9]|1[0-9])$'; done
sha256sum *.rpm
