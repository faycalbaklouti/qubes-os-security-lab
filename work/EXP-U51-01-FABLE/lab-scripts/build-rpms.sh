#!/bin/bash
# Build test RPMs of qubes-mgmt-salt-dom0-virtual-machines from git commits.
# The source steps are those of qubes-builderv2 for a Salt formula
# (qubesbuilder/plugins/source_rpm: Makefile.install copied in, Makefile.vars
# generated from FORMULA by yaml-dumper); rpmbuild runs in a Fedora 41 container.
# Usage: build-rpms.sh REPO BUILDER_SALT_PLUGIN_DIR OUTDIR IMAGE NAME=COMMIT...
set -eu
REPO=$1; PLUGIN=$2; OUT=$3; IMAGE=$4; shift 4
PKG=qubes-mgmt-salt-dom0-virtual-machines
mkdir -p "$OUT"
for arm in "$@"; do
  NAME=${arm%%=*}
  SHA=$(git -C "$REPO" rev-parse "${arm#*=}^{commit}")
  VER=$(git -C "$REPO" show "$SHA:version")
  TOP=$(mktemp -d)
  SRC=$TOP/src/$PKG-$VER
  mkdir -p "$TOP"/{BUILD,RPMS,SOURCES,SPECS,SRPMS} "$SRC"
  git -C "$REPO" archive "$SHA" | tar -x -C "$SRC"
  [ -e "$SRC/Makefile.install" ] || cp "$PLUGIN/Makefile.install" "$SRC/"
  VERBOSE=0 python3 "$PLUGIN/yaml-dumper" --env VERBOSE --outfile "$SRC/Makefile.vars" -- "$PLUGIN/FORMULA-DEFAULTS" "$SRC/FORMULA"
  tar -C "$TOP/src" -czf "$TOP/SOURCES/$PKG-$VER.tar.gz" "$PKG-$VER"
  sed -e "s/@VERSION@/$VER/" \
      -e "s/^Release:.*/Release:   1.$NAME%{?dist}/" \
      -e "s/@CHANGELOG@/* Mon Dec 14 2026 faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> - $VER-1.$NAME\n- test build of commit ${SHA:0:12}/" \
      "$SRC/rpm_spec/$PKG-dom0.spec.in" > "$TOP/SPECS/$PKG.spec"
  podman run --rm -v "$TOP:/rpmbuild:Z" "$IMAGE" rpmbuild --nodeps --define "_topdir /rpmbuild" -bb "/rpmbuild/SPECS/$PKG.spec" > "$OUT/build-$NAME.log" 2>&1 \
    || { echo "BUILD FAILED: $NAME"; tail -n 30 "$OUT/build-$NAME.log"; exit 1; }
  RPM=$(ls "$TOP"/RPMS/noarch/$PKG-*.rpm)
  cp "$RPM" "$OUT/"
  echo "== $NAME: commit $SHA, tree $(git -C "$REPO" rev-parse "$SHA^{tree}")"
  echo "   $(basename "$RPM")  sha256 $(sha256sum "$RPM" | cut -d' ' -f1)"
  echo "   qvm/template-gui.jinja in the RPM:    $(rpm2cpio "$RPM" | cpio -i --to-stdout --quiet '*qvm/template-gui.jinja' 2>/dev/null | sha256sum | cut -d' ' -f1)"
  echo "   qvm/template-gui.jinja in the commit: $(git -C "$REPO" show "$SHA:qvm/template-gui.jinja" | sha256sum | cut -d' ' -f1)"
  rm -rf "$TOP"
done
