#!/bin/bash
# Variants D/E: an extra jcat item that points (by Id or Id+AliasIds) at a
# genuine LVFS-signed file elsewhere on disk, so jcat-tool prints a real
# "PASSED pkcs7: ... LVFS CA" line although the forged file has no signature.
set -u
W=/srv/qubes-lab/runs/EXP-U3/work/jcat-upstream-main
B=/srv/qubes-lab/runs/EXP-U3/build-libjcat-unpatched/libjcat
export PATH="$B:$PATH" LD_LIBRARY_PATH="$B" ASAN_OPTIONS=detect_leaks=0
cd $W; rm -rf D E genuine; mkdir -p D E genuine
cp /srv/qubes-lab/runs/EXP-U3/lvfs-check/firmware.xml.zst genuine/   # stands in for dom0's previously refreshed LVFS metadata
head -c 120 /srv/qubes-lab/runs/EXP-U3/lvfs-check/firmware.xml.zst.jcat.3.p7b | head -2
for v in D E; do cp B/firmware.xml.zst $v/; done
python3 - <<'PY'
import gzip, json, hashlib, base64
W="/srv/qubes-lab/runs/EXP-U3/work/jcat-upstream-main"
forged=open(W+"/B/firmware.xml.zst","rb").read()
p7b=open("/srv/qubes-lab/runs/EXP-U3/lvfs-check/firmware.xml.zst.jcat.3.p7b","rb").read()  # classic LVFS CA signature of the genuine file
sha={"Kind":1,"Flags":1,"Timestamp":1765555200,"Data":hashlib.sha256(forged).hexdigest()}
sig={"Kind":3,"Flags":1,"Timestamp":1765555200,"Data":p7b.decode()}
def w(path, items):
    with gzip.open(path,"wt") as f: json.dump({"JcatVersionMajor":0,"JcatVersionMinor":1,"Items":items},f)
# D: forged item (sha256 only) + extra item whose Id traverses to the genuine file
w(W+"/D/firmware.xml.zst.jcat",[{"Id":"firmware.xml.zst","Blobs":[sha]},{"Id":"../genuine/firmware.xml.zst","Blobs":[sig]}])
# E: single item, Id points at the genuine file, AliasIds names the forged file
w(W+"/E/firmware.xml.zst.jcat",[{"Id":"../genuine/firmware.xml.zst","AliasIds":["firmware.xml.zst"],"Blobs":[sig]}])
PY
run() {
  python3 - "$1" "$2" "$3" <<'PY'
import sys, types
sys.path.insert(0, "/srv/qubes-lab/runs/EXP-U3/work/jcat-upstream-main")
stub = types.ModuleType("qubes_fwupd_common"); stub.create_dirs = lambda *a: None
sys.modules["qubes_fwupd_common"] = stub
import fwupd_receive_updates as m
m.FWUPD_PKI = "/srv/qubes-lab/runs/EXP-U3/work/jcat-upstream-main/pki"
r = m.FwupdReceiveUpdates(); r.clean_cache = lambda: None
try:
    r._jcat_verification(sys.argv[2], sys.argv[1], ignore_postquantum=(sys.argv[3]=="1"))
    print("RESULT: ACCEPTED")
except Exception as e:
    print("RESULT: REJECTED", e)
PY
}
for v in D E; do for pq in 0 1; do
  echo "== [$v] ignore_postquantum=$pq"; run $W/$v $W/$v/firmware.xml.zst.jcat $pq 2>&1 | grep -v "^$"
done; done
