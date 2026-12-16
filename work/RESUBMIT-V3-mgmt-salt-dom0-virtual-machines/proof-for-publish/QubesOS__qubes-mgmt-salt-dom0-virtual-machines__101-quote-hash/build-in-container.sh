#!/bin/sh
# Build the host RPM of qubes-mgmt-salt-dom0-virtual-machines the way qubes-builderv2's
# source_rpm plugin prepares a salt component (yaml-dumper -> Makefile.vars, Makefile.install,
# generate-spec), then rpmbuild. Runs inside fedora:41. Args: <git rev> <dist tag>
set -e
rev="$1"; tag="$2"
dnf -q -y install rpm-build make python3-pyyaml git-core >/dev/null
git config --global --add safe.directory /src
work=/tmp/b-$tag; rm -rf "$work"; mkdir -p "$work"
git -C /src archive --format=tar --prefix=src/ "$rev" | tar -C "$work" -xf -
s="$work/src"
cp /plug/source/salt/Makefile.install "$s/"
python3 /plug/source/salt/yaml-dumper --outfile "$s/Makefile.vars" -- /plug/source/salt/FORMULA-DEFAULTS "$s/FORMULA"
spec=rpm_spec/qubes-mgmt-salt-dom0-virtual-machines-dom0.spec
sh /plug/source_rpm/scripts/generate-spec "$s" "$s/$spec.in" "$s/$spec"
ver=$(cat "$s/version")
name=qubes-mgmt-salt-dom0-virtual-machines
mv "$s" "$work/$name-$ver"
tar -C "$work" -czf "$work/$name-$ver.tar.gz" "$name-$ver"
rpmbuild -bb --define "_topdir $work/rpm" --define "_sourcedir $work" --define "dist .$tag.fc41" \
    "$work/$name-$ver/$spec" 2>&1 | grep -E "^(Wrote|error|Processing files)" || true
cp "$work"/rpm/RPMS/noarch/*.rpm /out/
echo "built $rev as $tag: $(git -C /src rev-parse "$rev")"
