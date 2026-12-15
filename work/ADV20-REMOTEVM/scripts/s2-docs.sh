set -u
cd /srv/qubes-lab/repos
echo "--- repos with RemoteVM docs/code"
grep -rIl -i -e remotevm --include=*.rst --include=*.md --include=*.markdown --include=*.txt . 2>/dev/null | grep -v -e '/.git/' | head -40
echo "--- core-admin remotevm files"
ls qubes-core-admin/qubes/vm/ | head -30
grep -rIl -e RemoteVM qubes-core-admin --include=*.py 2>/dev/null | head -30
echo "--- qubesair / relay packages"
ls -d *air* *relay* *remote* 2>/dev/null | head
grep -rIl -e 'qubesair' . --include=* 2>/dev/null | grep -v '/.git/' | head -30
