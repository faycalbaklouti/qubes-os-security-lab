#!/bin/bash
REPOS=/srv/qubes-lab/repos
echo "host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"

sec() { echo; echo "################ $*"; }
show() {
  local repo=$1 sha=$2 path=$3 first=$4 last=$5
  ( cd "$REPOS/$repo" && git show "$sha:$path" 2>&1 | awk -v a="$first" -v b="$last" 'NR>=a && NR<=b {printf "%5d  %s\n", NR, $0}' )
}
head_of() { ( cd "$REPOS/$1" && echo "$1 origin HEAD: $(git rev-parse origin/HEAD 2>/dev/null || git rev-parse origin/main) fetched: $(stat -c %y .git/FETCH_HEAD 2>/dev/null | cut -c1-16)" ); }

sec "11399 qubes-core-qrexec"
head_of qubes-core-qrexec
( cd $REPOS/qubes-core-qrexec && git rev-parse af105736920a03d5ad1baa4c0406c67578404d20^{commit} && git tag --contains af105736920a03d5ad1baa4c0406c67578404d20 | head -5; git tag -l 'v4.3.1[4-9]*' | tr '\n' ' '; echo )
show qubes-core-qrexec af105736920a03d5ad1baa4c0406c67578404d20 daemon/qrexec-daemon.c 806 856
echo "--- same function at v4.3.15:"
( cd $REPOS/qubes-core-qrexec && git show v4.3.15:daemon/qrexec-daemon.c | grep -n -E 'reap_children|WIFEXITED|MSG_SERVICE_REFUSED|killed by signal' | head -20 )
echo "--- diff of the file v4.3.15..af105736 (stat):"
( cd $REPOS/qubes-core-qrexec && git diff --stat v4.3.15 af105736920a03d5ad1baa4c0406c67578404d20 -- daemon/qrexec-daemon.c )

sec "11400 qubes-core-admin"
head_of qubes-core-admin
( cd $REPOS/qubes-core-admin && git rev-parse 0843cf914472b296d2d32dc2f5bc734a074ae005^{commit} && git log -1 --format='%H %an %ad %s' --date=short 0843cf914472b296d2d32dc2f5bc734a074ae005 && git log --merges --oneline --ancestry-path 0843cf914472b296d2d32dc2f5bc734a074ae005..origin/HEAD 2>/dev/null | tail -2 )
echo "--- what 0843cf91 changed for the two setters:"
( cd $REPOS/qubes-core-admin && git show 0843cf914472b296d2d32dc2f5bc734a074ae005 -- qubes/api/admin.py | grep -n -E '^[-+ ].*(firewall\.Set|notes\.Set|wants_payload)' | head -40 )
echo "--- on origin HEAD:"
( cd $REPOS/qubes-core-admin && git show origin/HEAD:qubes/api/admin.py | grep -n -B1 -A6 -E '"admin\.vm\.(firewall|notes)\.Set"' | head -40 )
echo "--- docstring of qubes.api.method on origin HEAD:"
( cd $REPOS/qubes-core-admin && git show origin/HEAD:qubes/api/__init__.py | grep -n -i -B3 -A3 'barf' | head -30 )
echo "--- on release4.3 / v4.3.53:"
( cd $REPOS/qubes-core-admin && git show v4.3.53:qubes/api/admin.py | grep -n -A6 -E '"admin\.vm\.(firewall|notes)\.Set"' | head -30 )

sec "11401 / 11402 qubes-core-admin-client"
head_of qubes-core-admin-client
( cd $REPOS/qubes-core-admin-client && git rev-parse 9bd168a0688eb48ff711a45994b393adcb1d9945^{commit} && git tag -l 'v4.3.3[4-9]*' | tr '\n' ' '; echo )
show qubes-core-admin-client 9bd168a0688eb48ff711a45994b393adcb1d9945 qubesadmin/backup/restore.py 300 322
show qubes-core-admin-client 9bd168a0688eb48ff711a45994b393adcb1d9945 qubesadmin/backup/restore.py 490 520
echo "--- v4.3.36 same spots:"
( cd $REPOS/qubes-core-admin-client && git show v4.3.36:qubesadmin/backup/restore.py | grep -n -E "'dec', *'-f'|\"dec\", *\"-f\"|unable to extract files|def cleanup_tar2|def launch_scrypt" | head )
echo "--- diff restore.py v4.3.36..9bd168a0 (stat):"
( cd $REPOS/qubes-core-admin-client && git diff --stat v4.3.36 9bd168a0688eb48ff711a45994b393adcb1d9945 -- qubesadmin/backup/restore.py )
echo "--- commit that added -f:"
( cd $REPOS/qubes-core-admin-client && git log -1 --format='%H%n%an %ad%n%B' --date=short 89ee493 )
echo "--- how the restore reacts to the worker exit code:"
( cd $REPOS/qubes-core-admin-client && git show 9bd168a0688eb48ff711a45994b393adcb1d9945:qubesadmin/backup/restore.py | grep -n -E 'exitcode|unable to extract|Error extracting data' | head -20 )

sec "11403 qubes-vmm-xen-stubdom-linux"
head_of qubes-vmm-xen-stubdom-linux
( cd $REPOS/qubes-vmm-xen-stubdom-linux && git rev-parse 33cfacfd50a1b22b1b72a77acc82c3218b1ee1b8^{commit} && git tag -l 'v4.3.*' | tr '\n' ' '; echo )
show qubes-vmm-xen-stubdom-linux 33cfacfd50a1b22b1b72a77acc82c3218b1ee1b8 qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch 1 80
echo "--- same line at v4.3.4:"
( cd $REPOS/qubes-vmm-xen-stubdom-linux && git show v4.3.4:qemu/patches/0005-hw-xen-xen_pt-Save-back-data-only-for-declared-regis.patch | grep -n 'emul_mask |=' )
echo "--- the earlier shift fix:"
( cd $REPOS/qubes-vmm-xen-stubdom-linux && git log -1 --format='%H%n%an %ad%n%B' --date=short f498195 | head -20 )

sec "11404 qubes-anaconda / qubes-release"
head_of qubes-anaconda
( cd $REPOS/qubes-anaconda && git rev-parse 388f85b243a922c3f3efd08f9a3c0d64f351eedd^{commit} )
show qubes-anaconda 388f85b243a922c3f3efd08f9a3c0d64f351eedd 50-qubes.ks 1 12
ls $REPOS | grep -i -E 'release' | tr '\n' ' '; echo
for r in qubes-qubes-release qubes-release; do [ -d $REPOS/$r ] && ( cd $REPOS/$r && echo "$r:" && git log -1 --format='%h %ad %s' --date=short b2387d6 2>&1 | head -2 && git log -1 --format='%h %ad %s' --date=short eb9fde6 2>&1 | head -2 && git show origin/HEAD --stat --format='%h %s' | head -3 && git ls-tree -r --name-only origin/HEAD | grep -i -E 'RPM-GPG-KEY' ); done

sec "11405 qubes-core-agent-windows"
head_of qubes-core-agent-windows
( cd $REPOS/qubes-core-agent-windows && git rev-parse 02d51a15f681ffc9207e2c02d823126c672c105d^{commit} )
show qubes-core-agent-windows 02d51a15f681ffc9207e2c02d823126c672c105d src/qubes-rpc-services/file-sender/file-sender.c 184 194
show qubes-core-agent-windows 02d51a15f681ffc9207e2c02d823126c672c105d src/qubes-rpc-services/file-sender/file-sender.c 218 300

sec "11406 qubes-anaconda dracut hooks"
( cd $REPOS/qubes-anaconda && git ls-tree -r --name-only origin/HEAD | grep -E 'genrules|OEMDRV|oemdrv' ; git grep -n 'OEMDRV' origin/HEAD -- . | head -20 )
