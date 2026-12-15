#!/bin/bash
# Defensive check: does upstream fwupd main contrib/qubes _jcat_verification()
# accept a .jcat that carries only a SHA-256 checksum (no PKCS#7 signature)?
set -u
W=/srv/qubes-lab/runs/EXP-U3/work/jcat-upstream-main
B=/srv/qubes-lab/runs/EXP-U3/build-libjcat-unpatched/libjcat
export PATH="$B:$PATH" LD_LIBRARY_PATH="$B" ASAN_OPTIONS=detect_leaks=0
PKI=$W/pki; mkdir -p $PKI
cp /srv/qubes-lab/runs/EXP-U3/src/fwupd/unpacked/fwupd-2.0.16/data/pki/LVFS-CA.pem $PKI/
cd $W
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "jcat-tool: $(command -v jcat-tool) $(jcat-tool --version 2>&1 | head -1)"
run() { # dir jcat
  python3 - "$1" "$2" "$PKI" <<'PY'
import sys, types, os
sys.path.insert(0, "/srv/qubes-lab/runs/EXP-U3/work/jcat-upstream-main")
stub = types.ModuleType("qubes_fwupd_common"); stub.create_dirs = lambda *a: None
sys.modules["qubes_fwupd_common"] = stub
import fwupd_receive_updates as m
m.FWUPD_PKI = sys.argv[3]
r = m.FwupdReceiveUpdates(); r.clean_cache = lambda: None
try:
    r._jcat_verification(sys.argv[2], sys.argv[1])
    print("RESULT: ACCEPTED")
except Exception as e:
    print("RESULT: REJECTED", e)
PY
}
rm -rf A B C; mkdir A B C
echo "== [A] control: genuine LVFS firmware.xml.zst + genuine .jcat"
cp /srv/qubes-lab/runs/EXP-U3/lvfs-check/firmware.xml.zst{,.jcat} A/
run $W/A $W/A/firmware.xml.zst.jcat 2>&1 | tail -12
echo "== [B] forged metadata + .jcat holding only a sha256 of the forged bytes"
printf '<?xml version="1.0"?><components origin="lvfs"><component type="firmware"><id>forged</id></component></components>' | zstd -q -o B/firmware.xml.zst
( cd B && sha256sum firmware.xml.zst | cut -d" " -f1 | tr -d "\n" > firmware.xml.zst.sha256 && jcat-tool import firmware.xml.zst.jcat firmware.xml.zst firmware.xml.zst.sha256 >/dev/null && jcat-tool info firmware.xml.zst.jcat )
run $W/B $W/B/firmware.xml.zst.jcat 2>&1 | tail -6
echo "== [C] forged metadata + genuine .jcat (signature mismatch)"
cp B/firmware.xml.zst C/; cp A/firmware.xml.zst.jcat C/
run $W/C $W/C/firmware.xml.zst.jcat 2>&1 | tail -6
