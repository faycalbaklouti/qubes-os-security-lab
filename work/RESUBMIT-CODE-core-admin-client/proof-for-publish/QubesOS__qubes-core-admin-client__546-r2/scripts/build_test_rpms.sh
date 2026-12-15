#!/bin/bash
# Build the test template packages for the QubesOS/qubes-core-admin-client#546
# live run. The three link packages point at scratch files under /home/user/t546
# in dom0; the two normal packages are laid out like qubes-builderv2's
# template.spec (split root.img tar, or a plain root.img) with template.conf
# and the app menu lists.
set -euo pipefail
W=/srv/lanes/RESUBMIT-CODE-core-admin-client/work/e2e
D=/home/user/t546
cd "$W"
rm -rf rpmbuild src specs rpms
mkdir -p rpmbuild src/split src/flat specs rpms
echo "### built on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ); $(rpm --version); $(tar --version | head -1)"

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

{ head_spec t546-link-part00 "root.img.part.00 is a symlink to a dom0 file"; cat <<EOF
%install
mkdir -p \$RPM_BUILD_ROOT/%{dest_dir}
ln -s $D/canary-a \$RPM_BUILD_ROOT/%{dest_dir}/root.img.part.00
%files
%{dest_dir}
EOF
} > specs/link-part00.spec

{ head_spec t546-link-rootimg "root.img is a symlink to a dom0 file"; cat <<EOF
%install
mkdir -p \$RPM_BUILD_ROOT/%{dest_dir}
ln -s $D/canary-b \$RPM_BUILD_ROOT/%{dest_dir}/root.img
%files
%{dest_dir}
EOF
} > specs/link-rootimg.spec

{ head_spec t546-hidden-dir "template directory with mode 0300 holding a root.img.part.00 symlink"; cat <<EOF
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
    tag = f'T546-NORMAL-ROOT-IMG offset {off}\n'.encode()
    data[off:off + len(tag)] = tag
for d in ('src/split', 'src/flat'):
    open(f'{d}/root.img', 'wb').write(data)
print('root.img sha256', hashlib.sha256(data).hexdigest())
PY
for d in src/split src/flat; do
    printf 'xterm.desktop\n' > $d/whitelisted-appmenus.list
    printf 'xterm.desktop\n' > $d/vm-whitelisted-appmenus.list
    printf 'xterm.desktop\n' > $d/netvm-whitelisted-appmenus.list
    printf 'virt_mode=pvh\n' > $d/template.conf
done
(cd src/split && tar cSf root.img.tar root.img && split -d -b 1M root.img.tar root.img.part. && rm root.img root.img.tar && echo "split parts: $(ls root.img.part.* | wc -l)")

for kind in split flat; do
    if [ $kind = split ]; then files='root.img.part.*'; else files='root.img'; fi
    { head_spec t546-normal-$kind "normal template package ($kind root.img)"; cat <<EOF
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
