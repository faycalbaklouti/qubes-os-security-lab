#!/bin/bash
# Round-2: real qfsd tests. Runs inside the Fedora 41 container (qubes-shared-folders is packaged as an RPM for Fedora templates).
set -u
T=/v/clones/Rudd-O__qubes-shared-folders
install -m 755 /v/bin/qfsd /usr/bin/qfsd
echo "qfsd under test: sha256 $(sha256sum /usr/bin/qfsd | cut -c1-16)...  (built from the tree's src/main.rs + Cargo.toml against p9 0.3.3 = crates.io p9 0.3.2 + the 4 patches of Rudd-O/p9-fedora-packaging)"
/usr/bin/qfsd 2>&1 | head -1
mkdir -p /tmp/bin /etc/qubes/policy.d /etc/qubes/shared-folders
printf '#!/bin/sh\nprintf "client\\nserver\\nother\\nweb.app\\n"\n' > /tmp/bin/qvm-ls
cat > /tmp/bin/qrexec-client-vm <<'EOF'
#!/bin/bash
# stand-in for the qrexec hop server-qube -> dom0: runs the REAL dom0 service of tree $DK
while [ $# -gt 0 ]; do case "$1" in --) shift; break;; -*) exit 2;; *) break;; esac; done
[ "$1" = dom0 ] || exit 126
arg=${2#*+}
exec env QREXEC_REQUESTED_TARGET_TYPE=name QREXEC_REQUESTED_TARGET=dom0 QREXEC_REMOTE_DOMAIN=${CALLER:-server} QREXEC_SERVICE_ARGUMENT="$arg" PYTHONPATH=/v/clones/Rudd-O__qubes-shared-folders.$DK/py PYTHONDONTWRITEBYTECODE=1 python3 /v/clones/Rudd-O__qubes-shared-folders.$DK/etc/qubes-rpc/ruddo.QueryFolderAuthorization 2>/dev/null
EOF
chmod 755 /tmp/bin/*; export PATH=/tmp/bin:$PATH PYTHONDONTWRITEBYTECODE=1
id user >/dev/null || useradd -m user
for K in ${KINDS:-pre fix}; do
  timeout ${PER_KIND_TIMEOUT:-900} python3 /v/tests/shared-folders/qfsd_real.py $K ${WHAT:-smoke symlink swap race nested} || echo "   [$K] DRIVER FAILED rc=$?"
done
