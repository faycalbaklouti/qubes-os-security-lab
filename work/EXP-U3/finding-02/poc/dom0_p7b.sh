set -u
d=/tmp/expu3-p7b; rm -rf $d; mkdir -p $d/genuine $d/forged; cd $d
tar -xf - -C $d
cp in/firmware.xml.zst genuine/; cp in/firmware.xml.zst.jcat.3.p7b genuine/firmware.xml.zst.p7b
cp in/forged.xml.zst forged/firmware.xml.zst; cp in/firmware.xml.zst.jcat.3.p7b forged/firmware.xml.zst.p7b
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(rpm -q openssl fwupd-qubes-dom0)"
for v in genuine forged; do
python3 - "$d/$v/firmware.xml.zst" <<'PY'
import sys
sys.path.insert(0, "/usr/share/qubes-fwupd/src")
import fwupd_receive_updates as m          # real installed R4.3.2 module
r = m.FwupdReceiveUpdates(); r.clean_cache = lambda: None   # don't touch the real cache
f = sys.argv[1]
try:
    r._p7b_verification(f + ".p7b", f); print(f"[{f.split('/')[-2]}] RESULT: ACCEPTED")
except Exception as e:
    print(f"[{f.split('/')[-2]}] RESULT: REJECTED", str(e)[:200])
PY
done
cd /; rm -rf $d
