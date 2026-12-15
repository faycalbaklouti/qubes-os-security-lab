#!/bin/bash
# Independent check of fwupd contrib/qubes metadata verification with real libjcat.
# usage: jcat_e2e.sh <workdir>   (needs: curl python3 jcat-tool openssl rpm2cpio cpio zstd)
set -u
W=$1; rm -rf $W; mkdir -p $W; cd $W
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) os=$(. /etc/os-release; echo $PRETTY_NAME) $(rpm -q libjcat openssl python3 | tr '\n' ' ')"
echo "jcat-tool: $(jcat-tool --version 2>&1 | tr '\n' ' ')"
FW=0d72377836
curl -sSfLo fwupd_receive_updates.py https://raw.githubusercontent.com/fwupd/fwupd/$FW/contrib/qubes/src/fwupd_receive_updates.py
mkdir -p pki; for c in LVFS-CA.pem LVFS-CA-2025PQ.pem; do curl -sSfLo pki/$c https://raw.githubusercontent.com/fwupd/fwupd/$FW/data/pki/$c; done
curl -sSfLO https://yum.qubes-os.org/r4.3/current/dom0/fc41/rpm/fwupd-qubes-dom0-2.0.16-3.fc41.noarch.rpm
mkdir q; (cd q && rpm2cpio ../fwupd-qubes-dom0-2.0.16-3.fc41.noarch.rpm | cpio -idm --quiet); cp q/usr/share/qubes-fwupd/src/fwupd_receive_updates.py r432_fwupd_receive_updates.py
sha256sum fwupd_receive_updates.py r432_fwupd_receive_updates.py pki/*
mkdir genuine; (cd genuine && curl -sSfLO https://cdn.fwupd.org/downloads/firmware.xml.zst && curl -sSfLO https://cdn.fwupd.org/downloads/firmware.xml.zst.jcat)
ls -l genuine
python3 - <<'PY'
import gzip, json, hashlib, os, subprocess, zlib
d=zlib.decompressobj(16+zlib.MAX_WBITS); raw=open("genuine/firmware.xml.zst.jcat","rb").read(); j=json.loads(d.decompress(raw)); print("genuine jcat: gzip member", len(raw)-len(d.unused_data), "bytes, trailing", len(d.unused_data), "bytes")
items=j["Items"]; print("genuine jcat items:", [(i["Id"], [b["Kind"] for b in i["Blobs"]]) for i in items])
# blob kinds: 1 sha256, 3 pkcs7, 7 sha1 ...  keep each pkcs7 blob as a file
n=0
for it in items:
    for b in it["Blobs"]:
        if b["Kind"]==3:
            n+=1; open(f"genuine/sig{n}.p7b","w").write(b["Data"])
forged=b'<?xml version="1.0"?><components origin="lvfs"><component type="firmware"><id>forged.by.updatevm</id></component></components>'
import shutil
for v in "BCDEF": os.makedirs(v, exist_ok=True)
p=subprocess.run(["zstd","-q","-c"],input=forged,capture_output=True); fz=p.stdout
for v in "BCDE": open(f"{v}/firmware.xml.zst","wb").write(fz)
def w(path, items):
    with gzip.open(path,"wt") as f: json.dump({"JcatVersionMajor":0,"JcatVersionMinor":1,"Items":items},f)
sha={"Kind":1,"Flags":1,"Timestamp":1765555200,"Data":hashlib.sha256(fz).hexdigest()}
# pick the classic-CA pkcs7 blob (the one openssl can verify against LVFS-CA.pem)
classic=None
for k in sorted(os.listdir("genuine")):
    if k.endswith(".p7b"):
        r=subprocess.run(["openssl","cms","-verify","-inform","PEM","-in","genuine/"+k,"-content","genuine/firmware.xml.zst","-out","/dev/null","-binary","-CAfile","pki/LVFS-CA.pem","-no-CApath","-no-CAstore","-purpose","codesign"],capture_output=True)
        print(k, "openssl vs LVFS-CA.pem:", (r.stderr.decode().strip().splitlines() or ["?"])[0][:120])
        if r.returncode==0: classic=k
print("classic LVFS-CA pkcs7 blob:", classic)
sig={"Kind":3,"Flags":1,"Timestamp":1765555200,"Data":open("genuine/"+classic).read()}
w("B/firmware.xml.zst.jcat",[{"Id":"firmware.xml.zst","Blobs":[sha]}])
shutil.copy("genuine/firmware.xml.zst.jcat","C/firmware.xml.zst.jcat")
w("D/firmware.xml.zst.jcat",[{"Id":"firmware.xml.zst","Blobs":[sha]},{"Id":"../genuine/firmware.xml.zst","Blobs":[sig]}])
w("E/firmware.xml.zst.jcat",[{"Id":"../genuine/firmware.xml.zst","AliasIds":["firmware.xml.zst"],"Blobs":[sig]}])
shutil.copy("genuine/"+classic,"genuine/firmware.xml.zst.p7b")
open("classic","w").write(classic)
PY
echo
echo "### 1. raw jcat-tool verify (the exact command upstream main runs), exit status"
for v in genuine B C D E; do
  out=$(cd $v && LC_ALL=C jcat-tool verify $W/$v/firmware.xml.zst.jcat --public-keys $W/pki 2>&1); rc=$?
  echo "[$v] exit=$rc :: $(echo "$out" | grep -E 'PASSED|FAILED' | sed 's/^ *//' | tr '\n' ';')"
done
echo
echo "### 2. upstream fwupd main ($FW) contrib/qubes _jcat_verification(), unmodified, ignore_postquantum False/True"
for v in genuine B C D E; do for pq in 0 1; do
python3 - $W $v $pq <<'PY' 2>&1 | grep RESULT | sed "s/^/[$v pq=$pq] /"
import sys, types
W,v,pq=sys.argv[1],sys.argv[2],sys.argv[3]=="1"
sys.path.insert(0,W)
stub=types.ModuleType("qubes_fwupd_common"); stub.create_dirs=lambda *a: None; sys.modules["qubes_fwupd_common"]=stub
import fwupd_receive_updates as m
m.FWUPD_PKI=W+"/pki"
r=m.FwupdReceiveUpdates(); r.clean_cache=lambda: None
try:
    r._jcat_verification(f"{W}/{v}/firmware.xml.zst.jcat", f"{W}/{v}", ignore_postquantum=pq); print("RESULT: ACCEPTED")
except Exception as e: print("RESULT: REJECTED", str(e)[:80])
PY
done; done
echo
echo "### 3. Qubes R4.3.2 shipped check (fwupd-qubes-dom0-2.0.16-3, patch 0011) _p7b_verification() on what an UpdateVM can send in that protocol"
cp genuine/firmware.xml.zst.p7b B/firmware.xml.zst.p7b
openssl req -x509 -newkey rsa:2048 -nodes -keyout F/k.pem -out F/c.pem -subj "/O=Linux Vendor Firmware Project/CN=LVFS CA" -days 30 -addext "extendedKeyUsage=codeSigning" 2>/dev/null
cp B/firmware.xml.zst F/; openssl cms -sign -binary -in F/firmware.xml.zst -signer F/c.pem -inkey F/k.pem -outform PEM -out F/firmware.xml.zst.p7b
for v in "genuine:genuine LVFS file + genuine LVFS p7b" "B:forged file + genuine LVFS p7b" "F:forged file + p7b from a self-made 'LVFS CA'"; do d=${v%%:*}
python3 - $W $d <<'PY' 2>&1 | grep RESULT | sed "s/^/[${v#*:}] /"
import sys, types, importlib.util
W,d=sys.argv[1],sys.argv[2]
stub=types.ModuleType("qubes_fwupd_common"); stub.create_dirs=lambda *a: None; sys.modules["qubes_fwupd_common"]=stub
spec=importlib.util.spec_from_file_location("r432", W+"/r432_fwupd_receive_updates.py"); m=importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
m.FWUPD_PKI_P7B=W+"/pki/LVFS-CA.pem"
r=m.FwupdReceiveUpdates(); r.clean_cache=lambda: None
try:
    r._p7b_verification(f"{W}/{d}/firmware.xml.zst.p7b", f"{W}/{d}/firmware.xml.zst"); print("RESULT: ACCEPTED")
except Exception as e: print("RESULT: REJECTED", str(e)[:100].replace("\n"," "))
PY
done
