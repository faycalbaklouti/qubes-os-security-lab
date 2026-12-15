#!/bin/bash
set -euo pipefail
WORK=/srv/qubes-lab/runs/completion-20261212/EXP-U17-rev/work
OUT=$WORK/rpms
rm -rf "$WORK/salt-r43" "$OUT"
mkdir -p "$OUT"

git clone --no-hardlinks /srv/qubes-lab/repos/qubes-mgmt-salt "$WORK/salt-r43"
git -C "$WORK/salt-r43" fetch /srv/qubes-lab/repos/qubes-mgmt-salt refs/remotes/origin/release4.3:refs/remotes/upstream/release4.3
git -C "$WORK/salt-r43" checkout -B r43-u17rev refs/remotes/upstream/release4.3

python3 - <<'PY'
import pathlib

p = pathlib.Path("/srv/qubes-lab/runs/completion-20261212/EXP-U17-rev/work/salt-r43/qubessalt/__init__.py")
src = p.read_text(encoding="utf-8")

old_imp = "import os\nimport shlex\n"
new_imp = "import os\nimport secrets\nimport shlex\n"
assert src.count(old_imp) == 1
src = src.replace(old_imp, new_imp, 1)

old_alloc = """        name = 'disp-mgmt-{}'.format(self.vm.name)
        # name is limited to 31 chars
        if len(name) > 31:
            name = name[:31]
        try:
            dispvm = self.app.domains[name]
        except KeyError:
            dispvm = self.app.add_new_vm('DispVM',
                template=appvmtpl,
                label=appvmtpl.label,
                name=name)
            dispvm.features['internal'] = True
            dispvm.features['gui'] = False
            dispvm.netvm = None
            dispvm.auto_cleanup = True
        qrexec_policy(dispvm.name, self.vm.name, True)
        return_data = "NO RESULT"
        try:"""

new_alloc = """        # name is limited to 31 chars; always allocate a fresh DispVM so a
        # pre-existing domain or a concurrent run sharing a prefix is never
        # reused
        prefix = 'disp-mgmt-{}'.format(self.vm.name)[:22].rstrip('-')
        return_data = "NO RESULT"
        for _ in range(10):
            name = '{}-{}'.format(prefix, secrets.token_hex(4))
            try:
                dispvm = self.app.add_new_vm('DispVM',
                    template=appvmtpl,
                    label=appvmtpl.label,
                    name=name)
                break
            except qubesadmin.exc.QubesDaemonCommunicationError:
                raise
            except qubesadmin.exc.QubesException:
                self.app.domains.clear_cache()
                if name in self.app.domains:
                    continue
                raise
        else:
            raise qubesadmin.exc.QubesException(
                'Failed to allocate unique management DispVM name for {}'
                .format(self.vm.name))
        try:
            dispvm.features['internal'] = True
            dispvm.features['gui'] = False
            dispvm.netvm = None
            dispvm.auto_cleanup = True
            qrexec_policy(dispvm.name, self.vm.name, True)"""

assert src.count(old_alloc) == 1, "r43 alloc block mismatch"
src = src.replace(old_alloc, new_alloc, 1)

old_clean = """            try:
                dispvm.kill()
            except (qubesadmin.exc.QubesVMNotStartedError,
                    qubesadmin.exc.QubesDaemonNoResponseError):
                pass"""

new_clean = """            try:
                dispvm.kill()
            except qubesadmin.exc.QubesVMNotStartedError:
                try:
                    del self.app.domains[dispvm.name]
                except KeyError:
                    pass
            except (qubesadmin.exc.QubesVMNotFoundError,
                    qubesadmin.exc.QubesDaemonNoResponseError):
                pass"""

assert src.count(old_clean) == 1, "r43 clean block mismatch"
src = src.replace(old_clean, new_clean, 1)
p.write_text(src, encoding="utf-8")
PY

VER=$(cat "$WORK/salt-r43/version")
SPEC="$WORK/salt-r43/rpm_spec/qubes-mgmt-salt.spec"
sed -e "s/@VERSION@/$VER/g" -e "s/@REL@/2.u17rev/g" "$WORK/salt-r43/rpm_spec/qubes-mgmt-salt.spec.in" > "$SPEC"
mkdir -p "$WORK/rpmbuild"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}
tar -C "$WORK" --transform "s,^salt-r43,qubes-mgmt-salt-$VER," -czf "$WORK/rpmbuild/SOURCES/qubes-mgmt-salt-$VER.tar.gz" salt-r43
cp "$SPEC" "$WORK/rpmbuild/SPECS/qubes-mgmt-salt.spec"

podman run --rm -v "$WORK/rpmbuild":/rpmbuild:Z localhost/l1-f41-build:latest \
  rpmbuild --define "_topdir /rpmbuild" -bb /rpmbuild/SPECS/qubes-mgmt-salt.spec

cp "$WORK/rpmbuild/RPMS/noarch/"*.rpm "$OUT/"
ls -la "$OUT/"
