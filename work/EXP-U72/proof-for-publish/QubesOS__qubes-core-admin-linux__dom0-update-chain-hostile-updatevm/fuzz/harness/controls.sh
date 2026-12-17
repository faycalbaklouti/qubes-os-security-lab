set -e
cd /fuzz/build-src/fuzz/target/x86_64-unknown-linux-gnu/release
export EXP_U72_KEYDB=/fuzz/keydb EXP_U72_SEEDS=/fuzz/seeds EXP_U72_ACCEPT_DIR=/fuzz/accepted
rm -rf /fuzz/accepted; mkdir -p /fuzz/accepted
./canon_full -runs=0 /fuzz/corpus/canon_full 2>&1 | grep -E 'INITED|DONE|ERROR|panicked' || true
echo "accepted after canon_full corpus: $(ls /fuzz/accepted/*.out.rpm 2>/dev/null | wc -l)"
./canon_splice -runs=0 /fuzz/corpus/canon_splice 2>&1 | grep -E 'INITED|DONE|ERROR|panicked' || true
echo "accepted after canon_splice corpus: $(ls /fuzz/accepted/*.out.rpm 2>/dev/null | wc -l)"
./sigpkt -runs=0 /fuzz/corpus/sigpkt 2>&1 | grep -E 'INITED|DONE|ERROR|panicked' || true
cd /fuzz
python3 /fuzz/cfg/oracle.py 100
echo "#### negative control"
one=$(ls /fuzz/accepted/*.out.rpm | head -n 1)
base=${one%.out.rpm}
cp "$base.in.rpm" /fuzz/accepted/negctl.in.rpm
cp "$base.meta" /fuzz/accepted/negctl.meta
python3 - "$one" <<'PY'
import sys
d = bytearray(open(sys.argv[1], "rb").read())
d[-10] ^= 0xff
open("/fuzz/accepted/negctl.out.rpm", "wb").write(d)
PY
python3 /fuzz/cfg/oracle.py 0 > /fuzz/logs/negctl.txt
python3 - <<'PY'
import json
r = json.load(open("/fuzz/oracle-report.json"))
for f in r["accepted_oracle_failures"]:
    print("ORACLE_FLAGGED", f["sample"], {k: f[k] for k in ("output_passes_rpmkeys", "binary_output_identical", "librpm_sha256header_equals_verified")})
PY
rm -f /fuzz/accepted/negctl.*
