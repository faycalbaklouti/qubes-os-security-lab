#!/bin/bash
# Standalone Ndpv6.handle reproducer against mirage-tcpip main (ndpv6.ml, ipv6_wire.ml, checksum code linked as-is).
set -u
L=/srv/qubes-lab/runs/completion-20261212/EXP-U8-sub
W=$L/work/f02
rm -rf $W; mkdir -p $W
cp -a /srv/qubes-lab/runs/EXP-U8/src/mirage-tcpip $W/mirage-tcpip
H=$W/harness; mkdir $H
echo '(lang dune 3.0)' > $H/dune-project
for f in src/tcpip_checksum/checksum_stubs.c src/tcpip_checksum/tcpip_checksum.ml src/ipv6/ipv6_wire.ml src/ipv6/ndpv6.ml; do ln -s $W/mirage-tcpip/$f $H/$(basename $f); done
# small stand-ins for libraries ndpv6.ml pulls in (taken from the original harness)
python3 - "$H" <<'PY'
import re, sys, pathlib
src = pathlib.Path('/srv/qubes-lab/runs/EXP-U8/scripts/run_f02.py').read_text()
h = pathlib.Path(sys.argv[1])
for name in ('randomconv.ml', 'mirage_crypto_rng.ml', 'macaddr_cstruct.ml'):
    m = re.search(r'\(h / "%s"\)\.write_text\("""(.*?)"""\)' % re.escape(name), src, re.S)
    (h / name).write_text(m.group(1))
t = re.search(r'\(h / "test_f02.ml"\)\.write_text\("""(.*?)"""\)', src, re.S).group(1)
# drop the ARP part, which is unrelated to ndpv6
t = re.sub(r'\n  let arp_t, _ = Arp_v400.*?\(lines - 1\);\n', '\n', t, flags=re.S)
assert 'Arp' not in t
(h / 'test_ndpv6.ml').write_text(t)
(h / 'dune').write_text('(executable\n (name test_ndpv6)\n (modules test_ndpv6 ndpv6 ipv6_wire tcpip_checksum randomconv mirage_crypto_rng macaddr_cstruct)\n (libraries cstruct ipaddr ipaddr-cstruct macaddr logs fmt duration)\n (foreign_stubs (language c) (names checksum_stubs)))\n')
PY
{
echo "# host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"
echo "# ocaml: $(ocaml -version) dune: $(dune --version)"
echo "# mirage-tcpip: $(git -C $W/mirage-tcpip log -1 --format='%H %s')"
echo
echo '## A. mirage-tcpip main, unmodified ndpv6.ml'
echo '$ dune exec ./test_ndpv6.exe'
(cd $H && dune exec ./test_ndpv6.exe 2>&1; echo "EXIT_CODE=$?")
echo
echo '## B. with the bounds checks from ndpv6-bounds.patch'
(cd $W/mirage-tcpip && patch -p1 < $L/EXP-U8-02-mirage-tcpip-ndpv6.patch)
echo '$ dune exec ./test_ndpv6.exe'
(cd $H && dune exec ./test_ndpv6.exe 2>&1; echo "EXIT_CODE=$?")
} > $L/ndpv6-rerun.log 2>&1
cp $H/test_ndpv6.ml $H/dune $L/
echo DONE
